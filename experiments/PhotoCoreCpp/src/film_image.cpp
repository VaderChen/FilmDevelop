#include "film_math.hpp"
#include "photocore/film.hpp"
#include <array>
#include <stdexcept>

namespace photocore::film_cpu {
static const Pixel &at(const Image &in, long x, long y) {
    x = std::clamp(x, 0L, long(in.width) - 1);
    y = std::clamp(y, 0L, long(in.height) - 1);
    return in.pixels[std::size_t(y) * in.width + std::size_t(x)];
}
V bilinear(const Image &in, double x, double y) {
    const long ix = long(std::floor(x)), iy = long(std::floor(y));
    // 原生 Metal 線性取樣器以 8-bit 權重插值；後續的非線性運算會放大此差異。
    const double fx=std::floor((x-ix)*256+.5)/256, fy=std::floor((y-iy)*256+.5)/256;
    return mix(mix(rgb(at(in, ix, iy)), rgb(at(in, ix + 1, iy)), fx),
               mix(rgb(at(in, ix, iy + 1)), rgb(at(in, ix + 1, iy + 1)), fx), fy);
}
namespace {
std::vector<double> gaussian_weights(double sigma) {
    if (!std::isfinite(sigma) || sigma > 10000)
        throw std::invalid_argument("模糊半徑不合法");
    const int radius = std::max(1, int(std::ceil(4 * sigma)));
    std::vector<double> weights(std::size_t(radius) + 1);
    double total = 0;
    for (int i = 0; i <= radius; ++i) {
        weights[std::size_t(i)] = std::exp(-.5 * i * i / (sigma * sigma));
        total += weights[std::size_t(i)] * (i ? 2 : 1);
    }
    for (auto &v : weights)
        v /= total;
    return weights;
}
// 對稱核心一次累加一小段連續取樣；每個輸出的加總順序與逐點計算相同，只讓編譯器能同時處理數個輸出。
// RGB 先轉倍精度再相加，alpha 先以單精度相加；兩者保留原有的捨入位置。
template <bool Alpha, class Row> void convolve_line(float *out, std::size_t count, const std::vector<double> &weights, const Row &row) {
    constexpr std::size_t lanes = 16;
    const float *center = row(0);
    for (std::size_t x = 0; x < count; x += lanes) {
        const std::size_t n = std::min(lanes, count - x);
        std::array<double, lanes> sum{};
        auto accumulate = [&](std::size_t width) {
            for (std::size_t k = 0; k < width; ++k) sum[k] = center[x + k] * weights[0];
            for (std::size_t i = 1; i < weights.size(); ++i) {
                const float *a = row(-long(i)) + x, *b = row(long(i)) + x;
                const double weight = weights[i];
                for (std::size_t k = 0; k < width; ++k) {
                    if constexpr (Alpha) sum[k] += double(a[k] + b[k]) * weight;
                    else sum[k] += (double(a[k]) + double(b[k])) * weight;
                }
            }
        };
        if (n == lanes) accumulate(lanes);
        else accumulate(n);
        for (std::size_t k = 0; k < n; ++k) out[x + k] = float(sum[k]);
    }
}
template <bool Alpha> void convolve_column(float *out, const std::vector<float> &plane, const std::vector<float> &zero, std::size_t width,
                                           std::size_t height, std::size_t y, const std::vector<double> &weights, bool clamp_edges) {
    convolve_line<Alpha>(out, width, weights, [&](long offset) {
        const long source = long(y) + offset;
        if (!clamp_edges && (source < 0 || source >= long(height))) return zero.data();
        return plane.data() + std::size_t(std::clamp(source, 0L, long(height) - 1)) * width;
    });
}
} // namespace
void gaussian_channel(std::vector<float> &scratch, std::size_t width, std::size_t height, double sigma,
                      const ReadRow &read, const WriteRow &write, bool clamp_edges, bool alpha) {
    const auto weights = gaussian_weights(sigma);
    const std::size_t radius = weights.size() - 1;
    const std::vector<float> zero(clamp_edges ? 0 : width);
    scratch.resize(width * height);
    parallel_rows(height, width, [&](std::size_t y) {
        // 左右補足半徑長度，水平方向不必逐取樣點判斷邊界。
        std::vector<float> padded(width + 2 * radius);
        float *line = padded.data() + radius;
        read(y, line);
        std::fill_n(padded.data(), radius, clamp_edges ? line[0] : 0.f);
        std::fill_n(line + width, radius, clamp_edges ? line[width - 1] : 0.f);
        auto row = [&](long offset) { return line + offset; };
        if (alpha) convolve_line<true>(scratch.data() + y * width, width, weights, row);
        else convolve_line<false>(scratch.data() + y * width, width, weights, row);
    });
    parallel_rows(height, width, [&](std::size_t y) {
        std::vector<float> line(width);
        if (alpha) convolve_column<true>(line.data(), scratch, zero, width, height, y, weights, clamp_edges);
        else convolve_column<false>(line.data(), scratch, zero, width, height, y, weights, clamp_edges);
        write(y, line.data());
    });
}
BlurredAlpha::BlurredAlpha(std::vector<float> &scratch, const Image &image, double sigma) {
    std::atomic<bool> opaque{true};
    parallel_rows(image.height, image.width, [&](std::size_t y) {
        const Pixel *row = image.pixels.data() + y * image.width;
        if (opaque.load(std::memory_order_relaxed) && std::any_of(row, row + image.width, [](const Pixel &p) { return p.a != 1; }))
            opaque.store(false, std::memory_order_relaxed);
    });
    // 邊緣延伸且全為 1 時，每一點的加總過程都相同，計算 1×1 即可。
    const std::size_t width = opaque ? 1 : image.width, height = opaque ? 1 : image.height;
    plane_.resize(width * height);
    gaussian_channel(scratch, width, height, sigma, [&](std::size_t y, float *out) {
        for (std::size_t x = 0; x < width; ++x) out[x] = image.pixels[y * width + x].a;
    }, [&](std::size_t y, const float *blurred) { std::copy_n(blurred, width, plane_.begin() + std::ptrdiff_t(y * width)); }, true, true);
}
Image gaussian(Image in, double sigma, bool clamp_edges) {
    if (!(sigma > 0))
        return in;
    std::vector<float> scratch;
    for (float Pixel::*channel : {&Pixel::r, &Pixel::g, &Pixel::b, &Pixel::a})
        gaussian_channel(scratch, in.width, in.height, sigma, [&](std::size_t y, float *out) {
            const Pixel *row = in.pixels.data() + y * in.width;
            for (std::size_t x = 0; x < in.width; ++x) out[x] = row[x].*channel;
        }, [&](std::size_t y, const float *blurred) {
            Pixel *row = in.pixels.data() + y * in.width;
            for (std::size_t x = 0; x < in.width; ++x) row[x].*channel = blurred[x];
        }, clamp_edges, channel == &Pixel::a);
    return in;
}
LanczosRows::LanczosRows(const Image &in, double scale, bool clamp_edges) : source_(&in), clamp_edges_(clamp_edges) {
    if (!(scale > 0) || !(scale < 1))
        throw std::invalid_argument("縮放比例不合法");
    width_ = std::size_t(std::ceil(in.width * scale));
    height_ = std::size_t(std::ceil(in.height * scale));
    // 對齊原生的大幅縮小：分段減半，並保留原始的最終有限範圍。
    for (; scale < .5; scale *= 2) {
        reduced_ = resize_lanczos(*source_, .5, clamp_edges);
        source_ = &reduced_;
    }
    constexpr double pi = 3.14159265358979323846;
    auto kernel = [&](double d) {
        d = std::abs(d);
        return d < 1e-12 ? 1.
                         : (d >= 3 ? 0. : std::sin(pi * d) * std::sin(pi * d / 3) / (pi * pi * d * d / 3));
    };
    // 同一軸位置的 Lanczos 係數全列／全欄共用，保持原有加總順序。
    auto axis_kernel = [&](std::vector<TapSet> &taps, std::size_t count, const auto &position) {
        taps.resize(count);
        for (std::size_t i = 0; i < count; ++i) {
            const double pos = position(i);
            auto &tap = taps[i];
            tap.start = long(std::ceil(pos - 3 / scale));
            const long end = long(std::floor(pos + 3 / scale));
            for (long k = tap.start; k <= end; ++k) {
                const double f = kernel((k - pos) * scale);
                tap.weights.push_back(f);
                tap.total += f;
            }
        }
    };
    const std::size_t rows = std::size_t(std::ceil(source_->height * scale));
    // 逐次減半的進位可能多出一列；影像以下緣對齊，略過上方。
    skipped_ = rows - height_;
    axis_kernel(columns_, width_, [&](std::size_t i) { return (i + .5) / scale - .5; });
    axis_kernel(rows_, rows, [&](std::size_t i) { return double(source_->height) - (double(rows) - i - .5) / scale - .5; });
}
void LanczosRows::read(std::size_t begin, std::size_t end, Pixel *output) const {
    if (begin >= end)
        return;
    static constexpr Pixel transparent{0, 0, 0, 0};
    auto finish = [](const double *sum, double total) {
        return pixel(V(sum[0], sum[1], sum[2]) / total, float(sum[3] / total));
    };
    // 原流程的 Lanczos 未先延展影像，邊界外保留透明黑；四個通道的加總順序不變。
    auto add = [](double *sum, const Pixel &p, double weight) {
        sum[0] += p.r * weight; sum[1] += p.g * weight; sum[2] += p.b * weight; sum[3] += p.a * weight;
    };
    const long width = long(source_->width), height = long(source_->height);
    const TapSet *rows = rows_.data() + skipped_;
    // 水平結果只保留這幾列需要的範圍，不必另存整張中間影像。
    const long first = std::clamp(rows[begin].start, 0L, height - 1),
               last = std::clamp(rows[end - 1].start + long(rows[end - 1].weights.size()) - 1, first, height - 1);
    std::vector<Pixel> filtered(std::size_t(last - first + 1) * width_);
    for (long k = first; k <= last; ++k) {
        const Pixel *source = source_->pixels.data() + std::size_t(k) * source_->width;
        Pixel *line = filtered.data() + std::size_t(k - first) * width_;
        for (std::size_t x = 0; x < width_; ++x) {
            const auto &tap = columns_[x];
            std::array<double, 4> sum{};
            if (tap.start >= 0 && tap.start + long(tap.weights.size()) <= width) {
                const Pixel *p = source + tap.start;
                for (const double f : tap.weights) add(sum.data(), *p++, f);
            } else {
                for (std::size_t i = 0; i < tap.weights.size(); ++i) {
                    const long column = tap.start + long(i);
                    add(sum.data(), clamp_edges_ || (column >= 0 && column < width) ? source[std::clamp(column, 0L, width - 1)] : transparent, tap.weights[i]);
                }
            }
            line[x] = finish(sum.data(), tap.total);
        }
    }
    for (std::size_t y = begin; y < end; ++y, output += width_) {
        // 垂直方向整段共用同一組係數，分小段累加以留在快取內。
        const auto &tap = rows[y];
        constexpr std::size_t block = 64;
        for (std::size_t x = 0; x < width_; x += block) {
            const std::size_t n = std::min(block, width_ - x);
            std::array<double, block * 4> sum{};
            for (std::size_t i = 0; i < tap.weights.size(); ++i) {
                const long k = tap.start + long(i);
                const double f = tap.weights[i];
                if (!clamp_edges_ && (k < 0 || k >= height)) {
                    for (std::size_t j = 0; j < n; ++j) add(sum.data() + j * 4, transparent, f);
                    continue;
                }
                const Pixel *source = filtered.data() + std::size_t(std::clamp(k, 0L, height - 1) - first) * width_ + x;
                for (std::size_t j = 0; j < n; ++j) add(sum.data() + j * 4, source[j], f);
            }
            for (std::size_t j = 0; j < n; ++j) output[x + j] = finish(sum.data() + j * 4, tap.total);
        }
    }
}
Image resize_lanczos(const Image &in, double scale, bool clamp_edges) {
    if (scale >= 1)
        return in;
    const LanczosRows rows(in, scale, clamp_edges);
    Image out(rows.width(), rows.height());
    constexpr std::size_t band = 32;
    parallel_rows((out.height + band - 1) / band, out.width * band, [&](std::size_t index) {
        const std::size_t begin = index * band;
        rows.read(begin, std::min(out.height, begin + band), out.pixels.data() + begin * out.width);
    });
    return out;
}
V fit_chroma(V color, double y) {
    V delta = color - y;
    double scale = 1, ceiling = std::max(1., y);
    for (int c = 0; c < 3; ++c) {
        if (delta[c] < 0)
            scale = std::min(scale, y / -delta[c]);
        if (delta[c] > 0)
            scale = std::min(scale, (ceiling - y) / delta[c]);
    }
    return V(y) + delta * std::max(0., scale);
}
V lab_luminance(V color, double y, double scale) {
    if (scale == 1)
        return color;
    if (y <= 1e-20)
        return color * scale;
    const double target = y * scale;
    if (color.x == color.y && color.y == color.z)
        return V(target);
    const auto lab = rgb_to_lab({color.x, color.y, color.z});
    const double f = target > 216. / 24389 ? std::cbrt(target) : (24389. / 27 * target + 16) / 116;
    auto inv = [](double t) { return t > 6. / 29 ? t * t * t : (116 * t - 16) * 27 / 24389; };
    V xyz{.9504559270516716 * inv(f + lab[1] / 500), target, 1.0890577507598784 * inv(f - lab[2] / 200)};
    V result = multiply({V(3.240969941904521, -1.537383177570093, -.498610760293),
                         V(-.9692436362808796, 1.8759675015077202, .04155505740717559),
                         V(.05563007969699366, -.20397695888897652, 1.0569715142428786)},
                        xyz);
    const double lower = std::min({0., color.x, color.y, color.z}) * scale,
                 minimum = std::min({result.x, result.y, result.z});
    if (minimum < lower)
        result = V(lower) + (result - minimum) * ((target - lower) / (target - minimum));
    return result;
}
} // namespace photocore::film_cpu
namespace photocore {
Image quantize_srgb16(Image source) {
    return film_cpu::transform_owned(std::move(source), [](Pixel p, std::size_t, std::size_t) {
        if (p.a != 1)
            throw std::invalid_argument("成品驗收要求不透明影像");
        auto q = [](double x) {
            if (!std::isfinite(x))
                throw std::invalid_argument("輸出含非有限像素");
            x = std::clamp(x, 0., 1.);
            x = x <= .0031308 ? 12.92 * x : 1.055 * std::pow(x, 1 / 2.4) - .055;
            x = std::round(x * 65535) / 65535;
            return float(x <= .04045 ? x / 12.92 : std::pow((x + .055) / 1.055, 2.4));
        };
        return Pixel{q(p.r), q(p.g), q(p.b), 1};
    });
}
} // namespace photocore
