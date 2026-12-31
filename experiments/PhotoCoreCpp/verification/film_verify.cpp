#include "film_internal.hpp"
#include "photocore/film.hpp"
#include <iostream>
#include <limits>
#include <stdexcept>

using namespace photocore;
using namespace photocore::film_cpu;
namespace {
void check(bool value, const char *message) {
    if (!value)
        throw std::runtime_error(message);
}
bool same(const Image &a, const Image &b) {
    if (a.width != b.width || a.height != b.height || a.pixels.size() != b.pixels.size())
        return false;
    for (std::size_t i = 0; i < a.pixels.size(); ++i) {
        auto p = a.pixels[i], q = b.pixels[i];
        if (p.r != q.r || p.g != q.g || p.b != q.b || p.a != q.a)
            return false;
    }
    return true;
}
} // namespace
int main() {
    try {
        Image input(47, 33);
        for (std::size_t i = 0; i < input.pixels.size(); ++i) {
            const float alpha = i % 5 == 0 ? .5f : 1;
            input.pixels[i] = {float(i % 31) / 7 * alpha, float(i % 13) / 13 * alpha, -.01f * alpha, alpha};
        }
        const auto original = input;
        Effects neutral{Json::object()};
        check(same(develop(input, neutral, 1), input), "零顯影必須略過");
        check(same(chemistry(input, neutral, 1, false), input), "中性藥水必須略過");
        Effects active{{{"development_amount", 100},
                        {"development_time", 100},
                        {"developer_temperature", 40},
                        {"developer_activity", 200},
                        {"development_diffusion", 1},
                        {"development_agitation", 0}}};
        check(same(develop(input, active, 0), input), "強度零不得產生顯影");
        auto output = develop(input, active, 1);
        for (std::size_t i = 0; i < input.pixels.size(); ++i) {
            auto p = output.pixels[i];
            check(p.a == input.pixels[i].a, "顯影改變 alpha");
            for (float v : {p.r, p.g, p.b})
                check(std::isfinite(v), "顯影出現非有限值");
            check(p.b < 0, "顯影不得裁去負通道");
        }
        Image flat(31, 29);
        std::fill(flat.pixels.begin(), flat.pixels.end(), Pixel{.18f, .18f, .18f, 1});
        auto developed = develop(flat, active, 1);
        for (auto p : developed.pixels)
            check(std::abs(p.r - .18f) < 2e-6 && p.r == p.g && p.g == p.b, "均勻中性場不應因擴散漂移");
        // 長邊超過 768 時顯影場先縮小；最上一列只蓋住部分影像，仍不得變亮。
        Image wide(907, 613);
        std::fill(wide.pixels.begin(), wide.pixels.end(), Pixel{.18f, .18f, .18f, 1});
        for (auto p : develop(wide, Effects{{{"development_amount", 100}}}, 1).pixels)
            check(std::abs(p.r - .18f) < 2e-6, "縮小的顯影場使均勻影像的邊緣變色");
        // 顯影場放大時只內插修正倍率：同一格內的倍率必須是直線，否則明暗或色彩交界處會多出一條偏色的線。
        Image step(3072, 24);
        for (std::size_t i = 0; i < step.pixels.size(); ++i)
            step.pixels[i] = i % step.width < 1537 ? Pixel{.08f, .08f, .08f, 1} : Pixel{.9f, .9f, .002f, 1};
        const auto edge = develop(step, Effects{{{"development_amount", 100}}}, 1);
        const auto gain = [&](std::size_t x) { const auto i = 12 * step.width + x; return double(edge.pixels[i].b) / step.pixels[i].b; };
        // 縮小四倍時，每格的取樣點是 4k+2 到 4k+5；直線的二階差分為零。
        double low = 1e9, high = 0;
        for (std::size_t x = 1400; x < 1700; ++x) {
            low = std::min(low, gain(x)), high = std::max(high, gain(x));
            if (x % 4 == 3 || x % 4 == 0)
                check(std::abs(gain(x - 1) - 2 * gain(x) + gain(x + 1)) < 1e-5, "顯影倍率在格內不是線性內插");
        }
        check(high - low > .02, "測試影像沒有顯影邊緣");
        const auto kernel = gaussian_weights(.5);
        check(std::abs(kernel[0] - .6826895) < 1e-6 && std::abs(kernel[1] - .1573054) < 1e-6, "小半徑的擴散與 Core Image 不同");
        // 原廠清晰度：以小振幅正弦比對公式的響應；均勻場不變，高反差邊緣不得出現負值，分帶處不得有接縫。
        Profile film;
        film.sharpness = Sharpness{.3, 30, V(.4, .5, .6), V(3, 2.5, 2), V(10, 8, 6)};
        const Effects sharp{{{"film_sharpness", 100}}};
        const auto response = [&](double cycles, int c) {
            const auto g = [&](double sigma) { return std::exp(-2 * std::pow(3.141592653589793 * sigma / 1000 * cycles, 2)); };
            const auto layer = [&](int k) { const auto &s = *film.sharpness; return s.share[k] * g(s.core[k]) + (1 - s.share[k]) * g(s.spread[k]); };
            return layer(c) + .3 * (w[0] * layer(0) + w[1] * layer(1) + w[2] * layer(2) - g(30));
        };
        for (const bool vertical : {false, true})
            for (const double cycles : {5., 20., 40.}) {
                Image sine(vertical ? 9 : 7200, vertical ? 7200 : 9);
                const auto wave = [&](std::size_t i) { return std::sin(2 * 3.141592653589793 * cycles * (double(i) + .5) / 200); };
                for (std::size_t i = 0; i < sine.pixels.size(); ++i)
                    sine.pixels[i] = pixel(V(.18) * (1 + .02 * wave(vertical ? i / 9 : i % 7200)), 1);
                const auto out = light_scatter(sine, sharp, 1, &film);
                for (int c = 0; c < 3; ++c) {
                    double sum = 0;
                    for (std::size_t i = 600; i < 6600; ++i) sum += (rgb(out.pixels[vertical ? i * 9 + 4 : 4 * 7200 + i])[c] - .18) * wave(i);
                    check(std::abs(sum / 3000 / .0036 - response(cycles, c)) < .01, "清晰度與原廠曲線的公式不符");
                }
            }
        for (auto p : light_scatter(wide, sharp, 1, &film).pixels)
            check(std::abs(p.r - .18f) < 2e-6 && std::abs(p.b - .18f) < 2e-6, "清晰度改變均勻影像");
        auto hard = wide;
        for (std::size_t i = 0; i < hard.pixels.size(); ++i)
            if (i / hard.width > 300) hard.pixels[i] = {.0006f, .0006f, .0006f, 1};
        for (auto p : light_scatter(hard, sharp, 1, &film).pixels)
            check(p.g > .0002f && p.g < .18f * 1.3f, "高反差邊緣出現負值或過度增亮");
        check(same(wide, light_scatter(wide, sharp, 1)) && same(hard, light_scatter(hard, Effects{{{"film_sharpness", 0}}}, 1, &film)), "未使用清晰度時影像不應改變");
        auto blurred = gaussian(flat, 3.7);
        check(same(flat, blurred), "邊界延展必須保留常數場");
        auto resized = resize_lanczos(flat, .63);
        for (auto p : resized.pixels)
            check(p.a > 0 && std::abs(p.r / p.a - .18f) < 1e-6, "Lanczos 預乘 alpha 的常數場還原錯誤");
        // 匯出與預覽的縮圖先延展邊緣，長寬不能整除時也必須完全不透明。
        for (const double scale : {.63, .37, .11})
            for (auto p : resize_lanczos(flat, scale, true).pixels)
                check(std::abs(p.a - 1) < 1e-6 && std::abs(p.r - .18f) < 1e-6, "縮圖邊緣混入透明");
        // 亮點達白點的 8 倍時，旁邊的暗部不可低於原圖，也不可產生負值。
        Image light(300, 200);
        std::fill(light.pixels.begin(), light.pixels.end(), Pixel{.05f, .04f, .03f, 1});
        for (std::size_t y = 80; y < 120; ++y)
            for (std::size_t x = 120; x < 180; ++x)
                light.pixels[y * 300 + x] = {8, 8, 8, 1};
        auto rung = resize_lanczos(light, .37, true);
        check(std::any_of(rung.pixels.begin(), rung.pixels.end(), [](Pixel p) { return p.r < 0; }), "測試圖沒有產生振鈴");
        for (auto p : limit_to_source(rung, light).pixels)
            check(p.r >= .05f - 1e-6f && p.r <= 8 && p.b >= .03f - 1e-6f && p.a == 1, "縮小的亮點旁有黑邊");
        // 原生 CILanczosScaleTransform 的脈衝參考：大幅縮小採分段減半。
        // 容差涵蓋 GPU 取樣權重量化；一次直接縮放的最大誤差超過 .001。
        Image impulse(6048,128);
        for(std::size_t y=0;y<impulse.height;++y) for(std::size_t x=0;x<impulse.width;++x)
            impulse.pixels[y*impulse.width+x]={x==1000?1.f:0.f,0,0,1};
        auto small=resize_lanczos(impulse,768./6048);
        const float expected[]={.0032304958f,-.016996909f,.06944433f,.08572981f,-.018333439f,.004013817f};
        for(std::size_t i=0;i<6;++i)
            check(std::abs(small.pixels[8*small.width+124+i].r-expected[i])<.00035,"大幅 Lanczos 縮小與原生脈衝參考不符");
        active.json["developer_chemistry"] = {{"contrast", 1.2}, {"speedEV", .5},  {"compensation", 75},
                                              {"grain", 30},     {"acutance", 50}, {"red", 20},
                                              {"green", -20},    {"blue", 10}};
        auto treated = chemistry(input, active, 1, false);
        for (std::size_t i = 0; i < input.pixels.size(); ++i) {
            auto p = treated.pixels[i];
            check(p.a == input.pixels[i].a, "藥水改變 alpha");
            for (float v : {p.r, p.g, p.b})
                check(std::isfinite(v), "藥水出現非有限值");
        }
        check(same(input, original), "處理修改了原始輸入");
        Image precision(4096, 1);
        for (std::size_t i = 0; i < precision.width; ++i)
            precision.pixels[i] = {float(i) / 4095, float(i) / 4095, float(i) / 4095, 1};
        auto q = quantize_srgb16(precision);
        for (std::size_t i = 1; i < q.width; ++i)
            check(q.pixels[i].r > q.pixels[i - 1].r, "16-bit 匯出遺失 12-bit 階調");
        precision.pixels[0].a = .5;
        bool rejected = false;
        try {
            quantize_srgb16(precision);
        } catch (const std::invalid_argument &) {
            rejected = true;
        }
        check(rejected, "不可把透明成品偷偷當成不透明驗收");
        std::cout << "CPU 顯影／藥水／取樣／輸出數值不變量通過\n";
        return 0;
    } catch (const std::exception &e) {
        std::cerr << "底片 Smoke 失敗：" << e.what() << '\n';
        return 1;
    }
}
