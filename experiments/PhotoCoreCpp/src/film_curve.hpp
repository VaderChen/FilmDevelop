#pragma once
#include "film_internal.hpp"
// 顯影曲線；與 PhotoFilmSpectralProfile.swift 的 density、calibrated、reversalShift 同步。
namespace photocore::film_cpu {
inline double density(double ev, const Curve &c) {
    auto soft = [](double x) { return std::max(x, 0.) + std::log1p(std::exp(-std::abs(x))); };
    return c[3] * (soft(c[2] * (ev - c[0])) - soft(c[2] * (ev - c[1]))) / (c[2] * (c[1] - c[0]));
}
struct FilmCurve {
    Curve curve;
    V gain;
    double shift;
};
// 感光層校正同時由藝術曲線內插到原廠曲線；0 或沒有原廠資料時與校正前完全相同。
inline FilmCurve film_curve(const Effects &e, const Profile &p) {
    const double amount = std::min(1., e.get("layer_calibration") / 100);
    FilmCurve result{p.curve, p.gain, p.shift};
    if (!(amount > 0) || !(p.measured[3] > 0))
        return result;
    for (std::size_t k = 0; k < 4; ++k)
        result.curve[k] += (p.measured[k] - p.curve[k]) * amount;
    result.gain = p.gain + (V(1) - p.gain) * amount;
    if (p.reversal) {
        // 中灰的穿透率固定為 18%。
        const double target = result.curve[3] + std::log10(.18);
        double low = -30, high = 30;
        for (int i = 0; i < 64; ++i) {
            const double middle = (low + high) / 2;
            (density(middle, result.curve) < target ? low : high) = middle;
        }
        result.shift = (low + high) / 2;
    }
    return result;
}
} // namespace photocore::film_cpu
