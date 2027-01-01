#pragma once
#include "film_internal.hpp"
#include "film_revision.hpp"
// 感光量計算；與 PhotoFilmSensitivityData.swift 同步。
namespace photocore::film_cpu {
// 感光層校正：在原感度與 24 色卡校正後的感度之間內插，0 與校正前完全相同。
inline V layer_sensitivity(const Effects &e, const Profile &p, std::size_t band) {
    const double amount = e.get("layer_calibration") / 100;
    return amount > 0 ? p.sensitivity[band] + (p.calibrated[band] - p.sensitivity[band]) * amount : p.sensitivity[band];
}
// 紅感層提升：補足 RGB 還原光譜在 650 nm 以上低估的反射，中性灰不變。
inline double red_lift(const Effects &e, const Profile &p) { return p.red_lift * e.get("layer_calibration") / 100; }
// 葉綠素在 675 nm 的吸收不會出現在還原光譜中，綠感層明顯較高時減少紅感層；中性灰不變。
inline double leaf_cut(const Effects &e, const Profile &p) { return p.leaf_cut * e.get("layer_calibration") / 100; }
inline double refine_red(const V &h, double lift, double leaf) {
    const double red = h.x + lift * std::max(0., h.x - h.y);
    return red * (1 - leaf * smooth(0, .2, (h.y - std::max(red, h.z)) / std::max(h.y, 1e-9)));
}
// 血紅素在 540–577 nm 的吸收不會出現在還原光譜中，膚色的紅感層因此少曝光；第二版效果計算才修正。
inline std::array<double, 2> skin_lift(const Effects &e, const Profile &p) {
    const double amount = refined(e) ? e.get("layer_calibration") / 100 : 0;
    return {p.skin_lift[0] * amount, p.skin_lift[1] * amount};
}
inline double skin_gate(const V &c) {
    const double warm = c.x / std::max(c.y, 1e-9), soft = c.y / std::max(c.z, 1e-9);
    return smooth(1, 1.5, warm) * (1 - smooth(3, 5, warm)) * smooth(.75, 1.1, soft) * (1 - smooth(1.9, 3, soft));
}
// 正片直接觀看染料；校正時內插到原廠光譜的染料。
inline V film_dyes(const Effects &e, const Profile &p, std::size_t band) {
    const double amount = e.get("layer_calibration") / 100;
    return amount > 0 ? p.negative[band] + (p.calibrated_dyes[band] - p.negative[band]) * amount : p.negative[band];
}
// 片種調色參數；三項原廠資料齊全的正片隨感光層校正淡出，完全淡出時為空。
inline std::vector<double> character_recipe(const Effects &e, const Profile &p) {
    if (p.character.empty())
        return {};
    if (p.character.size() != 6)
        throw std::runtime_error("底片風格參數長度不符");
    const double keep = p.character_fades ? 1 - std::clamp(e.get("layer_calibration") / 100, 0., 1.) : 1;
    if (keep == 1)
        return p.character;
    if (keep == 0)
        return {};
    const double identity[]{1, 0, 1, 1, 0, 0};
    std::vector<double> r(6);
    for (std::size_t i = 0; i < 6; ++i)
        r[i] = identity[i] + (p.character[i] - identity[i]) * keep;
    return r;
}
// 「效果計算」新版改用的感光層分配；沒有時沿用 mapping。
inline const std::array<V, 3> *revised_layers(const Effects &e, const Profile &p) {
    const auto *tone = revised_tone(e, p);
    return tone && tone->layers ? &*tone->layers : nullptr;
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
    if (mapping == 5) {
        const V open(std::max(0., h.x), std::max(0., h.y), std::max(0., h.z)),
                stops(std::log(open.x + .007), std::log(open.y + .007), std::log(open.z + .007));
        return V(open.x * std::exp(.439 * stops.x - .254 * stops.y - .185 * stops.z),
                 open.y * std::exp(-.194 * stops.x + .288 * stops.y - .094 * stops.z),
                 open.z * std::exp(.015 * stops.x + .011 * stops.y - .026 * stops.z));
    }
    if (mapping == 4)
        return V(1.1 * h.x + .4 * h.z, .21 * h.y + .11 * h.z, .03 * h.z);
    return h;
}
}
