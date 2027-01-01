#pragma once
#include "film_internal.hpp"

#include <array>
#include <cstdint>
#include <vector>

namespace photocore::film_cpu {
// 底片上的灰塵、毛屑與刮痕；統計來源、物理方向與設計值見 PhotoFilmDust.swift。
struct FilmDust {
    static constexpr int tile = 32, steps = 32;
    enum Kind { dirt, dust, longHair, shortHair, scratch };
    // 每張 36 × 24 mm 的數量，以及面積（平方微米）的 33 個分位數。
    static constexpr std::array<double, 5> counts{270, 763.1, 39.8, 134.1, 19.5};
    static constexpr double areas[5][steps + 1] = {
        {0, 46, 137, 262, 416, 597, 804, 1037, 1296, 1582, 1896, 2239, 2613, 3020, 3463, 3946, 4472, 5045, 5673, 6363, 7123, 7966, 8906, 9965, 11169, 12557, 14186, 16145, 18583, 21781, 26371, 34388, 58218},
        {0, 1012, 1266, 1457, 1619, 1764, 1897, 2024, 2146, 2264, 2381, 2496, 2611, 2726, 2842, 2960, 3081, 3205, 3333, 3466, 3605, 3752, 3908, 4075, 4257, 4457, 4681, 4938, 5243, 5622, 6136, 6973, 9213},
        {0, 8715, 12388, 15370, 18028, 20499, 22855, 25140, 27383, 29606, 31827, 34061, 36320, 38619, 40969, 43383, 45877, 48466, 51169, 54007, 57006, 60198, 63624, 67335, 71403, 75924, 81041, 86972, 94080, 103042, 115361, 135789, 192090},
        {0, 2147, 3195, 4072, 4868, 5618, 6342, 7049, 7749, 8447, 9149, 9858, 10579, 11316, 12072, 12853, 13662, 14504, 15387, 16317, 17303, 18356, 19489, 20720, 22073, 23582, 25296, 27287, 29683, 32713, 36897, 43869, 63240},
        {2506, 7518, 11707, 15666, 19639, 23729, 28002, 32509, 37298, 42414, 47907, 53834, 60256, 67247, 74893, 83297, 92584, 102905, 114452, 127466, 142255, 159226, 178924, 202098, 229819, 263668, 306110, 361236, 436474, 547153, 732185, 1140231, 3318405}};

    bool active = false, dark = false;
    double strength = 1, white = 1;
    std::size_t width = 0, height = 0, columns = 0;
    std::vector<std::int32_t> index; // 每一格在 values 的起點；-1 為沒有痕跡
    std::vector<float> values;       // 擋住的光，0 為沒有

    static double random(std::uint32_t seed, std::uint32_t kind, std::uint32_t item, std::uint32_t channel) {
        std::uint32_t h = seed * 0x9E3779B1u ^ (kind + 1) * 0x85EBCA77u ^ (item + 1) * 0xC2B2AE3Du ^ (channel + 1) * 0x27D4EB2Fu;
        h ^= h >> 16; h *= 0x7FEB352Du; h ^= h >> 15; h *= 0x846CA68Bu; h ^= h >> 16;
        return (double(h) + .5) / 4294967296.;
    }
    static double area(int kind, double u) {
        const double at = u * steps; const int i = std::min(steps - 1, int(at));
        return areas[kind][i] + (areas[kind][i + 1] - areas[kind][i]) * (at - i);
    }

    static bool enabled(const Effects &e, double amount, const Profile *profile) {
        return profile && amount > 0 && (e.get("film_dust", 0, 0, 100) > 0 || e.get("film_scratches", 0, 0, 100) > 0);
    }
    FilmDust(const Effects &e, double amount, const Profile *profile, std::size_t w, std::size_t h) : width(w), height(h) {
        const double dusty = e.get("film_dust", 0, 0, 100) / 100, worn = e.get("film_scratches", 0, 0, 100) / 100;
        if (!enabled(e, amount, profile) || !w || !h) return;
        active = true; dark = profile->dark_dust; strength = std::min(1., amount / .2);
        white = e.text("scanner_source", "film") == "paper" ? .95 : 1;
        columns = (w + tile - 1) / tile;
        index.assign(columns * ((h + tile - 1) / tile), -1);
        // 整格底片的像素尺寸與這張影像左下角在其中的位置（Y 向上）；裁切後痕跡仍留在原本的位置。
        const double fw = e.get("_frame_width", double(w), 1, 1e9), fh = e.get("_frame_height", double(h), 1, 1e9), ox = e.get("_origin_x", 0, -1e9, 1e9), oy = e.get("_origin_y", 0, -1e9, 1e9);
        const bool upright = fh > fw;
        const double longer = std::max(fw, fh), shorter = std::min(fw, fh), millimeters = e.get("film_width_mm", 36, 8, 120), scale = longer / (millimeters * 1000), across = shorter / scale, along = millimeters * 1000;
        const double film = std::round(std::min(12., along * across / 864e6) * 50) / 50;
        const auto seed = std::uint32_t(std::lround(e.get("dust_pattern", 1, 1, 100))) ^ e.frame();
        // 痕跡成群出現：6 × 4 區的疏密不同。
        std::array<double, 25> share{};
        for (std::uint32_t i = 0; i < 24; ++i) { const double u = random(seed, 9, i, 0); share[i + 1] = share[i] + .25 + 2.25 * u * u; }
        for (int kind = 0; kind < 5; ++kind) {
            const double level = kind == scratch ? worn : dusty * dusty;
            const auto count = std::uint32_t(std::ceil(counts[std::size_t(kind)] * film * level));
            for (std::uint32_t i = 0; i < count; ++i) {
                auto u = [&](std::uint32_t channel) { return random(seed, std::uint32_t(kind), i, channel); };
                const double pick = u(0) * share[24]; int cell = 0;
                while (cell < 23 && share[std::size_t(cell + 1)] < pick) ++cell;
                double x = (cell % 6 + u(1)) * along / 6, y = (cell / 6 + u(2)) * across / 4, angle = 2 * 3.14159265358979323846 * u(4);
                const bool handled = kind == scratch && u(8) >= .75;
                if (kind == scratch && !handled) angle = .05 * (2 * u(4) - 1);
                if (upright) { const double turned = across - y; y = x; x = turned; angle += 3.14159265358979323846 / 2; }
                place(kind, x * scale - ox, double(h) - (y * scale - oy), area(kind, u(3)), -angle, scale, kind == scratch ? (handled ? 5000 : along) : 7000, {u(5), u(6), u(7)});
            }
        }
    }

    float &value(std::size_t x, std::size_t y) {
        auto &start = index[y / tile * columns + x / tile];
        if (start < 0) { start = std::int32_t(values.size()); values.resize(values.size() + tile * tile, 0); }
        return values[std::size_t(start) + y % tile * tile + x % tile];
    }
    void cover(std::size_t x, std::size_t y, double amount) { float &v = value(x, y); v = float(1 - (1 - double(v)) * (1 - amount)); }

    // x、y 為像素座標（Y 向下），area 為平方微米，scale 為每微米的像素數，longest 為最長的長度（微米）。
    void place(int kind, double x, double y, double area, double angle, double scale, double longest, std::array<double, 3> u) {
        if (kind == dirt || kind == dust) {
            const double radius = std::sqrt(std::max(area, 300.) / 3.14159265358979323846) * scale, ratio = std::sqrt(kind == dust ? .75 + .25 * u[0] : .45 + .5 * u[0]), rough = kind == dust ? .08 : .28;
            // 比一個像素小的灰塵依面積變淡。
            const double drawn = std::max(radius, .6), a = drawn / ratio, b = drawn * ratio, opacity = (.55 + .45 * u[2]) * std::min(1., radius * radius / (drawn * drawn)) * strength, soft = std::max(.5, .12 * drawn), reach = a * (1 + 2.2 * rough) + soft + 1;
            const double c = std::cos(angle), s = std::sin(angle);
            each(x - reach, x + reach, y - reach, y + reach, [&](std::size_t px, std::size_t py) {
                const double dx = double(px) + .5 - x, dy = double(py) + .5 - y, p = (dx * c + dy * s) / a, q = (-dx * s + dy * c) / b, turn = std::atan2(q, p);
                const double edge = 1 + rough * (std::sin(2 * turn + 6.3 * u[1]) + .7 * std::sin(3 * turn + 17 * u[1]) + .5 * std::sin(5 * turn + 31 * u[1]));
                const double v = std::clamp(.5 + (edge - std::hypot(p, q)) * drawn / (2 * soft), 0., 1.);
                if (v > 0) cover(px, py, opacity * v);
            });
            return;
        }
        // 毛屑與刮痕：寬度固定，長度由面積決定；以短直線連成曲線。
        double wide = kind == scratch ? 6 + 10 * u[0] : 12 + 14 * u[0];
        const double length = std::min(area / wide, longest);
        if (kind != scratch) wide = std::max(wide, area / length);
        if (!(length * scale > 1)) return;
        const double bend = (2 * u[1] - 1) * (kind == longHair ? 2.6 : kind == shortHair ? 1.6 : .03), wave = kind == scratch ? 0 : .6;
        const double half = wide * scale / 2, opacity = (kind == scratch ? .25 + .5 * u[2] : .5 + .5 * u[2]) * strength;
        const int pieces = std::clamp(int(length * scale / 6), 8, 400);
        std::vector<std::array<double, 2>> points{{0, 0}};
        std::array<double, 2> sum{0, 0};
        for (int i = 0; i < pieces; ++i) {
            const double s = (i + .5) / pieces - .5, turn = angle + bend * (s + wave * std::sin(5 * s + 6.3 * u[2])), step = length * scale / pieces;
            points.push_back({points.back()[0] + std::cos(turn) * step, points.back()[1] + std::sin(turn) * step});
            sum[0] += points.back()[0]; sum[1] += points.back()[1];
        }
        const double mx = x - sum[0] / (pieces + 1), my = y - sum[1] / (pieces + 1);
        for (auto &p : points) { p[0] += mx; p[1] += my; }
        // 每個像素只算在最近的一段，相鄰兩段的接點不會重疊變濃。
        const double reach = half + 1;
        for (int i = 0; i < pieces; ++i) {
            const auto [x0, y0] = points[std::size_t(i)]; const auto [x1, y1] = points[std::size_t(i + 1)];
            const double dx = x1 - x0, dy = y1 - y0, square = dx * dx + dy * dy + 1e-12;
            auto distance = [&](int k, double px, double py) {
                if (k < 0 || k >= pieces) return 1e30;
                const auto [ax, ay] = points[std::size_t(k)]; const auto [bx, by] = points[std::size_t(k + 1)];
                const double ex = bx - ax, ey = by - ay, t = std::clamp(((px - ax) * ex + (py - ay) * ey) / (ex * ex + ey * ey + 1e-12), 0., 1.);
                return std::hypot(px - ax - t * ex, py - ay - t * ey);
            };
            each(std::min(x0, x1) - reach, std::max(x0, x1) + reach, std::min(y0, y1) - reach, std::max(y0, y1) + reach, [&](std::size_t px, std::size_t py) {
                const double cx = double(px) + .5, cy = double(py) + .5, t = std::clamp(((cx - x0) * dx + (cy - y0) * dy) / square, 0., 1.), d = std::hypot(cx - x0 - t * dx, cy - y0 - t * dy);
                const double v = std::clamp(half + .5 - d, 0., std::min(1., 2 * half));
                if (v > 0 && d < distance(i - 1, cx, cy) && d <= distance(i + 1, cx, cy)) cover(px, py, opacity * v);
            });
        }
    }
    template <class F> void each(double x0, double x1, double y0, double y1, F body) const {
        const auto low = [](double v, std::size_t end) { return std::size_t(std::clamp(std::floor(v), 0., double(end))); };
        const auto high = [](double v, std::size_t end) { return std::size_t(std::clamp(std::ceil(v), 0., double(end))); };
        for (std::size_t y = low(y0, height), bottom = high(y1, height); y < bottom; ++y)
            for (std::size_t x = low(x0, width), right = high(x1, width); x < right; ++x) body(x, y);
    }

    static double encode(double v) { return v <= .0031308 ? 12.92 * v : 1.055 * std::pow(v, 1 / 2.4) - .055; }
    static double decode(double v) { return v <= .04045 ? v / 12.92 : std::pow((v + .055) / 1.055, 2.4); }
    // 擋住光的痕跡在負片的成品上變白，在正片上變黑。
    Pixel apply(const Pixel &p, double amount) const {
        if (!(amount > 0) || !(p.a > 0)) return p;
        if (dark) return pixel(rgb(p) * (1 - amount), p.a);
        auto lift = [&](double v) { const double x = std::clamp(v, 0., 1.), y = encode(x); return decode(y + std::max(0., white - y) * amount) + v - x; };
        const V c = rgb(p) / p.a;
        return pixel(V(lift(c.x), lift(c.y), lift(c.z)) * p.a, p.a);
    }
};
inline Image film_dust(Image image, const Effects &e, double strength, const Profile *profile) {
    const FilmDust marks(e, strength, profile, image.width, image.height);
    if (!marks.active) return image;
    update_pixels(image, [&](Pixel &p, std::size_t i) {
        const std::size_t x = i % image.width, y = i / image.width; const auto start = marks.index[y / FilmDust::tile * marks.columns + x / FilmDust::tile];
        if (start >= 0) p = marks.apply(p, marks.values[std::size_t(start) + y % FilmDust::tile * FilmDust::tile + x % FilmDust::tile]);
    });
    return image;
}
} // namespace photocore::film_cpu
