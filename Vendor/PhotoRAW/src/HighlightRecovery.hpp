#pragma once
#include "RasterOutput.hpp"
#include <algorithm>
#include <array>
#include <cmath>
#include <vector>

// 感光元件的單一通道先達上限時，其他通道仍繼續增加，顏色因此改變：螢光黃綠的衣服在強光下，綠色先飽和，最亮處變成橘色。
// 系統解碼器以另外兩個通道的平均補回，只適用於中性的物體。這裡換算回相機自己的色彩空間，找出飽和的位置，
// 再依附近同色、尚未飽和的像素求出通道之間的比例；找不到一致的顏色、三個通道都飽和、或顏色接近中性時維持原樣。
namespace photoraw {
class HighlightRecovery {
    using V = std::array<double, 3>;
    using M = std::array<V, 3>;
    static constexpr int keys = 33, columns = 64, bins = 150, bands = 16;
    static constexpr double lowest = .85, highest = 1.15;
    struct Grid {
        std::vector<double> weight, ratio, square;
        explicit Grid(size_t count): weight(count), ratio(count), square(count) {}
    };
    float* const pixels;
    const size_t width, height, stride;
    const M output; // 相機色彩（已套白平衡）到線性 sRGB
    const V multiplier;
    const double gain, cell;
    const int gridWidth, gridHeight;
    std::array<std::array<float, 3>, 3> inverse{};
    std::array<float, 3> limit{};
    std::array<bool, 3> saturates{};

    static double smooth(double x) { x = std::clamp(x, 0., 1.); return x * x * (3 - 2 * x); }
    static M inverted(const M& m) {
        M r{};
        double determinant = 0;
        for (int i = 0; i < 3; ++i) determinant += m[0][i] * (m[1][(i + 1) % 3] * m[2][(i + 2) % 3] - m[1][(i + 2) % 3] * m[2][(i + 1) % 3]);
        for (int i = 0; i < 3; ++i) for (int j = 0; j < 3; ++j)
            r[j][i] = (m[(i + 1) % 3][(j + 1) % 3] * m[(i + 2) % 3][(j + 2) % 3] - m[(i + 1) % 3][(j + 2) % 3] * m[(i + 2) % 3][(j + 1) % 3]) / determinant;
        return r;
    }
    std::array<float, 3> camera(const float* p) const {
        return {inverse[0][0] * p[0] + inverse[0][1] * p[1] + inverse[0][2] * p[2],
                inverse[1][0] * p[0] + inverse[1][1] * p[1] + inverse[1][2] * p[2],
                inverse[2][0] * p[0] + inverse[2][1] * p[1] + inverse[2][2] * p[2]};
    }
    // 固定分成 16 段並依序加總，結果不因處理器數量而異。
    template<class Work> void banded(Work work) const {
        parallel(bands, 4, [&](size_t begin, size_t end) {
            for (size_t b = begin; b < end; ++b) work(b, height * b / bands, height * (b + 1) / bands);
        });
    }
    // 飽和的像素在相機色彩空間停在同一個值，直方圖會出現孤立的尖峰；一般亮部沒有。
    bool find_limits() {
        std::vector<std::array<std::array<double, bins>, 3>> counts(bands);
        std::vector<double> sampled(bands);
        banded([&](size_t band, size_t begin, size_t end) {
            auto& h = counts[band];
            for (size_t y = begin + begin % 2; y < end; y += 2) for (size_t x = 0; x < width; x += 2) {
                const float* p = pixels + y * stride + x * 4;
                ++sampled[band];
                if (!(p[3] > 0)) continue;
                const auto c = camera(p);
                for (int k = 0; k < 3; ++k) {
                    const double v = c[k] / multiplier[k];
                    if (v >= lowest && v < highest) ++h[k][std::min(bins - 1, int((v - lowest) / (highest - lowest) * bins))];
                }
            }
        });
        double total = 0, level = 1e9;
        for (double v : sampled) total += v;
        std::array<double, 3> found{};
        for (int k = 0; k < 3; ++k) {
            std::array<double, bins> h{};
            for (const auto& band : counts) for (int i = 0; i < bins; ++i) h[i] += band[k][i];
            double best = 0;
            for (int i = 0; i < bins; ++i) {
                if (h[i] < std::max(40., total * 5e-6)) continue;
                double around = 0;
                for (int j = std::max(0, i - 15); j <= std::min(bins - 1, i + 15); ++j) around += h[j];
                const double rise = h[i] / (around / 31 + std::max(4., total * 2e-7));
                if (rise > best) { best = rise; found[k] = lowest + (i + .5) * (highest - lowest) / bins; }
            }
            if (best < 4) found[k] = 0;
            else level = std::min(level, found[k]);
        }
        if (level > 2) return false;
        for (int k = 0; k < 3; ++k) { saturates[k] = found[k] > 0; limit[k] = float((found[k] > 0 ? found[k] : level) * multiplier[k]); }
        return true;
    }
    static float code(float a, float b) { return std::clamp((b - a) * 4 + 16, 0.f, float(keys - 1)); }
    void blur(std::vector<double>& values) const {
        auto pass = [&](const std::vector<double>& in, double sigma, int count, int step, std::vector<double>& out) {
            const int radius = std::max(1, int(3 * sigma + .5));
            std::vector<double> kernel(size_t(radius) + 1);
            double sum = 0;
            for (int i = 0; i <= radius; ++i) { kernel[i] = std::exp(-.5 * i * i / (sigma * sigma)); sum += i ? 2 * kernel[i] : kernel[i]; }
            for (auto& v : kernel) v /= sum;
            out.assign(in.size(), 0);
            for (size_t i = 0; i < in.size(); ++i) {
                const int position = int(i / step) % count;
                double v = in[i] * kernel[0];
                for (int r = 1; r <= radius; ++r) {
                    if (position >= r) v += in[i - size_t(r) * step] * kernel[r];
                    if (position + r < count) v += in[i + size_t(r) * step] * kernel[r];
                }
                out[i] = v;
            }
        };
        std::vector<double> keyed, rows, close, wide;
        pass(values, .7, keys, 1, keyed);
        pass(keyed, .8, gridWidth, keys, rows); pass(rows, .8, gridHeight, keys * gridWidth, close);
        pass(keyed, 2.5, gridWidth, keys, rows); pass(rows, 2.5, gridHeight, keys * gridWidth, wide);
        for (size_t i = 0; i < values.size(); ++i) values[i] = close[i] + .1 * wide[i];
    }
    // 每格依「另外兩個通道的比例」分組，記錄這個通道相對於它們的比例；越接近飽和的像素越有代表性。
    Grid ratios(int k) const {
        const int a = k == 0 ? 1 : 0, b = k == 2 ? 1 : 2;
        const size_t count = size_t(gridWidth) * gridHeight * keys;
        std::vector<Grid> parts;
        parts.reserve(bands);
        for (int i = 0; i < bands; ++i) parts.emplace_back(0);
        banded([&](size_t band, size_t begin, size_t end) {
            // 一段只涵蓋少數幾列方格，其餘不配置。
            const size_t first = size_t(begin / cell) * gridWidth * keys;
            Grid g(std::min(count, (size_t((end ? end - 1 : 0) / cell) + 1) * gridWidth * keys) - first);
            for (size_t y = begin + begin % 2; y < end; y += 2) for (size_t x = 0; x < width; x += 2) {
                const float* p = pixels + y * stride + x * 4;
                if (!(p[3] > 0)) continue;
                const auto c = camera(p);
                const float top = std::max({c[0] / limit[0], c[1] / limit[1], c[2] / limit[2]});
                if (!(top > .4f && top < .95f)) continue;
                const float la = std::log2(std::max(c[a], 1e-4f)), lb = std::log2(std::max(c[b], 1e-4f));
                const double value = std::log2(std::max(c[k], 1e-4f)) - .5f * (la + lb), square = double(top) * top, w = square * square * square;
                const size_t at = (size_t(y / cell) * gridWidth + std::min(gridWidth - 1, int(x / cell))) * keys + size_t(std::lround(code(la, lb))) - first;
                g.weight[at] += w; g.ratio[at] += w * value; g.square[at] += w * value * value;
            }
            parts[band] = std::move(g);
        });
        Grid sum(count);
        for (size_t band = 0; band < bands; ++band) {
            const size_t first = size_t(height * band / bands / cell) * gridWidth * keys;
            const auto& g = parts[band];
            for (size_t i = 0; i < g.weight.size(); ++i) { sum.weight[first + i] += g.weight[i]; sum.ratio[first + i] += g.ratio[i]; sum.square[first + i] += g.square[i]; }
        }
        blur(sum.weight); blur(sum.ratio); blur(sum.square);
        return sum;
    }
    V sample(const Grid& g, double x, double y, double key) const {
        x = std::clamp(x / cell - .5, 0., gridWidth - 1.); y = std::clamp(y / cell - .5, 0., gridHeight - 1.);
        const int x0 = std::min(int(x), std::max(0, gridWidth - 2)), y0 = std::min(int(y), std::max(0, gridHeight - 2)), k0 = std::min(int(key), keys - 2);
        const double fx = x - x0, fy = y - y0, fk = key - k0;
        V r{};
        for (int i = 0; i < 8; ++i) {
            const int dx = i & 1, dy = i >> 1 & 1, dk = i >> 2;
            const double w = (dx ? fx : 1 - fx) * (dy ? fy : 1 - fy) * (dk ? fk : 1 - fk);
            if (w == 0) continue;
            const size_t at = (size_t(y0 + dy) * gridWidth + x0 + dx) * keys + k0 + dk;
            r[0] += w * g.weight[at]; r[1] += w * g.ratio[at]; r[2] += w * g.square[at];
        }
        return r;
    }
public:
    // pixels 為線性 sRGB 的 RGBA；gain 是已經乘上的曝光倍率。
    HighlightRecovery(float* pixels, size_t width, size_t height, size_t stride, const M& output, const V& multiplier, double gain)
        : pixels(pixels), width(width), height(height), stride(stride), output(output), multiplier(multiplier), gain(gain),
          cell(double(std::max(width, height)) / columns), gridWidth(std::max(1, int(std::ceil(width / cell)))), gridHeight(std::max(1, int(std::ceil(height / cell)))) {
        const M m = inverted(output);
        for (int i = 0; i < 3; ++i) for (int j = 0; j < 3; ++j) inverse[i][j] = float(m[i][j] / gain);
    }
    bool apply() {
        if (!find_limits()) return false;
        std::array<std::vector<Grid>, 3> grids;
        for (int k = 0; k < 3; ++k) if (saturates[k]) grids[k].push_back(ratios(k));
        const double enough = cell * cell * .0001 / 4; // 附近同色的像素太少時不補；取樣為四分之一的像素
        std::vector<char> changed(bands);
        banded([&](size_t band, size_t begin, size_t end) {
            for (size_t y = begin; y < end; ++y) for (size_t x = 0; x < width; ++x) {
                float* p = pixels + y * stride + x * 4;
                if (!(p[3] > 0)) continue;
                const auto c = camera(p);
                V flag;
                for (int k = 0; k < 3; ++k) flag[k] = smooth((c[k] / limit[k] - .95) / .035);
                // 最暗的通道也接近上限時已近乎白色，逐漸停止補色；只在三個通道都飽和時才停，太陽邊緣會多出一圈色線。
                const double every = smooth((std::min({c[0] / limit[0], c[1] / limit[1], c[2] / limit[2]}) - .55) / .4);
                if (every >= 1 || !((saturates[0] && flag[0] > 0) || (saturates[1] && flag[1] > 0) || (saturates[2] && flag[2] > 0))) continue;
                const float level[3] = {std::log2(std::max(c[0], 1e-4f)), std::log2(std::max(c[1], 1e-4f)), std::log2(std::max(c[2], 1e-4f))};
                for (int k = 0; k < 3; ++k) {
                    if (!saturates[k] || flag[k] <= 0) continue;
                    const int a = k == 0 ? 1 : 0, b = k == 2 ? 1 : 2;
                    const V s = sample(grids[k][0], double(x), double(y), code(level[a], level[b]));
                    if (!(s[0] > 1e-9)) continue;
                    const double ratio = s[1] / s[0], spread = std::max(0., s[2] / s[0] - ratio * ratio);
                    const double estimate = std::min(ratio + .5 * (level[a] + level[b]), std::log2(limit[k]) + 2.);
                    const double range = std::max({double(level[a]), double(level[b]), estimate}) - std::min({double(level[a]), double(level[b]), estimate});
                    const double confidence = s[0] / (s[0] + enough) * std::exp(-spread / .18) * smooth((range - .4) / .5) * (1 - every) * flag[k];
                    const double target = std::max(std::exp2(estimate), std::min(double(c[k]), limit[k] * .985)), delta = confidence * (target - c[k]) * gain;
                    if (!(std::abs(delta) > 1e-6) || !std::isfinite(delta)) continue;
                    for (int i = 0; i < 3; ++i) p[i] += float(output[i][k] * delta);
                    changed[band] = 1;
                }
            }
        });
        return std::find(changed.begin(), changed.end(), 1) != changed.end();
    }
};
} // namespace photoraw
