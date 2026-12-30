#pragma once
#include "film_curve.hpp"

namespace photocore::film_cpu {
// 染料褪色；資料來源見 PhotoFilmFading.swift，速率的次序為青、洋紅、黃。
struct Fading {
    // 各層染料剩下的比例；shift 在掃描負片時為中灰的密度變化，在相紙上為泛黃增加的染料量。
    V remaining = V(1), shift{};
    Fading(const Effects &e, const Profile &p, const Database &db, double middle) {
        const double years = p.fading ? e.get("dye_fading", 0, 0, 40) : 0;
        if (!(years > 0)) return;
        const auto left = [&](const V &rates) { return exp(rates * -years); };
        remaining = left(*p.fading);
        if (p.reversal) return;
        if (e.text("scanner_profile", "off") == "off") {
            remaining = left(V(.0159, .0069, .0066));
            shift = V(0, 0, .007 * years);
            return;
        }
        const auto &light = db.lights.at(e.text("scanner_illuminant", "reference"));
        V fresh, faded;
        for (std::size_t k = 0; k < 13; ++k) {
            const V sensor = db.scanner[k] * light[k];
            fresh += sensor * std::pow(10., -(p.base[k] + dot(p.negative[k], V(middle))));
            faded += sensor * std::pow(10., -(p.base[k] + dot(p.negative[k], remaining * middle)));
        }
        shift = -log10(faded / fresh);
    }
};
} // namespace photocore::film_cpu
