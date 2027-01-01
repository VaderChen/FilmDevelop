#include "film_revision.hpp"
#include <limits>
#include <optional>

namespace photocore::film_cpu {
namespace {
V demand(V active, V salt, V developer, double rate, V radius) {
    V dr = .28 * rate * salt * developer;
    return min(salt, max(active * dr * (3 * radius * radius + 3 * radius * dr + dr * dr), 0));
}
V demand(V active, V salt, V developer, double rate) {
    return demand(active, salt, developer, rate, pow(V(.125) + (1 - salt) / max(active, 1e-6), 1. / 3));
}
std::vector<double> diffusion_weights(double variance, int radius) {
    const double half = variance / 2;
    double leading = 1;
    std::vector<double> values(std::size_t(radius) + 1);
    for (int n = 0; n <= radius; ++n) {
        if (n > 0)
            leading *= half / n;
        double term = leading, sum = term;
        for (int k = 1; k <= 160; ++k) {
            term *= half * half / (double(k) * (k + n));
            sum += term;
            if (term <= sum * 1e-15)
                break;
        }
        values[std::size_t(n)] = std::exp(-variance) * sum;
    }
    double total = values[0];
    for (int n = 1; n <= radius; ++n)
        total += 2 * values[std::size_t(n)];
    if (total > 0)
        for (auto &v : values)
            v /= total;
    return values;
}
// 藥水濃度是純量場；只保存單一通道。一次累加一小段連續取樣，每點的加總順序不變。
template <class Row> void diffuse_line(float *out, std::size_t count, const std::vector<double> &weights, double total, const Row &row) {
    constexpr std::size_t lanes = 16;
    const float *center = row(0);
    for (std::size_t x = 0; x < count; x += lanes) {
        const std::size_t n = std::min(lanes, count - x);
        std::array<double, lanes> delta{};
        for (std::size_t i = 1; i < weights.size(); ++i) {
            const float *a = row(-long(i)) + x, *b = row(long(i)) + x;
            const double weight = weights[i];
            for (std::size_t k = 0; k < n; ++k)
                delta[k] += weight * ((a[k] - center[x + k]) + (b[k] - center[x + k]));
        }
        for (std::size_t k = 0; k < n; ++k)
            out[x + k] = float(center[x + k] + delta[k] / total);
    }
}
void diffuse(std::vector<float> &field, std::vector<float> &scratch, std::size_t width, std::size_t height, const std::vector<double> &weights) {
    const std::size_t radius = weights.size() - 1;
    double total = weights[0];
    for (std::size_t i = 1; i < weights.size(); ++i)
        total += 2 * weights[i];
    parallel_rows(height, width, [&](std::size_t y) {
        std::vector<float> padded(width + 2 * radius);
        const float *source = field.data() + y * width;
        std::fill_n(padded.begin(), radius, source[0]);
        std::copy_n(source, width, padded.begin() + std::ptrdiff_t(radius));
        std::fill_n(padded.begin() + std::ptrdiff_t(radius + width), radius, source[width - 1]);
        diffuse_line(scratch.data() + y * width, width, weights, total, [&](long offset) { return padded.data() + std::ptrdiff_t(radius) + offset; });
    });
    parallel_rows(height, width, [&](std::size_t y) {
        diffuse_line(field.data() + y * width, width, weights, total, [&](long offset) {
            return scratch.data() + std::size_t(std::clamp(long(y) + offset, 0L, long(height) - 1)) * width;
        });
    });
}
// 均勻曝光下的參考反應。各色層獨立，輸出已顯影的鹽量，只取決於有效鹽量。
V reference_growth(V active, double rate, double supplied) {
    V salt(1), developer(1);
    for (int step = 0; step < 12; ++step) {
        const V need = demand(active, salt, developer, rate), uptake = need * min(developer / max(1.6 * need, 1e-7), 1);
        salt = max(salt - uptake, 0);
        const V left = max(developer - 1.6 * uptake, 0);
        developer = left + (1 - left) * supplied;
    }
    return max(1 - salt, 0);
}
} // namespace
Image develop(Image source, const Effects &e, double strength,
              const std::function<void(const std::string &, const Image &)> &trace) {
    const double amount = development_strength(e) * strength;
    if (amount == 0)
        return source;
    const double activity = e.get("developer_activity", 100, 20, 200) / 100 *
                            std::pow(2, (e.get("developer_temperature", 20, 10, 40) - 20) / 10);
    const double time = std::min(6., (.4 + 2.6 * e.get("development_time", 50) / 100) * activity),
                 dt = time / 12, rate = 1.6 * dt;
    const double supplied = 1 - std::exp(-2.5 * e.get("development_agitation", 50) / 100 * dt);
    const double longest = double(std::max(source.width, source.height)), scale = std::min(1., 768 / longest);
    std::optional<Image> reduced;
    if (scale < 1)
        reduced = resize_lanczos(source, scale);
    auto active = transform(reduced ? *reduced : source, [](Pixel p, std::size_t, std::size_t) {
        V x = max(rgb(p) / std::max(double(p.a), 1e-8), 0);
        return pixel(clamp(1 - V(.18) / (x + .18), 0, 1));
    });
    reduced.reset();
    if (trace)
        trace("field-active", active);
    // 鹽與藥水一開始處處充足。縮小後的邊緣列即使只蓋住部分影像也一樣，否則上緣會顯影不足而留下一條亮線。
    Image salt(active.width, active.height);
    std::fill(salt.pixels.begin(), salt.pixels.end(), Pixel{1, 1, 1, 1});
    std::vector<float> developer(active.pixels.size(), 1.f), scratch(active.pixels.size());
    const double sigma = longest * scale * e.get("development_diffusion", .15, .02, 1) / 100 * frame_scale(e) * std::sqrt(dt);
    const int radius = int(std::min(24., std::max(4., std::ceil(4 * sigma + 4))));
    const auto weights = diffusion_weights(sigma * sigma, radius);
    for (int step = 0; step < 12; ++step) {
        // 反應僅讀同一像素，可直接更新鹽量與藥水；擴散仍使用獨立輸出。
        update_pixels(salt, [&](Pixel &p, std::size_t i) {
            V need = demand(rgb(active.pixels[i]), rgb(p), V(developer[i]), rate);
            double usage = 1.6 * dot(need, V(1. / 3));
            V uptake = need * std::min(1., developer[i] / std::max(usage, 1e-7));
            p = pixel(max(rgb(p) - uptake, 0));
            developer[i] = float(std::max(0., developer[i] - 1.6 * dot(uptake, V(1. / 3))));
        });
        diffuse(developer, scratch, salt.width, salt.height, weights);
        for (auto &value : developer)
            value = float(std::clamp(double(value), 0., 1.) * (1 - supplied) + supplied);
    }
    if (trace)
        trace("field-salt", salt);
    // 先在反應場上算好生長比，放大時只內插比值。若改為內插鹽量再求比值，明暗或色彩交界處會因非線性多出一條暗邊。
    update_pixels(active, [&](Pixel &p, std::size_t i) {
        const V relative = (max(1 - rgb(salt.pixels[i]), 0) + .0001) / (reference_growth(rgb(p), rate, supplied) + .0001);
        p = pixel(exp(clamp(map(relative, [](double v) { return std::log(v); }), -.7, .7) * amount));
    });
    if (trace)
        trace("field-ratio", active);
    const auto sourceHeight = source.height;
    return transform_owned(std::move(source), [&](Pixel p, std::size_t x, std::size_t y) {
        const double sx = (x + .5) * scale - .5, sy = double(active.height) - (double(sourceHeight) - y - .5) * scale - .5;
        const V ratio = bilinear(active, sx, sy);
        return Pixel{float(p.r * ratio.x), float(p.g * ratio.y), float(p.b * ratio.z), p.a};
    });
}
namespace {
double density(double x, double contrast) {
    return .08 + 2.4 / (1 + std::exp(std::clamp(-4 * .65 * contrast * x / 2.4, -60., 60.)));
}
double log_exposure(double y, V curve) {
    double x = std::log(std::max(y, 1e-10) / .18) / std::log(10.) + curve.y * .3010299956639812;
    const double z = std::max(x - .3010299956639812, 0.);
    if (curve.z > 0 && z > 0) {
        const double u = curve.z * z;
        double ratio = u < .001 ? 1 - u * .5 + u * u * (1. / 3 - u * .25) : std::log1p(u) / u;
        x += z * (ratio - 1);
    }
    // 修訂後的高光補償：負值；越強越早開始壓縮，滿值時由中灰起。
    if (curve.z < 0) {
        const double k = -curve.z, h = std::max(x - .3010299956639812 * (1 - k * k * .04), 0.), u = k * h;
        x += h * ((u < .001 ? 1 - u * .5 + u * u * (1. / 3 - u * .25) : std::log1p(u) / u) - 1);
    }
    return x;
}
float noise(float x, float y) {
    // 保留原有 FP32 雜訊函式；座標由左上影像轉為 Core Image 的左下原點。
    const float value = std::sin(x * 127.1f + y * 311.7f + 17.0f) * 43758.5453f;
    return 2 * (value - std::floor(value)) - 1;
}
// 修訂後的雜訊只用小整數運算，各平台的浮點數結果完全相同。
float revised_noise(float x, float y) {
    float sum = 0;
    for (const auto &[m, k] : {std::pair{289.f, 34.f}, std::pair{361.f, 38.f}}) {
        auto remainder = [m = m](float v) { return v - m * std::floor((v + .5f) / m); };
        auto permute = [&, k = k](float q) { return remainder(remainder(k * q + 1) * q); };
        sum += permute(remainder(permute(remainder(x)) + remainder(y))) / m;
    }
    return 2 * (sum - std::floor(sum)) - 1;
}
} // namespace
Image chemistry(Image source, const Effects &e, double strength, bool monochrome, const Profile *profile) {
    const DeveloperResponse response(e, monochrome, profile, double(std::max(source.width, source.height)));
    if (strength == 0 || response.neutral)
        return source;
    const V curve = response.curve, layers = response.layers;
    const double grain = response.grain, acutance = response.acutance;
    // 局部平均只需要密度與覆蓋率，各存一個通道平面。
    std::vector<float> mean;
    BlurredAlpha coverage;
    if (acutance > 0) {
        const double sigma = response.radius;
        std::vector<float> scratch;
        mean.resize(source.pixels.size());
        gaussian_channel(scratch, source.width, source.height, sigma, [&](std::size_t y, float *out) {
            const Pixel *row = source.pixels.data() + y * source.width;
            for (std::size_t x = 0; x < source.width; ++x)
                out[x] = float(density(log_exposure(dot(straight(row[x]), exact_w), curve), curve.x) * row[x].a);
        }, [&](std::size_t y, const float *blurred) {
            std::copy_n(blurred, source.width, mean.begin() + std::ptrdiff_t(y * source.width));
        });
        coverage = BlurredAlpha(scratch, source, sigma);
    }
    const double coordinateScale = std::abs(response.coordinate_scale);
    const bool evens = response.coordinate_scale < 0;
    const auto sourceWidth = source.width, sourceHeight = source.height;
    // 顆粒雜訊只取決於格點；相鄰像素大多落在同一格或下一格，沿用已算好的格點值。
    struct GrainCell {
        float column = -std::numeric_limits<float>::infinity(), upperLeft = 0, upperRight = 0, lowerLeft = 0, lowerRight = 0;
        void move(float cx, float cy, bool evens) {
            auto noise = [&](float x, float y) { return evens ? revised_noise(x, y) : film_cpu::noise(x, y); };
            if (cx == column) return;
            const bool next = cx == column + 1;
            upperLeft = next ? upperRight : noise(cx, cy);
            lowerLeft = next ? lowerRight : noise(cx, cy + 1);
            upperRight = noise(cx + 1, cy);
            lowerRight = noise(cx + 1, cy + 1);
            column = cx;
        }
    };
    auto treat = [&](Pixel p, std::size_t px, std::size_t py, GrainCell &cell) {
        if (p.a <= 0)
            return Pixel{0, 0, 0, 0};
        const V color = straight(p);
        const double y = dot(color, exact_w);
        if (y <= 1e-10)
            return p;
        const double x = log_exposure(y, curve);
        double d = density(x, curve.x);
        if (acutance > 0) {
            const std::size_t i = py * sourceWidth + px;
            double delta = d - mean[i] / std::max(double(coverage[i]), 1e-10);
            d += acutance * delta / (1 + std::abs(delta) / .08);
        }
        if (grain > 0) {
            const float xx = float(px + .5 + response.start_x) * float(coordinateScale),
                        yy = float(sourceHeight - py - .5 + response.start_y) * float(coordinateScale);
            const float cx = std::floor(xx), cy = std::floor(yy);
            float fx = xx - cx, fy = yy - cy;
            fx = fx * fx * (3 - 2 * fx);
            fy = fy * fy * (3 - 2 * fy);
            cell.move(cx, cy, evens);
            const float a = cell.upperLeft * (1 - fx) + cell.upperRight * fx, b = cell.lowerLeft * (1 - fx) + cell.lowerRight * fx;
            // 內插使格點之間的起伏變小；除以權重的長度後，每個像素的強度相同，不再隨輸出尺寸改變。
            const float even = evens ? std::sqrt((fx * fx + (1 - fx) * (1 - fx)) * (fy * fy + (1 - fy) * (1 - fy))) : 1.f;
            d += grain * ((a * (1 - fy) + b * fy) / even);
        }
        const double t = std::clamp((d - .08) / 2.4, .00001, .99999);
        const double inverseX = std::log(t / (1 - t)) / (4 * .65 / 2.4);
        double target = .18 * std::exp(std::clamp(inverseX * std::log(10.), -60., 25.));
        target = y * std::clamp(target / y, .015625, 64.);
        V result = lab_luminance(color, y, target / y);
        if (!monochrome && dot(map(layers, std::abs), V(1)) > 0) {
            result *= exp(std::clamp(x, -3., 2.) * layers * std::log(10.));
            double colorY = dot(result, exact_w);
            if (colorY <= target * .0001) {
                result += target - colorY;
                colorY = target;
            }
            result *= target / colorY;
            const double lower = std::min({0., color.x, color.y, color.z}) * target / y,
                         minimum = std::min({result.x, result.y, result.z});
            if (minimum < lower)
                result =
                    V(target) + (result - target) * std::clamp((target - lower) / (target - minimum), 0., 1.);
        }
        return pixel(mix(color, result, strength) * p.a, p.a);
    };
    parallel_rows(sourceHeight, sourceWidth, [&](std::size_t y) {
        GrainCell cell;
        for (std::size_t x = 0; x < sourceWidth; ++x) {
            auto &p = source.pixels[y * sourceWidth + x];
            p = treat(p, x, y, cell);
        }
    });
    return source;
}
} // namespace photocore::film_cpu
