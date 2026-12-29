#pragma once
#include "film_internal.hpp"
// 顯影曲線與掃描校準；與 PhotoFilmSpectralProfile.swift 的 density、calibrated、reversalShift、
// referencePrintExposure 以及 PhotoFilmScanner.swift 的 calibration 同步。
namespace photocore::film_cpu {
inline double density(double ev, const Curve &c) {
    auto soft = [](double x) { return std::max(x, 0.) + std::log1p(std::exp(-std::abs(x))); };
    return c[3] * (soft(c[2] * (ev - c[0])) - soft(c[2] * (ev - c[1]))) / (c[2] * (c[1] - c[0]));
}
struct FilmCurve {
    Curve curve;
    V gain;
    double shift;
    // 掃描與印相時扣除片基的比例。
    double subtraction = 0;
};
// 感光層校正同時由藝術曲線內插到原廠曲線；0 或沒有原廠資料時與校正前完全相同。
inline FilmCurve film_curve(const Effects &e, const Profile &p) {
    const double amount = std::min(1., e.get("layer_calibration") / 100);
    FilmCurve result{p.curve, p.gain, p.shift};
    if (!(amount > 0) || !(p.measured[3] > 0))
        return result;
    for (std::size_t k = 0; k < 4; ++k)
        result.curve[k] += (p.measured[k] - p.curve[k]) * amount;
    if (!p.reversal) {
        result.subtraction = amount;
    } else {
        result.gain = p.gain + (V(1) - p.gain) * amount;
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
// 隨曲線改變的掃描與印相基準；未校正時直接採用匯出的數值。
struct FilmDensities {
    CalibrationData scan;
    double middle;
    V reference;
    // 未曝光片基換算成的線性曝光（中灰為 1），分別供掃描與相紙使用；0 表示不扣除。
    double black = 0;
    V print_black{};
    // 每一級場景曝光在相紙上造成的曝光級數。
    double print_gamma = 1;
};
inline FilmDensities film_densities(const FilmCurve &film, const Profile &p, const Database &db, const std::string &illuminant,
                                     const std::string &print_illuminant) {
    FilmDensities result{p.calibrations.at(illuminant), p.middle, p.reference};
    if (!(film.subtraction > 0))
        return result;
    const auto &light = db.lights.at(illuminant);
    CalibrationData &cal = result.scan;
    const double middle = result.middle = density(0, film.curve);
    const auto optical = [&](const V &d) {
        V signal;
        for (std::size_t k = 0; k < 13; ++k)
            signal += db.scanner[k] * (light[k] * std::pow(10., -(p.base[k] + (p.mono ? d.x : dot(p.negative[k], d)))));
        return -log10(max(signal / cal.base, 1e-15));
    };
    cal.middle = optical(V(middle));
    if (!p.mono) {
        std::array<V, 3> column;
        for (int c = 0; c < 3; ++c) {
            V plus(middle), minus(middle);
            plus[c] += .001;
            minus[c] -= .001;
            column[std::size_t(c)] = (optical(plus) - optical(minus)) / .002;
        }
        const V co0 = cross(column[1], column[2]);
        const double determinant = dot(column[0], co0);
        if (std::abs(determinant) > 1e-8)
            cal.inverse = {co0 / determinant, cross(column[2], column[0]) / determinant, cross(column[0], column[1]) / determinant};
    }
    cal.slope = std::max(1e-4, (density(.001, film.curve) - density(-.001, film.curve)) / .002);
    result.black = film.subtraction * std::pow(2., -middle / cal.slope);
    result.reference = V();
    for (std::size_t k = 0; k < 13; ++k)
        result.reference += p.print_sensitivity[k] * std::pow(10., -(middle + p.base[k]));
    V base;
    const auto &print_light = db.lights.at(print_illuminant);
    for (std::size_t k = 0; k < 13; ++k)
        base += p.print_sensitivity[k] * (print_light[k] * std::pow(10., -p.base[k]));
    result.print_gamma = cal.slope * std::log2(10.);
    for (int c = 0; c < 3; ++c)
        result.print_black[c] = film.subtraction * std::min(.9, std::pow(base[c] / result.reference[c], -1 / result.print_gamma));
    return result;
}
} // namespace photocore::film_cpu
