// 逐位元比對 pixel_transfer.hpp 與 e9b17d4 的 codec.cpp 原始逐點公式，並輸出耗時。
#include "pixel_transfer.hpp"
#include <chrono>
#include <iostream>
using namespace photocore;
using namespace photocore::film_cpu;

namespace {
// 參考實作保留原始寫法，不隨最佳化同步修改。
double fromSRGB(double v) { return v <= .04045 ? v / 12.92 : std::pow((v + .055) / 1.055, 2.4); }
double toSRGB(double v) { return v <= .0031308 ? v * 12.92 : 1.055 * std::pow(v, 1 / 2.4) - .055; }

Image referenceDecode(const std::vector<uint16_t> &pixels, size_t w, size_t h, bool mask) {
    Image image(w, h);
    for (size_t i = 0; i < image.pixels.size(); ++i) {
        const float a = pixels[i * 4 + 3] / 65535.f;
        auto component = [&](size_t c) { double value = pixels[i * 4 + c] / 65535.; return float((mask ? value : fromSRGB(value)) * a); };
        image.pixels[i] = {component(0), component(1), component(2), a};
    }
    return image;
}
Image referenceDisplay(const std::vector<unsigned char> &rgb8, size_t w, size_t h) {
    Image image(w, h);
    for (size_t i = 0; i < image.pixels.size(); ++i)
        image.pixels[i] = {float(fromSRGB(rgb8[i * 3] / 255.)), float(fromSRGB(rgb8[i * 3 + 1] / 255.)), float(fromSRGB(rgb8[i * 3 + 2] / 255.)), 1};
    return image;
}
bool referenceEncode(const Image &image, const Matrix &m, double gamma, unsigned depth, bool flat, std::vector<unsigned char> &bytes) {
    bytes.assign(image.pixels.size() * 4 * (depth / 8), 0);
    for (size_t i = 0; i < image.pixels.size(); ++i) {
        const auto p = image.pixels[i];
        double a = flat ? 1 : std::clamp(double(p.a), 0., 1.);
        auto color = multiply(m, a > 0 ? rgb(p) / a : V(0));
        std::array<double, 4> rgba{color.x, color.y, color.z, a};
        for (size_t c = 0; c < 4; ++c) {
            double value = rgba[c];
            if (c < 3) value = gamma > 0 ? std::pow(std::max(value, 0.), 1 / gamma) : toSRGB(value);
            if (!std::isfinite(value)) return false;
            value = std::clamp(value, 0., 1.);
            if (depth == 16) { uint16_t word = uint16_t(std::round(value * 65535)); std::memcpy(bytes.data() + (i * 4 + c) * 2, &word, 2); }
            else bytes[i * 4 + c] = static_cast<unsigned char>(std::round(value * 255));
        }
    }
    return true;
}
int failures = 0;
template<class Before, class After, class Equal> void check(const std::string &name, Before before, After after, Equal equal) {
    using Clock = std::chrono::steady_clock;
    const auto a = Clock::now(); auto expected = before();
    const auto b = Clock::now(); auto actual = after();
    const auto c = Clock::now(); const bool same = equal(expected, actual);
    failures += !same;
    std::cout << (same ? "一致  " : "不一致 ") << name << "  " << std::chrono::duration<double, std::milli>(b - a).count() << " → "
              << std::chrono::duration<double, std::milli>(c - b).count() << " ms\n";
}
bool sameImage(const Image &a, const Image &b) {
    return a.width == b.width && a.height == b.height && !std::memcmp(a.pixels.data(), b.pixels.data(), a.pixels.size() * sizeof(Pixel));
}
}
int main(int argc, char **argv) {
    // 前 65536 點走完全部 16 bit 數值；小尺寸檢查未達平行門檻的路徑。
    const bool quick = argc > 1 && std::string(argv[1]) == "--quick";
    for (const auto &extent : std::vector<std::pair<size_t, size_t>>{{1, 1}, {97, 61}, {quick ? 512u : 6000u, quick ? 384u : 4000u}}) {
        const size_t w = extent.first, h = extent.second;
        std::vector<uint16_t> pixels(w * h * 4); uint32_t seed = 7;
        for (size_t i = 0; i < w * h; ++i) {
            for (size_t c = 0; c < 3; ++c) { seed = seed * 1664525u + 1013904223u; pixels[i * 4 + c] = i < 65536 ? uint16_t(i) : uint16_t(seed >> 16); }
            pixels[i * 4 + 3] = i % 11 == 0 ? 0 : i % 7 == 0 ? uint16_t(seed >> 9) : 65535;
        }
        const auto size = std::to_string(w) + "x" + std::to_string(h) + " ";
        for (bool mask : {false, true})
            check(size + (mask ? "遮罩 RGBA16" : "照片 RGBA16"), [&] { return referenceDecode(pixels, w, h, mask); },
                  [&] { return filmdevelop::decode_rgba16(pixels.data(), w, h, mask); }, sameImage);
        std::vector<unsigned char> rgb8(w * h * 3);
        for (size_t i = 0; i < rgb8.size(); ++i) rgb8[i] = static_cast<unsigned char>(i * 31 >> 2);
        check(size + "RAW 顯示 RGB8", [&] { return referenceDisplay(rgb8, w, h); }, [&] { return filmdevelop::decode_display_rgb8(rgb8.data(), w, h); }, sameImage);
        Image image = referenceDecode(pixels, w, h, false);
        // 廣色域矩陣會產生負值與大於 1 的數值。
        const Matrix matrix{V(1.3, -.25, -.05), V(-.12, 1.17, -.05), V(.01, -.14, 1.13)};
        for (double gamma : {0., 2.2}) for (unsigned depth : {8u, 16u}) for (bool flat : {false, true}) {
            auto encode = [&](auto function) { std::vector<unsigned char> bytes; const bool ok = function(image, matrix, gamma, depth, flat, bytes); return std::pair(ok, std::move(bytes)); };
            check(size + "輸出 " + std::to_string(depth) + " bit" + (gamma > 0 ? " gamma" : " sRGB") + (flat ? " 黑底" : " alpha"),
                  [&] { return encode(referenceEncode); }, [&] { return encode(filmdevelop::encode_rgba); },
                  [](const auto &a, const auto &b) { return a.first && a == b; });
        }
        for (float bad : {std::numeric_limits<float>::quiet_NaN(), std::numeric_limits<float>::infinity()}) {
            image.pixels.back().g = bad; image.pixels.back().a = 1; std::vector<unsigned char> bytes;
            const bool expected = referenceEncode(image, matrix, 0, 8, false, bytes), actual = filmdevelop::encode_rgba(image, matrix, 0, 8, false, bytes);
            failures += expected || actual;
        }
    }
    std::cout << (failures ? "失敗\n" : "全部一致\n");
    return failures ? 1 : 0;
}
