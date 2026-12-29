#pragma once
#include "film_internal.hpp"
// 感光量計算；與 PhotoFilmSensitivityData.swift 同步。
namespace photocore::film_cpu {
// 感光層校正：在原感度與 24 色卡校正後的感度之間內插，0 與校正前完全相同。
inline V layer_sensitivity(const Effects &e, const Profile &p, std::size_t band) {
    const double amount = e.get("layer_calibration") / 100;
    return amount > 0 ? p.sensitivity[band] + (p.calibrated[band] - p.sensitivity[band]) * amount : p.sensitivity[band];
}
// 顯影前把三層感光量重新分配；color 為線性場景色。
inline V map_layers(int mapping, const V &h, const V &color) {
    if (mapping == 1) {
        const double dominance = (color.x - std::max(color.y, color.z)) / std::max(1e-7, color.x);
        return mix(V(.45 * h.x + .55 * h.y, h.z, h.y), h, smooth(.15, .65, dominance));
    }
    if (mapping == 2) {
        const double leaf = smooth(-.05, .2, (color.y - color.x) / std::max(1e-7, color.y)),
                     sky = std::pow(std::min(1., std::max(color.x, 1e-7) / std::max(color.z, 1e-7)), .6);
        return V(h.x * sky + 6 * leaf * std::max(0., color.y - color.z), h.y, h.z);
    }
    if (mapping == 3) {
        const double balance = (h.x - h.y) / std::max(1e-7, std::max(h.x, h.y));
        return V(h.x, h.y + (h.x - h.y) * (.16 + .06 * balance), h.y * (1 - .45 * balance * balance));
    }
    if (mapping == 4)
        return V(1.1 * h.x + .4 * h.z, .21 * h.y + .11 * h.z, .03 * h.z);
    return h;
}
}
