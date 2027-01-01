#pragma once
#include "film_revision.hpp"
#include <algorithm>
#include <cmath>
#include <optional>
#include <tuple>
#include <utility>
#include <vector>

namespace photocore::film_cpu {
// 「自然色彩」的自動曝光與白平衡；係數、門檻與理由見 PhotoAutoCorrection.swift。
struct AutoCorrection {
    double exposure_ev = 0, midtone_ev = 0, mired = 0, tint = 0;

    struct Sample { std::vector<std::optional<V>> pixels; std::size_t width = 0, height = 0; };

    static AutoCorrection measure(const Image &image) { return estimate(sample(image)); }

    static std::pair<std::size_t, std::size_t> cells(std::size_t width, std::size_t height) {
        const std::size_t edge = std::max(width, height), limit = 160;
        auto count = [&](std::size_t size) { return edge <= limit ? size : std::max<std::size_t>(1, (size * limit + edge / 2) / edge); };
        return {count(width), count(height)};
    }

    // 每格取平均後的線性影像，長邊 160 格；透明的格略過。
    static Sample sample(const Image &image) {
        Sample result;
        std::tie(result.width, result.height) = cells(image.width, image.height);
        result.pixels.resize(result.width * result.height);
        if (result.pixels.empty()) return result;
        parallel_rows(result.height, image.width * (image.height / result.height), [&](std::size_t y) {
            auto range = [](std::size_t i, std::size_t size, std::size_t count) {
                const std::size_t first = i * size / count;
                return std::pair(first, std::max(first + 1, (i + 1) * size / count));
            };
            const auto rows = range(y, image.height, result.height);
            for (std::size_t x = 0; x < result.width; ++x) {
                const auto columns = range(x, image.width, result.width);
                double r = 0, g = 0, b = 0, a = 0;
                for (std::size_t j = rows.first; j < rows.second; ++j) for (std::size_t i = columns.first; i < columns.second; ++i) {
                    const Pixel &p = image.pixels[j * image.width + i];
                    r += p.r; g += p.g; b += p.b; a += p.a;
                }
                const double area = double((rows.second - rows.first) * (columns.second - columns.first));
                if (!(a / area > .1) || !std::isfinite(r) || !std::isfinite(g) || !std::isfinite(b)) continue;
                auto unit = [&](double v) { return std::clamp(v / a, 0., 1.); };
                result.pixels[y * result.width + x] = V(unit(r), unit(g), unit(b));
            }
        });
        return result;
    }

    struct Exposure { double global = 0, midtones = 0; };
    // 過暗由最亮處離白點多遠判斷；全白的像素不列入中位數，白色背景才不會被當成過曝。
    static Exposure exposure(const Sample &sample) {
        std::vector<double> all, unclipped;
        for (const auto &p : sample.pixels) if (p) {
            all.push_back(std::log2(dot(*p, luminance()) + 1. / 512));
            if (peak(*p) <= .98) unclipped.push_back(all.back());
        }
        if (all.size() <= 32) return {};
        const double clipped = 1 - double(unclipped.size()) / double(all.size());
        std::sort(all.begin(), all.end()); std::sort(unclipped.begin(), unclipped.end());
        const double median = percentile(.5, unclipped.size() > 50 ? unclipped : all),
                     dark = -.1792 - .0460 * median + .3341 * percentile(.95, all) - 1.0583 * percentile(.99, all);
        if (dark > 0) return {std::min(2., dark * smooth(dark, .3, .8)), 0};
        const double bright = .0784 + .0168 * median + 1.8491 * std::sqrt(clipped);
        return {0, -.6 * smooth(bright, .5, 1.2)};
    }

    // 三種估計法方向一致時才視為色偏，並取其中最小的量。
    struct Cast { double x = 0, y = 0; };
    static Cast cast(const Sample &sample) {
        auto usable = [](const std::optional<V> &p) { return p && peak(*p) < .96 && peak(*p) > .004; };
        std::vector<V> pixels;
        for (const auto &p : sample.pixels) if (usable(p)) pixels.push_back(*p);
        if (pixels.size() <= 100) return {};
        V power(0);
        for (const auto &p : pixels) power = power + p * p * p * p * p * p;
        power = power / double(pixels.size());
        const V shades(std::pow(power.x, 1. / 6), std::pow(power.y, 1. / 6), std::pow(power.z, 1. / 6));
        V edges(0);
        const std::size_t width = sample.width, height = sample.height;
        for (std::size_t y = 1; y + 1 < height; ++y) for (std::size_t x = 1; x + 1 < width; ++x) {
            const std::size_t i = y * width + x;
            const auto &left = sample.pixels[i - 1], &right = sample.pixels[i + 1], &up = sample.pixels[i - width], &down = sample.pixels[i + width];
            if (!usable(sample.pixels[i]) || !left || !right || !up || !down) continue;
            const V h = *right - *left, v = *down - *up, s = h * h + v * v;
            edges = edges + V(std::sqrt(s.x), std::sqrt(s.y), std::sqrt(s.z));
        }
        if (!(trough(edges) > 0) || !(trough(shades) > 0)) return {};
        V neutral(1);
        for (int pass = 0; pass < 6; ++pass) {
            V sum(0);
            for (const auto &p : pixels) {
                const V r = p / neutral, l(std::log(r.x + 1e-3), std::log(r.y + 1e-3), std::log(r.z + 1e-3));
                const double mean = (l.x + l.y + l.z) / 3;
                const V d(l.x - mean, l.y - mean, l.z - mean);
                sum = sum + p * (std::exp(-dot(d, d) / (.22 * .22)) * std::sqrt(dot(p, luminance())));
            }
            const double level = dot(sum, luminance());
            if (!(level > 0) || !(trough(sum) > 0)) return {};
            neutral = sum / level;
        }
        const Cast estimates[] = {axes(shades), axes(neutral), axes(edges)};
        auto agree = [](double a, double b, double c) {
            if (a > 0 && b > 0 && c > 0) return std::min({a, b, c});
            if (a < 0 && b < 0 && c < 0) return std::max({a, b, c});
            return 0.;
        };
        const Cast agreed{agree(estimates[0].x, estimates[1].x, estimates[2].x), agree(estimates[0].y, estimates[1].y, estimates[2].y)};
        const double foliage = double(std::count_if(pixels.begin(), pixels.end(), [](const V &p) { return p.y > p.x * 1.02 && p.y > p.z * 1.25; })) / double(pixels.size()),
                     amount = .8 * smooth(std::sqrt(agreed.x * agreed.x / 2 + agreed.y * agreed.y * 2 / 3), .15, .25) * (1 - smooth(foliage, .5, .75));
        return {agreed.x * amount, agreed.y * amount};
    }

    static AutoCorrection estimate(const Sample &sample) {
        AutoCorrection result;
        const Exposure exposed = exposure(sample);
        result.exposure_ev = exposed.global; result.midtone_ev = exposed.midtones;
        const Cast found = cast(sample);
        if (found.x == 0 && found.y == 0) return result;
        double low = -100, high = 100;
        for (int i = 0; i < 40; ++i) {
            const double middle = (low + high) / 2;
            if (gray(middle).x < -found.x) low = middle; else high = middle;
        }
        const double warmth = (low + high) / 2;
        result.mired = WhiteBalance::shift(warmth);
        result.tint = std::clamp((found.y + gray(warmth).y) / .0036 * .6, -15., 15.);
        return result;
    }

    // 曝到頂的通道先補到修正後不低於其他通道，白色背景與天空才不會偏綠；理由見 PhotoAutoCorrection.swift。
    Image protect_clipped(Image image, double strength) const {
        if (!(strength > 0) || (mired == 0 && tint == 0)) return image;
        const V neutral = multiply(WhiteBalance::temperature(warmth(mired * strength)), V(1));
        const double moved = tint * strength * .0036;
        const V gain(neutral.x * std::exp(moved / 3), neutral.y * std::exp(-2 * moved / 3), neutral.z * std::exp(moved / 3));
        const double most = peak(gain);
        update_pixels(image, [&](Pixel &p, std::size_t) {
            if (!(p.a > 0)) { p = {0, 0, 0, 0}; return; }
            const V v = max(rgb(p) / p.a, 0), balanced = v * gain;
            const double highest = peak(balanced);
            auto raise = [&](double value, double g) {
                const double raised = std::max(value, std::min(highest, value * most) / g);
                return value + (raised - value) * smooth(value, .9, 1);
            };
            p = pixel(V(raise(v.x, gain.x), raise(v.y, gain.y), raise(v.z, gain.z)) * p.a, p.a);
        });
        return image;
    }

    // 與使用者自己的調整以物理單位相加，再換回滑桿。
    void apply(nlohmann::json &adjustment, double strength) const {
        auto slider = [&](const char *key) { return number(adjustment, key, 0, -100, 100); };
        auto exposed = [](double value, double ev) {
            const double sum = std::clamp((value >= 0 ? value / 100 * 5 : value / 100 * 2) + ev, -2., 5.);
            return sum / (sum >= 0 ? 5 : 2) * 100;
        };
        adjustment["exposure"] = exposed(slider("exposure"), exposure_ev * strength);
        adjustment["midtoneExposure"] = exposed(slider("midtoneExposure"), midtone_ev * strength);
        const double shifted = WhiteBalance::shift(slider("whiteBalanceWarmth")) + mired * strength,
                     tinted = WhiteBalance::tint(slider("whiteBalanceTint")) + tint * strength;
        adjustment["whiteBalanceWarmth"] = warmth(shifted);
        adjustment["whiteBalanceTint"] = std::copysign(std::sqrt(2500 + 200 * std::min(100., std::abs(tinted))) - 50, tinted);
    }

private:
    static double warmth(double mired) { return std::copysign((std::sqrt(22.5 * 22.5 + 700 * std::min(197.5, std::abs(mired))) - 22.5) / 350 * 100, mired); }
    static V luminance() { return V(.2126, .7152, .0722); }
    static double peak(const V &v) { return std::max({v.x, v.y, v.z}); }
    static double trough(const V &v) { return std::min({v.x, v.y, v.z}); }
    static Cast axes(const V &v) {
        const double r = std::log(v.x), g = std::log(v.y), b = std::log(v.z);
        return {r - b, g - (r + b) / 2};
    }
    static Cast gray(double warmth) { return axes(multiply(WhiteBalance::temperature(warmth), V(1))); }
    static double smooth(double value, double low, double high) {
        const double t = std::clamp((value - low) / (high - low), 0., 1.);
        return t * t * (3 - 2 * t);
    }
    static double percentile(double p, const std::vector<double> &values) {
        const double position = p * double(values.size() - 1);
        const std::size_t low = std::size_t(position), high = std::min(low + 1, values.size() - 1);
        return values[low] + (values[high] - values[low]) * (position - double(low));
    }
};
}
