#pragma once
#include "film_revision.hpp"
// 顯影曲線與掃描校準；與 PhotoFilmSpectralProfile.swift 的 density、calibrated、pushed、reversalShift、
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
    // 增感／減感時掃描器與相紙仍依據的正常斜率；0 表示正常沖洗。
    double normal_slope = 0;
    // 過曝到飽和的負片沖印時再提亮的密度。
    double print_lift = 0;
};
inline double middle_slope(const Curve &c) { return std::max(1e-4, (density(.001, c) - density(-.001, c)) / .002); }
// 互易律失效的三層損失（級）與反差倍率；與 PhotoFilmReciprocity.swift 同步。
struct Reciprocity {
    V loss;
    double contrast = 1;
    // 各層曝光要扣除的級數：反差的支點在補償後的正確曝光。
    V offset() const { return loss * contrast; }
};
inline Reciprocity reciprocity(const Effects &e, const Profile &p) {
    const double seconds = e.get("exposure_seconds", 1, .0001, 3600), amount = e.get("reciprocity_amount") / 100,
                 base = amount * (.12 * std::max(0., std::log2(std::max(1., seconds))) +
                                  .05 * std::max(0., std::log2(.001 / std::max(seconds, .0001))));
    const V shared = p.mono ? V(base) : V(1.12, 1, 1.28) * base;
    const double share = e.get("reciprocity_data") / 100;
    const auto &nodes = p.reciprocity;
    if (!(share > 0) || !(amount > 0) || nodes.empty())
        return {shared, 1};
    const auto loss = [](const std::array<double, 5> &n) { return V(n[1], n[2], n[3]); };
    V measured = loss(nodes[0]);
    double contrast = nodes[0][4];
    if (!(seconds <= nodes[0][0] && nodes[0][1] == 0 && nodes[0][2] == 0 && nodes[0][3] == 0)) {
        std::size_t upper = 1;
        while (upper + 1 < nodes.size() && !(seconds < nodes[upper][0]))
            ++upper;
        const auto &a = nodes[upper - 1], &b = nodes[upper];
        const double t = std::log(seconds / a[0]) / std::log(b[0] / a[0]);
        measured = max(loss(a) + (loss(b) - loss(a)) * t, 0);
        contrast = a[4] + (b[4] - a[4]) * t;
    }
    return {shared + (measured * amount - shared) * share, 1 + (contrast - 1) * amount * share};
}
// 沖洗溫度的三層損失（級）與斜率倍率；與 PhotoFilmTemperature.swift 同步，沒有資料的片種不變。
struct Heat {
    V loss = V(0), gain = V(1);
};
inline Heat heat(const Effects &e, const Profile &p) {
    const auto &nodes = p.temperature;
    if (nodes.empty())
        return {};
    const double celsius = e.get("developer_temperature", 20, 10, 40);
    const std::size_t upper = celsius < nodes[1][0] ? 1 : 2;
    const auto &a = nodes[upper - 1], &b = nodes[upper];
    const double t = (celsius - a[0]) / (b[0] - a[0]);
    const auto part = [&](std::size_t k) {
        const V from(a[k], a[k + 1], a[k + 2]), to(b[k], b[k + 1], b[k + 2]);
        return from + (to - from) * t;
    };
    return {part(1), part(4)};
}
// 色彩修訂：在原本與修訂後的掃描彩度、三層曝光與印相反差之間內插，0 時完全不變；與 PhotoFilmColorRevision.swift 同步。
inline double color_revision(const Effects &e, const Profile &p) { return p.revision ? std::min(1., e.get("color_revision") / 100) : 0; }
inline double scan_shoulder(const Effects &e, const Profile &p) {
    return revised(e) && e.text("scanner_profile", "off") != "off" ? p.scan_shoulder : 0;
}
inline double scan_chroma(const Effects &e, const Profile &p) {
    const double mix = color_revision(e, p);
    const double chroma = mix > 0 ? p.chroma + (p.revision->first - p.chroma) * mix : p.chroma;
    const auto *tone = revised_tone(e, p);
    return tone ? chroma * tone->chroma : chroma;
}
inline V layer_ev(const Effects &e, const Profile &p) {
    const double mix = color_revision(e, p);
    const V ev = mix > 0 ? p.ev + (p.revision->second - p.ev) * mix : p.ev;
    const auto *tone = revised_tone(e, p);
    if (tone && tone->ev) return ev * tone->cast + (*tone->ev - p.ev * tone->cast);
    return tone ? ev * tone->cast : ev;
}
// 拍攝光線與底片設定不符時，三層曝光的變化（級）；與 PhotoFilmTakingLight.swift 同步。
inline V taking_light(const Effects &e, const Profile &p) {
    const double x = p.taking_light ? e.get("taking_light", 0, -100, 100) / 100 : 0;
    if (x == 0) return V(0);
    const auto &[cool, warm] = *p.taking_light;
    return ((warm - cool) * x + (warm + cool) * (x * x)) * .5;
}
// 各層曝光要扣除的級數：長時間曝光、沖洗溫度與拍攝光線；gain 為各層曲線的增益。
inline V layer_loss(const Effects &e, const Profile &p, const V &gain) {
    const Reciprocity r = reciprocity(e, p);
    const V light = taking_light(e, p) * gain;
    if (p.temperature.empty())
        return r.offset() - light;
    const Heat h = heat(e, p);
    return (r.loss + h.loss) * r.contrast * h.gain - light;
}
// 拍攝時多曝或少曝的級數，沖印時補回中灰；只適用於負片。與 PhotoFilmShootingExposure.swift 同步。
inline double shooting_exposure(const Effects &e, const Profile &p) {
    return p.push.empty() || p.reversal ? 0 : e.get("shooting_exposure", 0, -2, 4);
}
// 感光層校正同時由藝術曲線內插到原廠曲線；0 或沒有原廠資料時與校正前完全相同。
inline FilmCurve developed_curve(const Effects &e, const Profile &p) {
    const double amount = std::min(1., e.get("layer_calibration") / 100);
    FilmCurve result{p.curve, p.gain, p.shift};
    const double stops = p.push.empty() ? 0 : e.get("push_processing", 0, -1, 3);
    const double exposure = shooting_exposure(e, p);
    const bool calibrating = amount > 0 && p.measured[3] > 0;
    if (!calibrating && stops == 0 && exposure == 0)
        return result;
    if (calibrating) {
        for (std::size_t k = 0; k < 4; ++k)
            result.curve[k] += (p.measured[k] - p.curve[k]) * amount;
        if (p.reversal)
            result.gain = p.gain + (V(1) - p.gain) * amount;
        else
            result.subtraction = amount;
    }
    if (stops != 0) {
        const Curve normal{0, 0, 1, 1};
        const std::array<Curve, 5> nodes{p.push[0], normal, p.push[1], p.push[2], p.push[3]};
        const double position = stops + 1;
        const std::size_t index = std::min<std::size_t>(3, std::size_t(position));
        Curve change;
        for (std::size_t k = 0; k < 4; ++k)
            change[k] = nodes[index][k] + (nodes[index + 1][k] - nodes[index][k]) * (position - double(index));
        const double span = result.curve[1] - result.curve[0];
        result.normal_slope = middle_slope(result.curve);
        result.curve[0] += change[0];
        result.curve[1] += change[1];
        result.curve[2] *= change[2];
        result.curve[3] *= change[3] * (result.curve[1] - result.curve[0]) / span;
    }
    if (exposure != 0) {
        // 場景多曝的級數等於曲線往左移動同樣的級數；掃描器與相紙仍依正常曝光的斜率。
        if (!(result.normal_slope > 0)) result.normal_slope = middle_slope(result.curve);
        const double normal = density(0, result.curve), white_normal = density(std::log2(.9 / .18), result.curve);
        result.curve[0] -= exposure;
        result.curve[1] -= exposure;
        // 少曝時掃描器的黑點只跟上一部分，片基留下灰濁的暗部；比例的依據見 Swift。
        if (exposure < 0)
            result.subtraction *= 1 - .4 * (1 - std::exp2((density(0, result.curve) - normal) / result.normal_slope));
        // 底片飽和後只補中灰會讓白色發灰；白色變暗超過約 0.2 級的部分改為提亮整張。
        else {
            const double white = std::log2(.9 / .18);
            const double loss = std::max(0., (white_normal - normal) - (density(white, result.curve) - density(0, result.curve))) / result.normal_slope;
            result.print_lift = (loss - .2 * (1 - std::exp(-loss / .2))) * result.normal_slope;
        }
    }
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
inline FilmCurve film_curve(const Effects &e, const Profile &p) {
    FilmCurve result = developed_curve(e, p);
    result.gain = result.gain * reciprocity(e, p).contrast;
    if (!p.temperature.empty())
        result.gain = result.gain * heat(e, p).gain;
    if (const auto *tone = revised_tone(e, p); tone && tone->gain) // 保留長曝與溫度的倍率
        result.gain = result.gain * V(tone->gain->x / p.gain.x, tone->gain->y / p.gain.y, tone->gain->z / p.gain.z);
    return result;
}
// 多曝或少曝時顆粒相對於正常曝光的倍率：染料隨曝光遞減，銀粒隨密度的平方根增加。
inline double exposed_grain(const Effects &e, const Profile &p) {
    const double stops = shooting_exposure(e, p);
    if (stops == 0) return 1;
    if (p.mono && !p.chromogenic) {
        const Curve curve = developed_curve(e, p).curve;
        return std::sqrt(std::max(.02, density(0, curve)) / std::max(.02, density(-stops, curve)));
    }
    return std::clamp(.75 - .1 * stops, .45, 1.) / .75;
}
// 三層的特性曲線；layer 為分層響應的強度。與 PhotoFilmMaterialProcessor.layerCurves 同步。
inline std::array<Curve, 3> layer_curves(const FilmCurve &film, const Profile &p, double signature, double layer, bool revised) {
    constexpr std::array<double, 3> toe{-.20, .04, .24}, shoulder{-.25, .08, .32}, bend{-.07, .025, .09};
    std::array<Curve, 3> result;
    for (std::size_t c = 0; c < 3; ++c) {
        const Curve &base = p.layer_curves.empty() ? film.curve : p.layer_curves[c];
        // 負片三層同方向移動時會被中灰的錨點抵消；修訂後再加上斜率的差異，亮部與暗部才會往不同顏色偏。
        const double slope = revised && !p.reversal ? (double(c) - 1) * .8 * layer * layer : 0;
        result[c] = {base[0] + toe[c] * signature * layer, base[1] + (shoulder[c] * signature * layer + slope),
                     base[2] * (1 + bend[c] * signature * layer), base[3]};
    }
    return result;
}
// 原廠相紙的設定；沒有使用時 active 為 false，彩色材料才有感光層與染料。
struct PrintPaper {
    bool active = false;
    const PrintMaterial *material = nullptr;
    std::string id;
    const std::array<V, 13> &sensitivity(const Profile &p) const { return material ? material->sensitivity : p.print_sensitivity; }
    const std::array<V, 13> &dyes(const Profile &p) const { return material ? material->dyes : p.print_dyes; }
};
inline PrintPaper print_paper(const Effects &e, const Profile &p, const Database &db) {
    const std::string id = e.text("paper_profile", "reference");
    if (prints_transparency(e, p) && e.text("scanner_profile", "off") == "off")
        return {true, &db.print_materials.at(id), id};
    if (p.reversal || e.text("scanner_profile", "off") != "off" || !is_measured_paper(id))
        return {};
    // 黑白片的專業沖印使用黑白相紙，只有曲線不同；C-41 黑白片印在彩色相紙上。
    return {true, p.mono && !p.chromogenic && id == "professional" ? nullptr : &db.print_materials.at(id), id};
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
                                     const std::string &print_illuminant, const PrintPaper &printing, double silver = 0) {
    // silver 為修訂後額外的銀：底片變濃，放大時補回曝光，中灰不變。
    const auto exposed = [&](const V &reference, double middle) { return silver == 0 ? reference : reference * std::pow(10., -silver * middle); };
    FilmDensities result{p.calibrations.at(illuminant), p.middle, p.reference};
    result.print_gamma = std::max(1e-4, result.scan.slope) * std::log2(10.);
    const auto &print_sensitivity = printing.sensitivity(p);
    if (printing.material && p.reversal) {
        // 幻燈片的中灰透光 18%；感光層與各波段的染料比例總和都是 1。
        result.reference = exposed(V(.18), -std::log10(.18));
        return result;
    }
    if (printing.material) {
        const auto found = p.material_references.find(printing.id);
        if (found != p.material_references.end()) {
            result.reference = found->second;
        } else {
            result.reference = V();
            for (std::size_t k = 0; k < 13; ++k)
                result.reference += print_sensitivity[k] * std::pow(10., -(p.middle + p.base[k]));
        }
    }
    if (!(film.subtraction > 0) && (p.reversal || !(film.normal_slope > 0))) {
        result.reference = exposed(result.reference, p.middle);
        return result;
    }
    const auto &light = db.lights.at(illuminant);
    CalibrationData &cal = result.scan;
    const double middle = result.middle = density(0, film.curve) - film.print_lift;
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
    cal.slope = film.normal_slope > 0 ? film.normal_slope : middle_slope(film.curve);
    result.black = film.subtraction * std::pow(2., -middle / cal.slope);
    result.reference = V();
    for (std::size_t k = 0; k < 13; ++k)
        result.reference += print_sensitivity[k] * std::pow(10., -(middle + p.base[k]));
    result.reference = exposed(result.reference, middle);
    V base;
    const auto &print_light = db.lights.at(print_illuminant);
    for (std::size_t k = 0; k < 13; ++k)
        base += print_sensitivity[k] * (print_light[k] * std::pow(10., -p.base[k]));
    result.print_gamma = cal.slope * std::log2(10.);
    for (int c = 0; c < 3; ++c)
        result.print_black[c] = film.subtraction * std::min(.9, std::pow(base[c] / result.reference[c], -1 / result.print_gamma));
    return result;
}
// 相紙曲線：第一段沿用斜率、上限、偏移、銀密度；第二段為原廠相紙的另一種乳劑（斜率、偏移、比例）。
struct PaperCurve {
    Curve first;
    V tail{};
    // 電影拷貝片紅、藍感光層的曝光換算；scale 為 0 表示三層共用綠層的曲線，中灰不變。
    std::array<double, 4> layers{};
    double scale = 0;
    V exposure(V ev) const {
        if (scale > 0) {
            ev.x *= layers[0] + layers[1] * std::tanh(ev.x * scale);
            ev.z *= layers[2] + layers[3] * std::tanh(ev.z * scale);
        }
        return ev;
    }
};
inline PaperCurve paper_curve(const Effects &e, const Profile &p, const Database &db, const PrintPaper &printing, double print_gamma) {
    PaperCurve result;
    result.first = p.paper;
    Curve &paper = result.first;
    if (const double mix = color_revision(e, p); mix > 0 && p.paper_revision) {
        paper[0] += (p.paper_revision->first - paper[0]) * mix;
        paper[1] += (p.paper_revision->second - paper[1]) * mix;
    }
    if (const auto *tone = revised_tone(e, p)) {
        paper[0] = tone->slope;
        paper[1] = tone->maximum;
    }
    const double offset = e.get("paper_density_offset", 0, -1, 1);
    if (printing.active) {
        const auto &c = printing.material ? printing.material->curve : db.monochrome_paper;
        // 修訂後不再停在 4.5：電影拷貝片的黑早已看不出差別，正值因此另外加深暗部的斜率。
        const double maximum = std::clamp(c[0] + offset, 1., revised(e) ? c[0] + 1 : std::max(4.5, c[0])), target = -std::log10(.18) * c[0] / maximum;
        const auto value = [&](double ev) {
            return c[0] * (c[1] / (1 + std::exp(-c[2] * (ev - c[3]))) + (1 - c[1]) / (1 + std::exp(-c[4] * (ev - c[5]))));
        };
        double low = -20, high = 20;
        for (int i = 0; i < 64; ++i) {
            const double middle = (low + high) / 2;
            ((value(middle) < target) == (c[2] > 0) ? low : high) = middle;
        }
        const double shift = (low + high) / 2,
                     scale = p.reversal ? 1 / db.rendered_contrast : p.negative_gamma / (print_gamma * db.rendered_contrast),
                     ratio = revised(e) ? scale * (print_grade(e, p.mono) * (1 + .2 * std::max(0., offset))) : scale;
        paper = {c[2] * ratio, maximum, c[2] * (shift - c[3]), p.paper[3]};
        result.tail = V(c[4] * ratio, c[4] * (shift - c[5]), 1 - c[1]);
        if (printing.material && !p.mono && printing.material->layers[0] > 0) {
            result.layers = printing.material->layers;
            result.scale = scale;
        }
        return result;
    }
    if (e.text("scanner_profile", "off") == "off" && !p.reversal) {
        const std::string profile = e.text("paper_profile", "reference");
        if (profile == "glossy") {
            paper[0] = 1.12;
            paper[1] = 2.8;
        } else if (profile == "matte") {
            paper[0] = .88;
            paper[1] = 2.05;
        } else if (profile == "warmFiber") {
            paper[0] = .96;
            paper[1] = 2.3;
        } else if (profile != "reference" && profile != "ilfochrome")
            throw std::invalid_argument("未知紙材");
        paper[1] = std::clamp(paper[1] + offset, 1., 4.);
        // 印相反差等於相紙的號數：只改曲線斜率，中灰、紙白與紙黑不動。
        if (revised(e)) paper[0] *= print_grade(e, p.mono);
    }
    const double ratio = -std::log10(.18) / paper[1];
    paper[2] = std::log(ratio / (1 - ratio));
    return result;
}
} // namespace photocore::film_cpu
