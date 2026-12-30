#pragma once
#include "film_internal.hpp"

#include <array>

namespace photocore::film_cpu {
// 預先曝光的補光，以線性光表示；見 PhotoFilmPreflash.swift。
inline V preflash(const Effects &e, bool mono) {
    static const std::array<V, 5> colors{{{0.6729, 0.997, 1.9933}, {0.8071, 1.0096, 1.4732}, {1, 1, 1}, {1.234, 0.9663, 0.6443}, {1.4927, 0.9145, 0.3953}}};
    const double amount = e.get("flash_exposure", 0, 0, 100) / 100;
    if (!(amount > 0)) return {};
    if (mono) return V(.18 * amount);
    const double x = std::clamp(e.get("flash_color", 0, -100, 100) / 50 + 2, 0., 4.);
    const int i = std::min(3, int(x));
    V out;
    for (int c = 0; c < 3; ++c) out[c] = .18 * amount * std::pow(colors[i][c], 1 - (x - i)) * std::pow(colors[i + 1][c], x - i);
    return out;
}
// 底片過期累積的灰霧與預先曝光；模型與資料來源見 PhotoFilmExpiry.swift。
struct StorageFog {
    bool active = false;
    // light 在乳劑捕光之前加上；之後乘上 gain 再加 offset，重新平衡中灰並扣掉部分灰霧，幻燈片不修正。
    V light{}, gain = V(1), offset{};
    StorageFog(const Effects &e, double strength, const Profile *profile) {
        age(e, strength, profile);
        const V flash = profile && strength > 0 ? preflash(e, profile->mono) * std::clamp(strength, 0., 1.) : V{};
        if (!(flash.y > 0)) return;
        active = true;
        const V lifted = flash * gain;
        light = light + flash;
        if (profile->viewed_directly) return;
        const double level = .18 / (.18 + lifted.x * .2126729 + lifted.y * .7151522 + lifted.z * .0721750);
        gain = gain * level;
        offset = offset * level;
    }
    bool balances() const { return gain.x != 1 || gain.y != 1 || gain.z != 1; }

  private:
    void age(const Effects &e, double strength, const Profile *profile) {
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
};
} // namespace photocore::film_cpu
