#pragma once
#include "auto_correction.hpp"
#include <array>
#include <string>

namespace photocore::film_cpu {
// 沖印店掃描底片時的自動加減光與自動灰平衡；算法、來源與設計值見 PhotoFilmLabScan.swift。
struct LabScan {
    static constexpr double contrast = 1.35 * 0.6931471805599453, range = .7;
    V gain = V(1);      // 灰平衡換算成三色的勝算比倍率
    double rate = 0;    // 低頻亮度被壓縮的比例
    std::size_t width = 0, height = 0;
    std::vector<float> map; // 每格兩個數：低頻亮度 = a·亮度 + b

    static bool active(const Effects &e, double strength, const Profile *profile) {
        return profile && strength > 0 && e.text("scanner_source", "film") == "film" &&
               (e.get("scan_dodging", 0, 0, 100) > 0 || (!profile->mono && e.get("scan_balance", 0, 0, 100) > 0));
    }

    LabScan(const AutoCorrection::Sample &sample, const Effects &e, double strength, const Profile &profile)
        : width(sample.width), height(sample.height) {
        const double dodging = e.get("scan_dodging", 0, 0, 100) / 100 * strength,
                     balance = profile.mono ? 0 : e.get("scan_balance", 0, 0, 100) / 100 * strength;
        if (balance > 0) {
            // 成品的反差會放大色偏；先換回曝光量再估計。
            auto exposed = sample;
            for (auto &p : exposed.pixels) if (p) {
                auto light = [](double v) { return std::min(1., .18 * std::exp2(stops(v))); };
                p = V(light(p->x), light(p->y), light(p->z));
            }
            const auto [warm, green] = cast(exposed);
            auto odds = [&](double log) { return std::exp(-log / 0.6931471805599453 * contrast * balance); };
            gain = V(odds(warm / 2 - green / 3), odds(2 * green / 3), odds(-warm / 2 - green / 3));
        }
        map.assign(width * height * 2, 0);
        if (!(dodging > 0) || map.empty()) return;
        std::vector<double> light(width * height), sorted;
        for (std::size_t i = 0; i < light.size(); ++i)
            if (const auto &p = sample.pixels[i]) sorted.push_back(light[i] = stops(luminance(balanced(*p))));
        if (sorted.empty()) return;
        std::sort(sorted.begin(), sorted.end());
        auto percentile = [&](double p) {
            const double position = p * double(sorted.size() - 1);
            const std::size_t low = std::size_t(position), high = std::min(low + 1, sorted.size() - 1);
            return sorted[low] + (sorted[high] - sorted[low]) * (position - double(low));
        };
        rate = range * dodging * smooth(percentile(.98) - percentile(.02), 3, 7.5);
        const double middle = percentile(.5);
        for (std::size_t i = 0; i < light.size(); ++i) if (!sample.pixels[i]) light[i] = middle;
        const auto mean = blurred(light);
        auto square = light; for (auto &v : square) v *= v;
        square = blurred(square);
        std::vector<double> a(light.size()), b(light.size());
        for (std::size_t i = 0; i < light.size(); ++i) {
            const double variance = std::max(0., square[i] - mean[i] * mean[i]);
            a[i] = variance / (variance + 6); b[i] = mean[i] * (1 - a[i]);
        }
        a = blurred(a); b = blurred(b);
        for (std::size_t i = 0; i < light.size(); ++i) { map[2 * i] = float(a[i]); map[2 * i + 1] = float(b[i]); }
    }

    // x、y 為成品的像素位置，columns、rows 為成品大小。
    Pixel apply(Pixel p, std::size_t x, std::size_t y, std::size_t columns, std::size_t rows) const {
        if (!(p.a > 0)) return p;
        const V color(p.r / p.a, p.g / p.a, p.b / p.a);
        V value(std::clamp(color.x, 0., 1.), std::clamp(color.y, 0., 1.), std::clamp(color.z, 0., 1.));
        const V over = color - value;
        value = balanced(value);
        if (rate > 0) {
            const double u = (double(x) + .5) / double(columns) * double(width) - .5, v = (double(y) + .5) / double(rows) * double(height) - .5;
            const double left = std::floor(u), top = std::floor(v), fx = u - left, fy = v - top;
            auto at = [&](double i, double j, int k) {
                const auto c = std::size_t(std::clamp(i, 0., double(width - 1))), r = std::size_t(std::clamp(j, 0., double(height - 1)));
                return double(map[2 * (r * width + c) + std::size_t(k)]);
            };
            auto mixed = [&](int k) {
                const double upper = at(left, top, k) * (1 - fx) + at(left + 1, top, k) * fx, lower = at(left, top + 1, k) * (1 - fx) + at(left + 1, top + 1, k) * fx;
                return upper * (1 - fy) + lower * fy;
            };
            // 接近紙白的大片區域只壓一成；證件照的白背景不會變灰。
            const double base = mixed(0) * stops(luminance(value)) + mixed(1),
                         shift = std::clamp(-rate * (base > 0 ? base * .5 * (1 - .9 * smooth(base, 1, 3.5)) : base), -2., 2.);
            value = scaled(value, V(std::exp(contrast * shift)));
        }
        value = (value + over) * p.a;
        return {float(value.x), float(value.y), float(value.z), p.a};
    }

    // 回傳 (紅−藍, 綠−洋紅) 的對數差；三種估計法方向一致才修正，取最小的量。
    static std::pair<double, double> cast(const AutoCorrection::Sample &sample) {
        const std::size_t count = sample.pixels.size();
        std::vector<double> usable(count);
        double total = 0, foliage = 0;
        V power(0), edges(0);
        for (std::size_t i = 0; i < count; ++i) if (const auto &p = sample.pixels[i]) {
            const double peak = std::max({p->x, p->y, p->z});
            total += usable[i] = (1 - smooth(peak, .85, .99)) * smooth(peak, .002, .008);
            power = power + *p * *p * *p * *p * *p * *p * usable[i];
            foliage += usable[i] * smooth(p->y / (p->x + 1e-6), .97, 1.07) * smooth(p->y / (p->z + 1e-6), 1.15, 1.35);
        }
        if (!(total >= 100)) return {0, 0};
        for (std::size_t y = 1; y + 1 < sample.height; ++y) for (std::size_t x = 1; x + 1 < sample.width; ++x) {
            const std::size_t i = y * sample.width + x;
            const auto &left = sample.pixels[i - 1], &right = sample.pixels[i + 1], &up = sample.pixels[i - sample.width], &down = sample.pixels[i + sample.width];
            if (!(usable[i] > 0) || !left || !right || !up || !down) continue;
            const V h = *right - *left, v = *down - *up, s = h * h + v * v;
            edges = edges + V(std::sqrt(s.x), std::sqrt(s.y), std::sqrt(s.z)) * usable[i];
        }
        if (!(std::min({power.x, power.y, power.z, edges.x, edges.y, edges.z}) > 0)) return {0, 0};
        // 由中性出發，逐步靠向接近中性的像素；範圍放寬，才不會停在兩個不同的答案之一。
        V neutral(0);
        for (int pass = 0; pass < 3; ++pass) {
            V sum(0); double weight = 0;
            for (std::size_t i = 0; i < count; ++i) if (usable[i] > 0) {
                const V &p = *sample.pixels[i], l(std::log(p.x + 1e-3), std::log(p.y + 1e-3), std::log(p.z + 1e-3)), c = l - (l.x + l.y + l.z) / 3, d = c - neutral;
                const double w = usable[i] * std::sqrt(luminance(p)) * std::exp(-dot(d, d) / .25);
                sum = sum + c * w; weight += w;
            }
            if (!(weight > 0)) return {0, 0};
            neutral = sum / weight;
        }
        auto agree = [](double a, double b, double c) {
            if (a > 0 && b > 0 && c > 0) return std::min({a, b, c});
            if (a < 0 && b < 0 && c < 0) return std::max({a, b, c});
            return 0.;
        };
        auto green = [](const V &log) { return log.y - (log.x + log.z) / 2; };
        const V shades(std::log(power.x) / 6, std::log(power.y) / 6, std::log(power.z) / 6), borders(std::log(edges.x), std::log(edges.y), std::log(edges.z));
        const double warm = agree(shades.x - shades.z, neutral.x - neutral.z, borders.x - borders.z), tint = agree(green(shades), green(neutral), green(borders)),
                     amount = .8 * smooth(std::sqrt(warm * warm / 2 + tint * tint * 2 / 3), .12, .24) * (1 - smooth(foliage / total, .45, .75));
        return {warm * amount, tint * amount};
    }

private:
    // 正像的亮度換回相對於中灰的曝光級數。
    static double stops(double v) {
        v = std::clamp(v, 1e-6, 1 - 1e-6);
        return std::clamp((std::log(v / (1 - v)) - std::log(.18 / .82)) / contrast, -8., 6.);
    }
    static double luminance(const V &v) { return dot(v, V(.2126, .7152, .0722)); }
    // 在掃描曲線上加減曝光，等於把勝算比乘上倍率；黑與白的端點不動。
    static V scaled(const V &v, const V &g) {
        return V(v.x * g.x / (1 - v.x + v.x * g.x), v.y * g.y / (1 - v.y + v.y * g.y), v.z * g.z / (1 - v.z + v.z * g.z));
    }
    V balanced(const V &v) const { return scaled(v, gain); }
    static double smooth(double value, double low, double high) {
        const double t = std::clamp((value - low) / (high - low), 0., 1.);
        return t * t * (3 - 2 * t);
    }
    // 長邊 5% 的高斯。
    std::vector<double> blurred(const std::vector<double> &source) const {
        const double sigma = .05 * double(std::max(width, height));
        const int radius = std::max(1, int(4 * sigma + .5));
        std::vector<double> weights(std::size_t(2 * radius + 1));
        double total = 0;
        for (int i = -radius; i <= radius; ++i) total += weights[std::size_t(i + radius)] = std::exp(-.5 * i * i / (sigma * sigma));
        auto pass = [&](const std::vector<double> &input, bool vertical) {
            std::vector<double> output(input.size());
            const int w = int(width), h = int(height);
            for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) {
                double sum = 0;
                for (int i = -radius; i <= radius; ++i) {
                    const int c = vertical ? x : std::clamp(x + i, 0, w - 1), r = vertical ? std::clamp(y + i, 0, h - 1) : y;
                    sum += weights[std::size_t(i + radius)] * input[std::size_t(r * w + c)];
                }
                output[std::size_t(y * w + x)] = sum / total;
            }
            return output;
        };
        return pass(pass(source, false), true);
    }
};
inline Image lab_scan(Image image, const Effects &e, double strength, const Profile *profile) {
    if (!LabScan::active(e, strength, profile)) return image;
    const LabScan scan(AutoCorrection::sample(image), e, strength, *profile);
    const std::size_t width = image.width, height = image.height;
    update_pixels(image, [&](Pixel &p, std::size_t i) { p = scan.apply(p, i % width, i / width, width, height); });
    return image;
}
}
