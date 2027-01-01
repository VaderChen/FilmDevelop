#pragma once
#include "film_revision.hpp"
#include "film_math.hpp"
#include <optional>
#include <vector>

namespace photocore::film_cpu {
// 沖印店掃描底片時的銳化與顆粒抑制；算法、來源與設計值見 PhotoFilmScanSharpness.swift。
struct ScanSharpness {
    static constexpr double columns = 2760, middle = .3, grain = .5, high = 3;
    double amount = 0, sigma = 0; // sigma 以輸出像素計

    static std::optional<ScanSharpness> active(const Effects &e, double strength, const Profile *profile, std::size_t width, std::size_t height) {
        const double amount = e.get("scan_sharpness", 0, 0, 100) / 100 * std::clamp(strength, 0., 1.);
        if (!profile || !(amount > 0) || e.text("scanner_source", "film") != "film") return std::nullopt;
        return ScanSharpness{amount, std::sqrt(2.) * double(std::max(width, height)) * frame_scale(e) / columns};
    }
    static double encode(double v) { return v <= .0031308 ? 12.92 * v : 1.055 * std::pow(v, 1 / 2.4) - .055; }
    static double decode(double v) { return v <= .04045 ? v / 12.92 : std::pow((v + .055) / 1.055, 2.4); }
    static V light(const Pixel &p) { const V c = rgb(p) / p.a; return V(std::clamp(c.x, 0., 1.), std::clamp(c.y, 0., 1.), std::clamp(c.z, 0., 1.)); }
    static V encoded(const Pixel &p) { const V v = light(p); return V(encode(v.x), encode(v.y), encode(v.z)); }
    static double luminance(const V &v) { return dot(v, V(.2126, .7152, .0722)); }
    static Pixel spread(const Pixel &p) { return p.a > 0 ? pixel(encoded(p) * p.a, p.a) : Pixel{0, 0, 0, 0}; }
    // 低頻以外的部分：亮度、三色同步變化的量、三色變化的總量。
    static Pixel field(const Pixel &p, const Pixel &low) {
        if (!(p.a > 0) || !(low.a > 0)) return {0, 0, 0, 0};
        const V m = encoded(p) - rgb(low) / low.a;
        return pixel(V(luminance(m), m.x * m.y + m.y * m.z + m.x * m.z, dot(m, m)) * p.a, p.a);
    }
    Pixel apply(const Pixel &p, const Pixel &low, const Pixel &blurred) const {
        if (!(p.a > 0) || !(low.a > 0) || !(blurred.a > 0)) return p;
        const V x = encoded(p), m = x - rgb(low) / low.a, f = rgb(blurred) / blurred.a;
        const double y = luminance(m), t = std::clamp((std::clamp(f.y / (f.z + 1e-7), 0., 1.) - .25) / .5, 0., 1.), edge = t * t * (3 - 2 * t),
                     detail = amount * ((middle - 1) * (1 - edge) * f.x + (grain - 1 + (high - grain) * edge) * (y - f.x));
        auto finish = [&](double value, double component) { return decode(std::clamp(value + detail - amount * (component - y), 0., 1.)); };
        return pixel((V(finish(x.x, m.x), finish(x.y, m.y), finish(x.z, m.z)) + rgb(p) / p.a - light(p)) * p.a, p.a);
    }
};
// 分段計算；每段上下多帶兩個半徑的列，結果與整張一起算相同，暫存只有一段。
inline Image scan_sharpness(Image image, const Effects &e, double strength, const Profile *profile) {
    const auto setting = ScanSharpness::active(e, strength, profile, image.width, image.height);
    if (!setting) return image;
    const std::size_t width = image.width, height = image.height, margin = 2 * std::max<std::size_t>(1, std::size_t(std::ceil(4 * setting->sigma))), step = std::max<std::size_t>(256, margin);
    std::vector<Pixel> before; // 已被結果覆寫、下一段仍要讀取的原始列
    std::size_t kept = 0;
    for (std::size_t first = 0; first < height; first += step) {
        const std::size_t last = std::min(height, first + step), top = first > margin ? first - margin : 0, bottom = std::min(height, last + margin);
        Image part(width, bottom - top);
        for (std::size_t y = top; y < bottom; ++y) {
            const Pixel *row = y < first ? before.data() + (y - kept) * width : image.pixels.data() + y * width;
            std::copy(row, row + width, part.pixels.data() + (y - top) * width);
        }
        Image low = part;
        update_pixels(low, [](Pixel &p, std::size_t) { p = ScanSharpness::spread(p); });
        low = gaussian(std::move(low), setting->sigma);
        Image field = part;
        update_pixels(field, [&](Pixel &p, std::size_t i) { p = ScanSharpness::field(p, low.pixels[i]); });
        field = gaussian(std::move(field), setting->sigma);
        kept = last > margin ? last - margin : 0;
        before.assign(part.pixels.begin() + long((kept - top) * width), part.pixels.begin() + long((last - top) * width));
        update_pixels(part, [&](Pixel &p, std::size_t i) { p = setting->apply(p, low.pixels[i], field.pixels[i]); });
        std::copy(part.pixels.begin() + long((first - top) * width), part.pixels.begin() + long((last - top) * width), image.pixels.begin() + long(first * width));
    }
    return image;
}
}
