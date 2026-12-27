#include "film_internal.hpp"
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
// 均勻曝光下的參考反應。各色層獨立，輸出 max(1 - 剩餘鹽量, 0) + .0001，只取決於有效鹽量。
struct ReferenceReaction {
    double rate, supplied;
    double operator()(double active) const {
        std::uint64_t branches = 0;
        return react(active, branches);
    }
    // branches 記錄每一步走過的上下限分支；相同時，輸出在該範圍內是同一個平滑函式。
    double react(double active, std::uint64_t &branches) const {
        double salt = 1, developer = 1;
        auto mark = [&](bool taken) { branches = branches * 1099511628211ULL + (taken ? 2 : 1); };
        auto at_most = [&](double a, double b) { mark(b < a); return std::min(a, b); };
        auto at_least = [&](double a, double b) { mark(a < b); return std::max(a, b); };
        for (int step = 0; step < 12; ++step) {
            const double radius = std::pow(.125 + (1 - salt) / at_least(active, 1e-6), 1. / 3), dr = .28 * rate * salt * developer;
            const double need = at_most(salt, at_least(active * dr * (3 * radius * radius + 3 * radius * dr + dr * dr), 0));
            const double uptake = need * at_most(1, developer / at_least(1.6 * need, 1e-7));
            salt = at_least(salt - uptake, 0);
            const double left = at_least(developer - 1.6 * uptake, 0);
            developer = left + (1 - left) * supplied;
        }
        return at_least(1 - salt, 0) + .0001;
    }
};
// 參考反應的分段三次內插表。每段在節點與段內六點核對分支與誤差，並將實測誤差放大 64 倍作為誤差界；
// 分支不一致、誤差過大或接近零的區段標為無限大，呼叫端須改用原公式。
class ReactionTable {
    static constexpr int cells = 4096;
    struct Cell { std::array<double, 4> polynomial; double error; };
    std::vector<Cell> table_;
public:
    struct Estimate { double value, error; }; // error 為相對誤差上限
    explicit ReactionTable(const ReferenceReaction &reaction) : table_(cells) {
        constexpr int blocks = 64;
        parallel_rows(blocks, 4096, [&](std::size_t block) {
            for (std::size_t i = block * cells / blocks; i < (block + 1) * cells / blocks; ++i) {
                constexpr std::array<double, 10> positions{0, 1. / 3, 2. / 3, 1, .04, .15, .27, .5, .82, .96};
                std::array<double, 10> exact;
                std::array<std::uint64_t, 10> branches{};
                for (std::size_t n = 0; n < positions.size(); ++n) exact[n] = reaction.react((double(i) + positions[n]) / cells, branches[n]);
                const double a = exact[0], b = exact[1], c = exact[2], d = exact[3];
                auto &cell = table_[i];
                cell.polynomial = {a, -5.5 * a + 9 * b - 4.5 * c + d, 9 * a - 22.5 * b + 18 * c - 4.5 * d, -4.5 * a + 13.5 * b - 13.5 * c + 4.5 * d};
                double worst = 0;
                for (std::size_t n = 4; n < positions.size(); ++n) worst = std::max(worst, std::abs(evaluate(cell, positions[n]) - exact[n]) / exact[n]);
                const bool smooth = i > 0 && std::all_of(branches.begin(), branches.end(), [&](std::uint64_t v) { return v == branches[0]; });
                cell.error = smooth && worst < 1e-11 ? 64 * worst + 1e-13 : std::numeric_limits<double>::infinity();
            }
        });
    }
    Estimate operator()(double active) const {
        if (!(active >= 0 && active <= 1)) return {1, std::numeric_limits<double>::infinity()};
        const double position = active * cells;
        const auto index = std::min(std::size_t(position), std::size_t(cells - 1));
        return {evaluate(table_[index], position - double(index)), table_[index].error};
    }
private:
    static double evaluate(const Cell &cell, double t) {
        const auto &k = cell.polynomial;
        return k[0] + t * (k[1] + t * (k[2] + t * k[3]));
    }
};
} // namespace
Image develop(Image source, const Effects &e, double strength,
              const std::function<void(const std::string &, const Image &)> &trace) {
    const double amount = std::sqrt(e.get("development_amount") / 100) * strength;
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
    Image salt(active.width, active.height);
    std::vector<float> developer(active.pixels.size()), scratch(active.pixels.size());
    // CI 的有限矩形對跨越邊界的像素保留面積覆蓋率；初始藥水／鹽量
    // 取的是預乘 RGB，非整數場的頂列／右欄不能一律初始化為 1。
    for (std::size_t y = 0; y < salt.height; ++y)
        for (std::size_t x = 0; x < salt.width; ++x) {
            const double coverageX = std::clamp(source.width * scale - x, 0., 1.);
            const double coverageY = std::clamp(source.height * scale - (salt.height - y - 1), 0., 1.);
            const float coverage = float(coverageX * coverageY);
            salt.pixels[y * salt.width + x] = {coverage, coverage, coverage, coverage};
            developer[y * salt.width + x] = coverage;
        }
    const double sigma = longest * scale * e.get("development_diffusion", .15, .02, 1) / 100 * std::sqrt(dt);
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
    const ReferenceReaction reference{rate, supplied};
    auto growth = [&](double saltValue, double referenceValue) {
        const double relative = (std::max(1 - saltValue, 0.) + .0001) / referenceValue;
        return std::exp(std::clamp(std::log(relative), -.7, .7) * amount);
    };
    if (trace) {
        Image ratio = active;
        for (std::size_t i = 0; i < ratio.pixels.size(); ++i)
            for (float Pixel::*c : {&Pixel::r, &Pixel::g, &Pixel::b})
                ratio.pixels[i].*c = float(growth(salt.pixels[i].*c, reference(active.pixels[i].*c)));
        trace("field-ratio", ratio);
    }
    // 對齊 Core Image 延後求值：先取樣反應場，再求非線性生長比；不可插值已求值的比值。
    const auto sourceHeight = source.height;
    // 大圖逐像素重跑十二步參考反應是主要成本；像素夠多時先列表。
    std::optional<ReactionTable> table;
    if (source.pixels.size() > 65536)
        table.emplace(reference);
    // 估計值加減誤差界若捨入到同一個單精度數，原公式必然也得到該數；否則改用原公式，輸出因此不變。
    auto grow = [&](double color, double activeValue, double saltValue) {
        if (table) {
            const auto estimate = (*table)(activeValue);
            if (estimate.error < 1) {
                // log、exp 的捨入誤差遠小於 1e-14；amount 不超過 1，不會放大相對誤差。
                const double value = color * growth(saltValue, estimate.value), margin = std::abs(value) * (estimate.error + 1e-14);
                const float lower = float(value - margin), upper = float(value + margin);
                if (lower == upper) return lower;
            }
        }
        return float(color * growth(saltValue, reference(activeValue)));
    };
    return transform_owned(std::move(source), [&](Pixel p, std::size_t x, std::size_t y) {
        const double sx = (x + .5) * scale - .5;
        const double sy = double(active.height) - (double(sourceHeight) - y - .5) * scale - .5;
        const V activeValue = bilinear(active, sx, sy), saltValue = bilinear(salt, sx, sy);
        return Pixel{grow(p.r, activeValue.x, saltValue.x), grow(p.g, activeValue.y, saltValue.y), grow(p.b, activeValue.z, saltValue.z), p.a};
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
    return x;
}
float noise(float x, float y) {
    // 保留原有 FP32 雜訊函式；座標由左上影像轉為 Core Image 的左下原點。
    const float value = std::sin(x * 127.1f + y * 311.7f + 17.0f) * 43758.5453f;
    return 2 * (value - std::floor(value)) - 1;
}
} // namespace
Image chemistry(Image source, const Effects &e, double strength, bool monochrome) {
    const Json s = e.json.value("developer_chemistry", Json::object());
    V curve{number(s, "contrast", 1, .6, 1.5), number(s, "speedEV", 0, -1, 1),
            number(s, "compensation", 0, 0, 100) / 50};
    V layers = monochrome ? V(0)
                          : V(number(s, "red", 0, -20, 20), number(s, "green", 0, -20, 20),
                              number(s, "blue", 0, -20, 20)) /
                                100;
    const double grain = number(s, "grain", 0, 0, 100) / 100 * .018,
                 acutance = number(s, "acutance", 0, 0, 100) / 100 * .24;
    if (strength == 0 || (curve.x == 1 && curve.y == 0 && curve.z == 0 && grain == 0 && acutance == 0 &&
                          layers.x == 0 && layers.y == 0 && layers.z == 0))
        return source;
    // 局部平均只需要密度與覆蓋率，各存一個通道平面。
    std::vector<float> mean;
    BlurredAlpha coverage;
    if (acutance > 0) {
        const double sigma = std::max(.5, 2 * double(std::max(source.width, source.height)) / 3000);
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
    const double coordinateScale = 3000. / double(std::max(source.width, source.height));
    const auto sourceWidth = source.width, sourceHeight = source.height;
    // 顆粒雜訊只取決於格點；相鄰像素大多落在同一格或下一格，沿用已算好的格點值。
    struct GrainCell {
        float column = -std::numeric_limits<float>::infinity(), upperLeft = 0, upperRight = 0, lowerLeft = 0, lowerRight = 0;
        void move(float cx, float cy) {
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
            const float xx = float(px + .5) * float(coordinateScale),
                        yy = float(sourceHeight - py - .5) * float(coordinateScale);
            const float cx = std::floor(xx), cy = std::floor(yy);
            float fx = xx - cx, fy = yy - cy;
            fx = fx * fx * (3 - 2 * fx);
            fy = fy * fy * (3 - 2 * fy);
            cell.move(cx, cy);
            const float a = cell.upperLeft * (1 - fx) + cell.upperRight * fx, b = cell.lowerLeft * (1 - fx) + cell.lowerRight * fx;
            d += grain * (a * (1 - fy) + b * fy);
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
