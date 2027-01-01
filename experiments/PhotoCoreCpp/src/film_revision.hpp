#pragma once
#include "film_internal.hpp"
// 效果計算的修訂（effects_revision）；與 PhotoFilmEffectsRevision.swift、PhotoWhiteBalance.swift 同步。
// 沒有這個欄位或為 0 時，全部沿用修訂前的計算。
namespace photocore::film_cpu {
inline bool revised(const Effects &e) { return e.get("effects_revision", 0, 0, 1) >= 1; }
inline bool revised(const Json &adjustment) { return revised(Effects{adjustment.value("filmEffects", Json::object())}); }
// 第二版更換數位修圖的算法（tonal_curve.hpp、skin_soften），並依實測光譜校正底片的膚色（film_sensitivity.hpp 的 skin_lift）。
inline bool refined(const Effects &e) { return e.get("effects_revision", 0, 0, 2) >= 2; }
inline bool refined(const Json &adjustment) { return refined(Effects{adjustment.value("filmEffects", Json::object())}); }
// 第三版讓分區顆粒與高光補償的滑桿從頭到尾都有作用；片種預設值的成品不變。
inline bool graduated(const Effects &e) { return e.get("effects_revision", 0, 0, 3) >= 3; }
// 「效果計算」各版使用的影調；與 PhotoFilmColorRevision.tone(_:_:) 同步。
inline const Profile::Tone *revised_tone(const Effects &e, const Profile &p) {
    if (p.graduated_tone && graduated(e)) return &*p.graduated_tone;
    return p.tone && revised(e) ? &*p.tone : nullptr;
}
// 分區顆粒：原本取較大者，第三版在整體之上補足剩餘的份量。
inline double zone_grain(double zone, double share, bool graduated) { return graduated ? share + (1 - share) * zone : std::max(share, zone); }
// 濾鏡裝在鏡頭前，修訂後不隨風格強度變淡。
inline double filter_strength(const Effects &e, double strength) { return revised(e) ? (strength > 0 ? 1. : 0.) : strength; }
// 裁切後的長邊占原圖的比例，由共用管線在算圖時填入。
inline double visible_frame(const Effects &e) { return revised(e) ? e.get("frame_fraction", 1, .01, 1) : 1; }
inline double visible_width(const Effects &e) { return e.get("film_width_mm", 36, 8, 120) * visible_frame(e); }
// 「乳劑解析力衰減」與「紅暈範圍」換算用的底片長度：大片幅片種以自己原本的片幅為準；光環維持實際距離。
inline double relative_width(const Effects &e, const Profile *profile) {
    const double native = revised(e) && profile ? profile->defaults.value("film_width_mm", 36.) : 36;
    return native > 36 ? visible_width(e) * 36 / native : visible_width(e);
}
inline double frame_scale(const Effects &e) { return 1 / visible_frame(e); }
inline double grain_clumping(const Effects &e) {
    const double v = e.get("grain_clumping") / 100;
    return revised(e) ? v * (1 + 2.2 * v) : v;
}
// 濾色片的濃度等於厚度：穿透率為 T 的次方。
inline double filter_transmission(double transmission, double amount, bool revised) {
    return revised ? std::pow(transmission, amount) : 1 + (transmission - 1) * amount;
}
inline double extra_silver(const Effects &e) {
    const double v = e.get("silver_retention", 0, -100, 100) / 100;
    return revised(e) && v < 0 ? v / 2 : v;
}
// 印相反差的倍率；黑白片再加上光源對多重反差相紙的影響。
inline double print_grade(const Effects &e, bool monochrome) {
    const double grade = std::pow(2, (e.get("print_contrast", 50) - 50) / 50);
    const std::string light = e.text("print_illuminant", "reference");
    const auto digits = light.find_first_of("0123456789");
    if (!revised(e) || !monochrome || digits == std::string::npos) return grade;
    return grade * std::pow(2, (1e6 / 5500 - 1e6 / std::stod(light.substr(digits))) / 400);
}
inline std::string print_light(const Effects &e, bool monochrome) {
    return revised(e) && monochrome ? "reference" : e.text("print_illuminant", "reference");
}
inline double scan_flare(const Effects &e) { return std::pow(e.get("scan_flare") / 100, 2) * (revised(e) ? .02 : .005); }
// 中灰以上改用平滑的肩部收回白點；value 為套用次方後的數值。
inline V contrast_shoulder(V value, double power) {
    const double white = .18 * std::pow(1 / .18, power), rise = 1 / .82 - 1 / (white - .18), top = .82 / (white - .18);
    for (int c = 0; c < 3; ++c)
        if (const double x = value[c]; x >= .18) {
            const double above = std::min(x, white) - .18;
            value[c] = .18 + above / (1 + rise * above) + std::max(x - white, 0.) * std::min(1., top * top);
        }
    return value;
}
inline double development_strength(const Effects &e) {
    const double v = e.get("development_amount") / 100;
    return revised(e) ? std::sqrt(v) * (1 + 2.5 * v) : std::sqrt(v);
}
// 第四版的三層顯影差異只作用在底片；之前連同混合用的原片一起染色，強度低於 100 的白色因此偏色（Gold 200 偏藍）。
inline bool develops_layers(const Effects &e) { return e.get("effects_revision", 0, 0, 4) >= 4; }
// 三層的反差差異：以中灰為準，越亮或越暗偏移越多，亮度不變。見 PhotoDeveloperChemistryProcessor.applyLayers。
struct LayerDevelopment {
    V layers;
    LayerDevelopment(const Effects &e, const Profile &p) {
        if (p.mono || !develops_layers(e)) return;
        const Json s = e.json.value("developer_chemistry", Json::object());
        if (s.is_object()) layers = V(number(s, "red", 0, -20, 20), number(s, "green", 0, -20, 20), number(s, "blue", 0, -20, 20)) / 100;
    }
    bool active() const { return layers.x != 0 || layers.y != 0 || layers.z != 0; }
    Pixel operator()(Pixel p) const {
        if (p.a <= 0) return p;
        const V color = straight(p);
        const double y = dot(color, exact_w);
        if (y <= 1e-10) return p;
        V result = color * exp(std::clamp(std::log10(y / .18), -3., 2.) * layers * std::log(10.));
        double total = dot(result, exact_w);
        if (total <= y * .0001) { result += y - total; total = y; }
        result *= y / total;
        const double lower = std::min({0., color.x, color.y, color.z}), minimum = std::min({result.x, result.y, result.z});
        if (minimum < lower) result = V(y) + (result - y) * std::clamp((y - lower) / (y - minimum), 0., 1.);
        return pixel(result * p.a, p.a);
    }
};
// 顯影劑特性換成核心的參數；CPU 與 Vulkan 共用。
struct DeveloperResponse {
    V curve, layers;
    double grain = 0, acutance = 0, coordinate_scale = 1, radius = 1; // coordinate_scale 為負值代表修訂後的顆粒
    double start_x = 0, start_y = 0; // 這張照片從顆粒格點的哪裡開始（像素）
    bool neutral = true;
    DeveloperResponse(const Effects &e, bool monochrome, const Profile *profile, double longEdge) {
        const Json s = e.json.value("developer_chemistry", Json::object());
        const bool current = revised(e);
        double contrast = number(s, "contrast", 1, .6, 1.5);
        const double amount = e.get("development_amount") / 100;
        if (current && amount > 0) {
            // 顯影越久、越熱、藥水越強或攪拌越勤，反差越高並逐漸趨近上限；有原廠溫度資料的片種，溫度已在底片曲線計算。
            const double celsius = profile && !profile->temperature.empty() ? 20 : e.get("developer_temperature", 20, 10, 40);
            const double stir = (e.get("development_agitation", 50) - 50) / 50;
            const double extent = std::min(6., (.4 + 2.6 * e.get("development_time", 50) / 100) * (e.get("developer_activity", 100, 20, 200) / 100) *
                                                   std::pow(2, (celsius - 20) / 10 + .4857 * stir - .2512 * stir * stir));
            if (extent != 1.7)
                contrast = std::clamp(contrast * std::pow((1 - std::exp(-extent / 1.7)) / (1 - std::exp(-1.)), .8 * std::sqrt(amount)), .6, 1.5);
        }
        const double g = number(s, "grain", 0, 0, 100) / 100, a = number(s, "acutance", 0, 0, 100) / 100, frame = visible_frame(e);
        double k = number(s, "compensation", 0, 0, 100) / 100;
        // 強度 2k + 3k³ 集中在最後一段；第三版由片種預設值到 100 平均增加，預設值以下不變。
        if (graduated(e)) {
            const double start = profile ? number(profile->defaults.value("developer_chemistry", Json::object()), "compensation", 0, 0, 100) / 100 : 0;
            if (k > start && start < 1) {
                const double base = 2 * start + 3 * start * start * start, target = base + (5 - base) * (k - start) / (1 - start);
                k = 2 * std::sqrt(2. / 9) * std::sinh(std::asinh(.75 * target * std::sqrt(4.5)) / 3);
            }
        }
        layers = monochrome || (profile && develops_layers(e)) ? V(0) : V(number(s, "red", 0, -20, 20), number(s, "green", 0, -20, 20), number(s, "blue", 0, -20, 20)) / 100;
        coordinate_scale = 3000. / longEdge * frame;
        radius = std::max(.5, 2 * longEdge / 3000 / frame);
        curve = V(contrast, number(s, "speedEV", 0, -1, 1), number(s, "compensation", 0, 0, 100) / 50);
        grain = g * .018;
        acutance = a * .24;
        neutral = curve.x == 1 && curve.y == 0 && k == 0 && g == 0 && a == 0 && layers.x == 0 && layers.y == 0 && layers.z == 0;
        if (!current) return;
        curve.z = -2 * k * (1 + 1.5 * k * k);
        grain = .009 * g * (1 + 11 * g) / std::max(1., coordinate_scale);
        acutance = .24 * a * (1 + 8 * a);
        start_x = (e.frame() & 1023U) / coordinate_scale, start_y = (e.frame() >> 10 & 1023U) / coordinate_scale;
        coordinate_scale = -coordinate_scale;
    }
};
// 白平衡：色溫以 mired 為刻度沿黑體軌跡移動，Bradford 轉換，依中灰的亮度正規化。
struct WhiteBalance {
    static double shift(double warmth) {
        const double x = std::min(1., std::abs(warmth) / 100), value = 22.5 * x + 175 * x * x;
        return warmth < 0 ? -value : value;
    }
    static double tint(double value) {
        const double x = std::min(100., std::abs(value));
        return std::copysign(x / 2 * (1 + x / 100), value);
    }
    static V white(double mired) {
        const double u = mired / 1000,
                     x = u > .25 ? ((-.2661239 * u - .2343589) * u + .8776956) * u + .179910
                                 : ((-3.0258469 * u + 2.1070379) * u + .2226347) * u + .240390,
                     y = u > 1 / 2.222 ? ((-1.1063814 * x - 1.34811020) * x + 2.18555832) * x - .20219683
                         : u > .25     ? ((-.9549476 * x - 1.37418593) * x + 2.09137015) * x - .16748867
                                       : ((3.0817580 * x - 5.87338670) * x + 3.75112997) * x - .37001483;
        return {x / y, 1, (1 - x - y) / y};
    }
    static Matrix inverse(const Matrix &m) {
        const double determinant = dot(m[0], cross(m[1], m[2]));
        const V a = cross(m[1], m[2]) / determinant, b = cross(m[2], m[0]) / determinant, c = cross(m[0], m[1]) / determinant;
        return {V(a.x, b.x, c.x), V(a.y, b.y, c.y), V(a.z, b.z, c.z)};
    }
    static Matrix product(const Matrix &a, const Matrix &b) {
        Matrix result;
        for (std::size_t r = 0; r < 3; ++r) result[r] = b[0] * a[r].x + b[1] * a[r].y + b[2] * a[r].z;
        return result;
    }
    static Matrix temperature(double warmth) {
        static const Matrix bradford{V(.8951, .2664, -.1614), V(-.7502, 1.7135, .0367), V(.0389, -.0685, 1.0296)},
            toCone = product(bradford, {V(.4123907992659595, .357584339383878, .1804807884018343),
                                        V(.2126390058715104, .7151686787677559, .0721923153607337),
                                        V(.0193308187155918, .1191947797946259, .9505321522496608)}),
            fromCone = inverse(toCone);
        const double mired = shift(warmth), reference = 1e6 / 6500;
        const V moved = multiply(bradford, white(reference + std::abs(mired))), neutral = multiply(bradford, white(reference)),
                gain = mired < 0 ? neutral / moved : moved / neutral;
        Matrix rows = product(fromCone, {toCone[0] * gain.x, toCone[1] * gain.y, toCone[2] * gain.z});
        const double luminance = dot(V(.2126390059, .7151686788, .0721923154), multiply(rows, V(1)));
        for (auto &row : rows) row = row / std::max(luminance, 1e-6);
        return rows;
    }
    static Matrix matrix(const Database &data, double warmth, double value) {
        Matrix rows = data.white_balance_matrix(0, tint(value));
        return std::abs(warmth) > .001 ? product(temperature(warmth), rows) : rows;
    }
};
// 修訂後的數位風格另有色彩表；沒有的風格與修訂前相同。
inline const DigitalLook &digital_style(const Database &data, const Effects &e, const std::string &style) {
    if (refined(e))
        if (const auto found = data.digital.find(style + ".refined"); found != data.digital.end()) return found->second;
    if (revised(e))
        if (const auto found = data.digital.find(style + ".revised"); found != data.digital.end()) return found->second;
    return data.digital.at(style);
}
// 降噪的視窗與門檻依照片尺寸換算（長邊 4000 為準），縮小預覽與全尺寸匯出的效果相同。
struct DenoiseSettings {
    // 色度縮小的倍率；濾波的門檻相對變大，彩色雜點去得比亮度重。
    static constexpr double chroma = .35;
    double radius, epsilon;
    DenoiseSettings(double amount, double longEdge) {
        const double scale = longEdge / 4000, noise = .055 * std::pow(amount, .85) * std::min(1., std::sqrt(scale));
        radius = std::clamp(std::round(2 * scale), 1., 8.);
        epsilon = noise * noise;
    }
};
} // namespace photocore::film_cpu
