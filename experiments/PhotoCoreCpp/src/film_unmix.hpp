#pragma once
#include "film_curve.hpp"
#include "film_interimage.hpp"
// 掃描感測值還原成三層染料；CPU 光譜成像與兩種後端的銀密度補償共用。
namespace photocore::film_cpu {
using Bands = std::array<double, 13>;
// 各波段的指數一次算完再累加；累加迴圈不夾帶函式呼叫，暫存器不必反覆存取記憶體。
inline Bands transmittance(Bands exponent) {
    for (double &value : exponent)
        value = std::exp(value);
    return exponent;
}
inline std::array<V, 13> sensor_weights(const Database &db, const Bands &light) {
    std::array<V, 13> sensor;
    for (std::size_t k = 0; k < 13; ++k)
        sensor[k] = db.scanner[k] * light[k];
    return sensor;
}
inline V unmix(V optical, const Profile &p, const Database &db, const std::array<double, 13> &light,
        const CalibrationData &cal, double middle, double maximum) {
    const auto sensor = sensor_weights(db, light);
    V estimate = clamp(middle + multiply(cal.inverse, optical - cal.middle), 0, maximum),
      best = estimate;
    double bestError = 1e30;
    for (int iteration = 0; iteration <= 4; ++iteration) {
        Bands exponent;
        for (std::size_t k = 0; k < 13; ++k)
            exponent[k] = -2.302585093 * (p.base[k] + dot(p.negative[k], estimate));
        const Bands transmitted = transmittance(exponent);
        V signal, j0, j1, j2;
        std::array<V, 13> weight;
        for (std::size_t k = 0; k < 13; ++k) {
            weight[k] = sensor[k] * transmitted[k];
            signal += weight[k];
        }
        signal = max(signal, 1e-12);
        V residual = -log10(signal / cal.base) - optical;
        const double error = dot(residual, residual);
        if (error < bestError) {
            best = estimate;
            bestError = error;
        }
        if (iteration == 4 || error < 1e-12)
            break;
        // 確定要再修正一次才需要導數。
        for (std::size_t k = 0; k < 13; ++k) {
            const V dye = p.negative[k];
            j0 += weight[k] * dye.x;
            j1 += weight[k] * dye.y;
            j2 += weight[k] * dye.z;
        }
        j0 /= signal;
        j1 /= signal;
        j2 /= signal;
        V co0 = cross(j1, j2), co1 = cross(j2, j0), co2 = cross(j0, j1);
        const double determinant = dot(j0, co0);
        if (!std::isfinite(determinant) || std::abs(determinant) <= 1e-8)
            break;
        V step = V(dot(co0, residual), dot(co1, residual), dot(co2, residual)) / determinant;
        const double largest = std::max({std::abs(step.x), std::abs(step.y), std::abs(step.z)});
        if (!std::isfinite(largest))
            break;
        step *= std::min(1., .75 / std::max(largest, 1e-12));
        estimate = clamp(estimate - step, 0, maximum);
    }
    return best - middle;
}
// 額外的銀使整張片子變濃，掃描時補回曝光（級），讓中灰不變；修訂前為 0。與 PhotoFilmScanner.silverAnchor 同步。
inline double silver_anchor(const Effects &e, const Profile &p, const Database &db, const std::array<double, 13> &light,
                     const FilmDensities &densities, double maximum) {
    const double silver = extra_silver(e);
    if (!revised(e) || silver == 0)
        return 0;
    if (p.reversal)
        return -silver * std::log2(.18);
    const auto &cal = densities.scan;
    const double middle = densities.middle, correction = e.get("scan_density_correction", 100) / 100;
    V signal;
    for (std::size_t k = 0; k < 13; ++k)
        signal += db.scanner[k] * (light[k] * std::pow(10., -(p.base[k] + (p.mono ? middle : dot(film_dyes(e, p, k), V(middle))) + silver * middle)));
    const V logD = -log10(max(signal / cal.base, 1e-12)) - cal.middle;
    const V separated = !p.mono && correction > 0 ? unmix(logD + cal.middle, p, db, light, cal, middle, maximum) : multiply(cal.inverse, logD);
    double stops = dot(logD * (1 - correction) + separated * correction, w) / cal.slope;
    if (densities.black > 0)
        stops = std::log2(std::max(1e-12, (std::exp2(stops) - densities.black) / (1 - densities.black)));
    return -stops;
}
} // namespace photocore::film_cpu
