#pragma once
#include "film_revision.hpp"

namespace photocore::film_cpu {
// 加色乾版的濾色粒鑲嵌，與 PhotoFilmMosaic.swift、film.comp 的 mosaicGain 同步。
struct Mosaic {
    // 每像素的格數（不超過 1）與起伏的份量；份量 0 表示不計算。
    float scale = 1, amount = 0;
    // 這張照片從鑲嵌的哪一格開始。
    std::int32_t column0 = 0, row0 = 0;
    Mosaic(const Effects &e, const Profile &p, std::size_t width, std::size_t height) {
        const double diameter = p.mosaic_grain * e.get("grain_size", 1, .5, 4), strength = e.get("film_grain") / 100,
                     longEdge = double(std::max(width, height));
        if (!(diameter > 0) || !(strength > 0) || !(longEdge > 0) || e.text("grain_mode", "emulsion") != "emulsion") return;
        const double cells = visible_width(e) / (4 * diameter);
        scale = float(std::min(1., cells / longEdge));
        amount = float(strength * std::min(1., longEdge / cells));
        column0 = std::int32_t(e.frame() & 1023U), row0 = std::int32_t(e.frame() >> 10 & 1023U);
    }
    static uint32_t hash(uint32_t x) {
        x ^= x >> 16; x *= 0x7feb352dU; x ^= x >> 15; x *= 0x846ca68bU;
        return x ^ (x >> 16);
    }
    static std::array<float, 3> cell(int32_t x, int32_t y) {
        const uint32_t key = hash(uint32_t(x) * 0x9e3779b9U ^ uint32_t(y) * 0x85ebca6bU ^ 0x3f84d5b5U);
        int red = 0, blue = 0;
        for (uint32_t j = 1; j <= 4; ++j) {
            const uint32_t draw = hash(key ^ j * 0x63d83595U);
            for (int b = 0; b < 4; ++b) {
                const uint32_t v = (draw >> (8 * b)) & 255U;
                red += v < 66U;
                blue += v >= 162U;
            }
        }
        return {float(red) * (16.f / 66) - 1, float(16 - red - blue) * (16.f / 96) - 1, float(blue) * (16.f / 94) - 1};
    }
    V light(V open, std::size_t column, std::size_t row) const {
        if (!(amount > 0)) return open;
        const float px = (float(column) + .5f) * scale - .5f, py = (float(row) + .5f) * scale - .5f, bx = std::floor(px),
                    by = std::floor(py), fx = px - bx, fy = py - by;
        const int32_t x = int32_t(bx) + column0, y = int32_t(by) + row0;
        const auto a = cell(x, y), b = cell(x + 1, y), c = cell(x, y + 1), d = cell(x + 1, y + 1);
        const float restore = amount / std::sqrt(((1 - fx) * (1 - fx) + fx * fx) * ((1 - fy) * (1 - fy) + fy * fy));
        // 接近白色時起伏隨餘裕縮小，兩倍標準差仍在白色以內；原因見 PhotoFilmMosaic.swift。
        const V spread(.848, .645, .656);
        for (std::size_t k = 0; k < 3; ++k) {
            const float value = (a[k] * (1 - fx) + b[k] * fx) * (1 - fy) + (c[k] * (1 - fx) + d[k] * fx) * fy;
            const double transmitted = open[int(k)],
                         room = std::min(1., (1 - std::min(transmitted, 1.)) / std::max(transmitted * spread[int(k)] * amount, 1e-6));
            open[int(k)] = transmitted * std::max(0., 1 + value * room * restore);
        }
        return open;
    }
};
}
