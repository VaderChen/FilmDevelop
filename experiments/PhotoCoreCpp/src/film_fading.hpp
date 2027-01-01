#pragma once
#include "film_curve.hpp"

namespace photocore::film_cpu {
// 染料褪色；資料來源見 PhotoFilmFading.swift，速率的次序為青、洋紅、黃。
struct Fading {
    // 各層染料剩下的比例；shift 在掃描負片時為中灰的密度變化，在相紙上為泛黃增加的染料量。
    V remaining = V(1), shift{};
    // 見光褪色的 10^(−κE)；1 為沒有見光。
    V displayed = V(1);
    Fading(const Effects &e, const Profile &p, const Database &db, double middle) {
        const double years = p.fading ? e.get("dye_fading", 0, 0, 60) : 0;
        if (!(years > 0)) return;
        const auto left = [&](const V &rates) { return exp(rates * -years); };
        remaining = left(*p.fading);
        if (p.reversal) return;
        if (e.text("scanner_profile", "off") == "off") {
            // 相紙的保存濕度：0 為 24°C、40% RH，100（舊紀錄）為 26°C、60% RH。
            const V humid(.0159, .0069, .0066), dry(.01241, .0026, .0026);
            const double humidity = e.get("fading_humidity", 100, 0, 100) / 100;
            // 電影拷貝有自己的褪色速率，也沒有紙基的泛黃與見光褪色。
            if (graduated(e) && e.text("paper_profile", "reference").rfind("cinema", 0) == 0) {
                remaining = left(V(1, .05, .5) * (.0442 + (.1116 - .0442) * humidity));
                return;
            }
            remaining = left(humidity == 1 ? humid : dry + (humid - dry) * humidity);
            shift = V(0, 0, (humidity == 1 ? .007 : .0025 + (.007 - .0025) * humidity) * years);
            const double exposure = e.get("display_light", 0, 0, 1500) * 12 * 365.25 / 1000 * years;
            if (exposure > 0) displayed = exp(V(4.3e-6, 1.287e-5, 4.3e-6) * (-2.302585092994046 * exposure));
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
