#pragma once
#include "film_internal.hpp"

namespace photocore::film_cpu {
// 底片過期累積的灰霧；模型與資料來源見 PhotoFilmExpiry.swift。
struct StorageFog {
    bool active = false;
    // light 在乳劑捕光之前加上；之後乘上 gain 再加 offset，重新平衡中灰並扣掉部分灰霧，幻燈片不修正。
    V light{}, gain = V(1), offset{};
    StorageFog(const Effects &e, double strength, const Profile *profile) {
        const double years = profile && profile->storage_fog ? e.get("expired_years", 0, 0, 60) : 0;
        const double amount = std::clamp(strength, 0., 1.);
        if (!(years > 0) || !(amount > 0)) return;
        active = true;
        const double dose = years * .1, lowest = .34;
        light = *profile->storage_fog * (.18 * amount * (dose < lowest ? std::pow(lowest, .61) * dose / lowest : std::pow(dose, .61)));
        const bool printed = profile->mapping == 5; // 負片印在電影正片上，見 PhotoFilmStock.isPrintedNegative
        if (profile->reversal && !printed) return;
        const V removed = light * (printed || e.text("scanner_source", "film") == "paper" ? 0 : .5), left = V(.18) + light - removed;
        gain = V(.18 / left.x, .18 / left.y, .18 / left.z);
        offset = removed * gain * -1.;
    }
    bool balances() const { return gain.x != 1 || gain.y != 1 || gain.z != 1; }
};
} // namespace photocore::film_cpu
