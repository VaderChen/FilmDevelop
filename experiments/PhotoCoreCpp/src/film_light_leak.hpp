#pragma once
#include "film_internal.hpp"

#include <array>

namespace photocore::film_cpu {
// 漏光：光由相機背蓋的縫隙照到底片背面。模型、顏色的由來與設計值見 PhotoFilmLightLeak.swift。
struct LightLeak {
    struct Gap { double offset, width, level, lean; };
    static constexpr std::array<Gap, 4> gaps{{{0, .07, 1, .12}, {-.2, .035, .55, -.18}, {.26, .1, .3, .25}, {.04, .55, .1, 0}}};
    static constexpr double divergence = .35;
    bool active = false;
    V light{};
    // 縫隙的座標以影像左下角為原點、Y 向上；裁切後仍對齊原本整張底片的邊緣。
    double x = 0, y = 0, inward_x = 0, inward_y = 0, scale = 1, size = 1, reach = 1;

    LightLeak(const Effects &e, double strength, const Profile *profile, std::size_t width, std::size_t height) {
        const double amount = e.get("light_leak", 0, 0, 100) / 100;
        if (!(amount > 0) || !(strength > 0) || !profile) return;
        active = true;
        light = (profile->red_nearest_base ? V(1, .32 / 1.5, .02) : V(1)) * (.18 * (std::exp2(7 * amount) - 1) * std::min(1., strength));
        const double w = e.get("_frame_width", double(width), 1, 1e9), h = e.get("_frame_height", double(height), 1, 1e9);
        const double angle = e.get("light_leak_position", 90, 0, 360) * 3.14159265358979323846 / 180, sine = std::sin(angle), cosine = std::cos(angle);
        const double edge = std::min(w / 2 / std::max(std::abs(sine), 1e-6), h / 2 / std::max(std::abs(cosine), 1e-6));
        x = w / 2 + sine * edge - e.get("_origin_x", 0, -1e9, 1e9);
        y = h / 2 + cosine * edge - e.get("_origin_y", 0, -1e9, 1e9);
        inward_x = -sine; inward_y = -cosine;
        const double spread = e.get("light_leak_spread", 50, 0, 100) / 100;
        scale = 1 / std::min(w, h); size = .6 + .8 * spread; reach = .05 + .45 * spread * spread;
    }
    // px、py 為像素中心，Y 向上。
    double level(double px, double py) const {
        const double qx = (px - x) * scale, qy = (py - y) * scale;
        const double depth = std::max(qx * inward_x + qy * inward_y, 0.), along = qy * inward_x - qx * inward_y;
        double sum = 0;
        for (const Gap &g : gaps) {
            const double opening = g.width * size, width = opening + divergence * depth, aside = (along - g.offset * size - g.lean * depth) / width;
            sum += g.level * opening / width * std::exp(-.5 * aside * aside);
        }
        return sum * std::exp(-depth / reach);
    }
};
} // namespace photocore::film_cpu
