// 修補範圍、細節與貼片的固定檢查。期望值與 PhotoStyleShared/Tests 的 PhotoRepairDetailTests 相同，兩種語言須得到同一結果。
#include "repair_detail.hpp"
#include "repair_patches.hpp"
#include "repair_tone.hpp"
#include <iostream>
using namespace filmdevelop::repair;
namespace {
int failures = 0;
void check(bool ok, const char *name) {
    if (!ok) { ++failures; std::cerr << "失敗：" << name << '\n'; }
}
constexpr int W = 1500, H = 900;
/// 漸層加上細顆粒的影像；數值只由座標決定。
Image scene() {
    Image image(W, H);
    for (int y = 0; y < H; ++y) for (int x = 0; x < W; ++x) {
        const uint32_t n = (uint32_t(x) * 73856093u ^ uint32_t(y) * 19349663u) >> 7 & 255u;
        const float grain = (float(n) / 255 - .5f) * .06f, base = .15f + .35f * float(x) / W;
        image.pixels[size_t(y) * W + x] = {base + grain, base * .8f + grain, base * .5f + grain, 1};
    }
    return image;
}
/// 代替模型：塗抹處填入周圍的平均，如同模型的輸出沒有細節。
Image smooth(const Image &small, const Hole &hole) {
    double sum[3]{}; size_t n = 0;
    for (size_t i = 0; i < hole.size(); ++i) if (!hole[i]) { sum[0] += small.pixels[i].r; sum[1] += small.pixels[i].g; sum[2] += small.pixels[i].b; ++n; }
    Image out = small;
    for (size_t i = 0; i < hole.size(); ++i) if (hole[i]) out.pixels[i] = {float(sum[0] / n), float(sum[1] / n), float(sum[2] / n), 1};
    return out;
}
double distance(double px, double py, Point a, Point b) {
    const double dx = b.x - a.x, dy = b.y - a.y, length = dx * dx + dy * dy, t = length > 0 ? std::clamp(((px - a.x) * dx + (py - a.y) * dy) / length, 0., 1.) : 0;
    return std::hypot(px - a.x - t * dx, py - a.y - t * dy);
}
}
int main() {
    const Image image = scene();
    {   // 逐列填滿與逐點計算距離相同
        const std::vector<Stroke> strokes{{23, {{60, 70}, {180, 40}, {190, 160}}}, {9, {{30, 180}}}};
        const Hole hole = painted(strokes, 0, 0, 1, 240, 220, 0); size_t wrong = 0;
        for (int y = 0; y < 220; ++y) for (int x = 0; x < 240; ++x) {
            double edge = 1e9;
            for (const auto &s : strokes) for (size_t i = s.points.size() > 1 ? 1 : 0; i < s.points.size(); ++i)
                edge = std::min(edge, distance(x + .5, y + .5, s.points[i ? i - 1 : 0], s.points[i]) - s.radius - .5);
            if (std::abs(edge) > 1e-6 && (edge < 0) != bool(hole[size_t(y) * 240 + x])) ++wrong;
        }
        check(wrong == 0, "塗抹形狀"); check(std::abs(thickness(painted({{23, {{60, 70}, {180, 40}}}}, 0, 0, 1, 240, 220, 0), 240, 220) - 47) < 3, "塗抹寬度");
    }
    auto plan = [&](const std::vector<Stroke> &strokes, Box box) {
        const double k = std::min(1., 384. / std::max(box.width, box.height)); const int w = int(std::ceil(box.width * k)), h = int(std::ceil(box.height * k));
        const Hole hole = painted(strokes, 0, 0, 1, W, H, 0);
        return std::pair{hole, windows({painted(strokes, box.x, box.y, k, w, h, 0), w, h, box, k}, thickness(hole, W, H), W, H, 512, 16)};
    };
    const std::vector<Stroke> line{{8, {{40, 200}, {700, 420}, {1460, 240}}}}, block{{150, {{600, 420}, {760, 480}}}}, dots{{12, {{100, 100}}}, {12, {{1400, 800}}}};
    auto [line_hole, line_windows] = plan(line, {32, 192, 1436, 236}); auto [block_hole, block_windows] = plan(block, {450, 270, 460, 360}); auto [dots_hole, dots_windows] = plan(dots, {88, 88, 1324, 724});
    check(line_windows.size() == 4, "細長塗抹分段"); check(block_windows.size() == 1, "成塊塗抹一次處理"); check(dots_windows.size() == 2, "分散的點各自處理");
    for (const auto &w : line_windows) check(w.frame.width == 512 && w.frame.height == 512, "細長塗抹維持原尺寸");
    double sums[3]{}; int k = 0;
    for (auto *item : {&line_hole, &block_hole, &dots_hole}) {
        const auto &parts = k == 0 ? line_windows : k == 1 ? block_windows : dots_windows;
        Image output = image; Hole hole = *item; fill(output, hole, parts, 512, smooth);
        check(std::count(hole.begin(), hole.end(), 1) == 0, "塗抹處全部處理"); double outside = 0, total = 0; size_t n = 0;
        for (size_t i = 0; i < item->size(); ++i) if ((*item)[i]) { total += output.pixels[i].r + output.pixels[i].g + output.pixels[i].b; ++n; }
            else outside = std::max(outside, double(std::abs(output.pixels[i].r - image.pixels[i].r)));
        check(outside == 0, "塗抹範圍外不變"); sums[k++] = total / double(n);
        if (k == 2) {   // 補回顆粒：相鄰像素差的平均與原片相近
            double before = 0, after = 0;
            for (int y = 400; y < 480; ++y) for (int x = 600; x < 760; ++x) { const size_t i = size_t(y) * W + x; before += std::abs(image.pixels[i].g - image.pixels[i + 1].g); after += std::abs(output.pixels[i].g - output.pixels[i + 1].g); }
            check(after > before * .7 && after < before * 1.2, "補回細節");
        }
    }
    std::cout << "平均 " << sums[0] << ' ' << sums[1] << ' ' << sums[2] << '\n';
    check(std::abs(sums[0] - 0.716432) < 1e-4 && std::abs(sums[1] - 0.70712) < 1e-4 && std::abs(sums[2] - 0.726818) < 1e-4, "與 Swift 相同");
    {   // 貼片套回原片：塗抹以外不變；範圍過大時縮小
        const auto patch = repaired(image, line, 512, 16, 16e6, smooth);
        const auto back = filmdevelop::apply_repair_patches(image, {{patch.x, patch.y, patch.width, patch.height, patch.gain, patch.image, patch.mask}}); double outside = 0;
        for (size_t i = 0; i < line_hole.size(); ++i) if (!line_hole[i]) outside = std::max(outside, double(std::abs(back.pixels[i].r - image.pixels[i].r)));
        check(outside < 1e-5, "貼片套回後塗抹範圍外不變");
        const auto limited = repaired(image, line, 512, 16, 200000, smooth); check(limited.image.pixels.size() <= 200000, "像素上限");
        check(std::abs(limited.x - patch.x) < .01 && std::abs(limited.width - patch.width) < .02, "縮小後位置相同");
        const auto small = fitted(patch.image, double(patch.image.width) / 3, double(patch.image.height) / 3); check(small.width == size_t(rounded(double(patch.image.width) / 3)), "貼片縮小");
        check(fitted(patch.image, double(patch.image.width), double(patch.image.height)).pixels.size() == patch.image.pixels.size(), "原尺寸不重新取樣");
    }
    {   // 線性顏色換算成相機顯影；期望值與 PhotoRepairToneTests 相同
        std::vector<Pixel> linear, display;
        const auto camera = [](float v, float other) { return float(std::pow(std::min(1., v * 2.2), .8) * .95 + other * .04); };
        for (int i = 0; i < 2304 + 1024; ++i) {
            const uint32_t n = uint32_t(i) * 2654435761u; const float r = float(n >> 24) / 600, g = float(n >> 16 & 255) / 600, b = float(n >> 8 & 255) / 600;
            linear.push_back({r, g, b, 1}); display.push_back({camera(r, g), camera(g, b), camera(b, r), 1});
        }
        const auto tone = filmdevelop::RepairTone::fitted(linear, display, 2304);
        check(tone.has_value(), "顏色換算可擬合");
        if (tone) {
            const auto p = tone->display({.2f, .1f, .05f, 1});
            std::cout << "顏色換算 " << p.r << ' ' << p.g << ' ' << p.b << "，應接近 " << camera(.2f, .1f) << ' ' << camera(.1f, .05f) << ' ' << camera(.05f, .2f) << '\n';
            check(std::abs(p.r - camera(.2f, .1f)) < .01 && std::abs(p.g - camera(.1f, .05f)) < .01 && std::abs(p.b - camera(.05f, .2f)) < .01, "顏色換算接近相機顯影");
            check(std::abs(p.r - .490824) < 2e-5 && std::abs(p.g - .285172) < 2e-5 && std::abs(p.b - .175693) < 2e-5, "顏色換算與 Swift 相同");
        }
        // 單一顏色的四周不足以決定整條曲線，也不得推出離譜的結果
        const auto flat = filmdevelop::RepairTone::fitted(std::vector<Pixel>(200, {.2f, .2f, .2f, 1}), std::vector<Pixel>(200, {.5f, .5f, .5f, 1}), 200);
        check(flat && std::abs(flat->display({.2f, .2f, .2f, 1}).g - .5f) < .01f, "單色四周");
    }
    if (failures) return 1;
    std::cout << "修補檢查全部通過\n";
}
