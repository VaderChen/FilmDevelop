// 飽和亮部補回的獨立測試：以已知的相機矩陣合成場景，不需要 RAW 原檔。
// c++ -std=c++17 -O2 -I <LibRaw 0.22.2> -I Vendor/PhotoRAW/src engine/verification/raw/highlight-recovery.cpp <libphotoraw.a> -lz -o highlight-recovery
#include "HighlightRecovery.hpp"
#include <iostream>

using V = std::array<double, 3>;
constexpr int width = 480, height = 320;
const std::array<V, 3> matrix{{{1.60, -.50, -.10}, {-.20, 1.50, -.30}, {.02, -.45, 1.43}}};
const V balance{1.9, 1, 1.6};
constexpr double gain = 2.4;

static void require(bool condition, const char *message) {
    if (!condition) { std::cerr << message << '\n'; std::exit(1); }
}
// 相機色彩（已套白平衡）到記憶體中的線性 sRGB。
static std::vector<float> developed(const std::vector<V> &camera) {
    std::vector<float> out(camera.size() * 4);
    for (size_t k = 0; k < camera.size(); ++k) {
        for (int i = 0; i < 3; ++i) { double v = 0; for (int j = 0; j < 3; ++j) v += matrix[i][j] * camera[k][j]; out[k * 4 + i] = float(v * gain); }
        out[k * 4 + 3] = 1;
    }
    return out;
}
// 左半是明暗交替的物體，右半是灰階；綠色達到上限後以另外兩個通道的平均補回，與系統解碼器相同。
static std::vector<V> scene(V object, bool clip) {
    std::vector<V> out(size_t(width) * height);
    for (int y = 0; y < height; ++y) for (int x = 0; x < width; ++x) {
        const double level = .1 + 1.15 * std::abs(1 - (y % 160) / 80.);
        const V color = x < width / 2 ? object : V{1, 1, 1};
        V v{color[0] * level, color[1] * level, color[2] * level};
        if (clip && v[1] > 1) v[1] = std::max(1., .5 * (v[0] + v[2]));
        out[size_t(y) * width + x] = v;
    }
    return out;
}
static bool recover(std::vector<float> &pixels) {
    return photoraw::HighlightRecovery(pixels.data(), width, height, size_t(width) * 4, matrix, balance, gain).apply();
}
static double error(const std::vector<float> &a, const std::vector<float> &b, int x0, int x1, int y0) {
    double worst = 0;
    for (int y = y0; y < height; ++y) for (int x = x0; x < x1; ++x) for (int c = 0; c < 3; ++c) {
        const size_t k = (size_t(y) * width + x) * 4 + c;
        worst = std::max(worst, std::abs(double(a[k]) - b[k]) / std::max(.05, std::abs(double(b[k]))));
    }
    return worst;
}
int main() {
    const V vivid{.95, 1.6, .25};
    const auto truth = developed(scene(vivid, false)), clipped = developed(scene(vivid, true));
    auto recovered = clipped;
    require(recover(recovered), "沒有補回飽和的亮部");
    const double before = error(clipped, truth, 16, width / 2 - 16, 0), after = error(recovered, truth, 16, width / 2 - 16, 0);
    std::cout << "鮮豔物體的最大誤差 " << before << " -> " << after << '\n';
    require(before > .9 && after < .45, "鮮豔的亮部仍然偏色");
    require(error(recovered, clipped, width / 2 + 16, width, 0) < .01, "中性的亮部被改變");
    for (size_t k = 0; k < clipped.size(); k += 4) if (clipped[k + 1] < gain * .5f) for (int c = 0; c < 4; ++c) require(recovered[k + c] == clipped[k + c], "沒有飽和的像素被改變");
    auto again = clipped; recover(again);
    require(again == recovered, "同一張照片的結果不固定");
    auto untouched = truth;
    std::vector<V> dim = scene(vivid, false);
    for (auto &v : dim) for (auto &c : v) c *= .4;
    untouched = developed(dim); const auto reference = untouched;
    require(!recover(untouched) && untouched == reference, "沒有飽和的照片被改變");
    std::cout << "飽和亮部補回測試通過\n";
}
