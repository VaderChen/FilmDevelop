#pragma once
#include "film_internal.hpp"

// 層間效應：各感色層依已形成的密度釋放抑制劑，擴散後壓低相鄰色層與同層的顯影。
// 收到的量減去「同曝光的灰階會收到的量」後換算成曝光偏移，均勻灰階的結果因此不變。
// 定義、校準依據與常數須與 PhotoFilmInterimage.swift 同步。
namespace photocore::film_cpu {
inline const std::array<V, 3> interimage_matrix{V(.25, .65, .35), V(.5, .25, .5), V(.35, .65, .25)};
// 每層在釋放層全密度時的曝光偏移（EV）；0 為關閉。
inline V interimage_strength(const Effects &e, const Profile &p) {
    const double amount = e.get("interimage_amount") / 100;
    if (!(amount > 0) || p.mono)
        return {};
    const double toe = p.curve[0], shoulder = p.curve[1], bend = p.curve[2], maximum = p.curve[3];
    auto soft = [](double x) { return std::max(x, 0.) + std::log1p(std::exp(-std::abs(x))); };
    double low = toe - 40, high = shoulder + 40;
    for (int i = 0; i < 60; ++i) {
        const double middle = (low + high) / 2,
                     density = maximum * (soft(bend * (middle - toe)) - soft(bend * (middle - shoulder))) / (bend * (shoulder - toe));
        (density < std::min(1., maximum / 2) ? low : high) = middle;
    }
    auto sigmoid = [](double x) { return 1 / (1 + std::exp(-x)); };
    const double slope = (sigmoid(bend * (low - toe)) - sigmoid(bend * (low - shoulder))) / (shoulder - toe);
    return V(.42, .45, .25) * (amount / slope);
}
} // namespace photocore::film_cpu
