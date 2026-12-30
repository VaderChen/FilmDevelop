#pragma once
#include "film_revision.hpp"

namespace photocore::film_cpu {
// 紅外線黑白片真正收到的曝光；公式與資料來源見 PhotoFilmInfraredExposure.swift。
struct InfraredExposure {
    bool active = false;
    double amount = 0, infrared = 0;
    std::array<double, 7> estimate{};
    V visible;
    InfraredExposure(const Effects &e, double strength, const Profile *profile) {
        if (!profile || !profile->infrared || !(strength > 0)) return;
        const auto &data = *profile->infrared;
        active = true;
        amount = std::min(1., strength);
        const double filter = e.get("monochrome_filter_strength", 100, 0, 100) / 100 * filter_strength(e, amount);
        const auto &open = data.filters.at("none"), &chosen = data.filters.at(e.text("monochrome_filter", "none"));
        const double total = (1 - filter + chosen.first * filter + data.infrared) / data.metering;
        visible = (open.second * (1 - filter) + chosen.second * (chosen.first * filter)) / total;
        infrared = data.infrared / total;
        estimate = data.estimate;
    }
    double light(const V &color) const {
        const V c = max(color, 0);
        const auto &[sky, warm, gain, limit, blue, low, high] = estimate;
        const double base = c.x * std::pow(std::min(1., std::max(c.x, 1e-7) / std::max(c.z, 1e-7)), sky) + warm * std::max(0., c.x - c.y),
                     leaf = gain * std::max(0., c.y - c.z) * smooth(0, blue, (c.y - c.z) / std::max(1e-7, c.y))
                         * smooth(low, high, (c.y - c.x) / std::max(1e-7, std::max(c.x, c.y)));
        return dot(c, visible) + infrared * (base + std::max(0., limit - base) * leaf / (limit + leaf));
    }
};
} // namespace photocore::film_cpu
