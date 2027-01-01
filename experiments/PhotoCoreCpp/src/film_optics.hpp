#pragma once
#include "film_curve.hpp"
#include "film_halation.hpp"
#include "film_revision.hpp"

namespace photocore::film_cpu {
// 與 Swift PhotoEmulsionExposureProcessor 共用的物理座標及取樣規則。
inline double light_threshold(double value) {
    value = std::clamp(value, 0., 100.) / 100;
    return value <= .04045 ? value / 12.92 : std::pow((value + .055) / 1.055, 2.4);
}
struct EmulsionSettings {
    double size, clumping, chroma, spread, layering, pitch, scale, halo, threshold, base, sigma, ring, thickness;
    std::size_t width, height;
    V amounts;
    // 三個感色層的顆粒各自獨立的程度與各色對比；見 PhotoFilmGrain.swift。
    double separation = 0;
    V gains{1, 1, 1};
    double even = 0; // 返照的顆粒對比與影像相同的程度；見 PhotoFilmHalation.evenness
    bool single = false; // 只有一層乳劑，返照不分紅綠藍；見 PhotoFilmHalation.isSingleLayer
    bool active, reduces = false; // reduces：寬模糊先縮小再算，只用在修訂後的計算
    EmulsionSettings(std::size_t w, std::size_t h, const Effects &e, const Json &a,
                     double strength, bool mono, bool preview, bool live, const Profile *profile = nullptr) {
        size = e.get("grain_size", 1, .5, 4) * 36 / visible_width(e);
        clumping = film_cpu::grain_clumping(e);
        chroma = mono ? 0 : e.get("grain_chroma") / 100;
        spread = e.get("grain_distribution") / 100;
        layering = e.get("grain_layering") / 100;
        double grain = number(a, "grain", 0, 0, 100) / 100 * strength;
        if (profile) grain = std::min(1., grain * exposed_grain(e, *profile));
        // 黑白底片的顆粒隨銀密度增加，影調分配與染料相反；見 PhotoFilmGrain.swift。
        const double silver = mono && profile && profile->mono && !profile->reversal && !profile->chromogenic ? e.get("film_grain") / 100 : 0;
        const bool graded = graduated(e);
        amounts = V(zone_grain(number(a, "shadowGrain", 0, 0, 100) / 100 * strength, grain * (1 - .55 * silver), graded),
                    zone_grain(number(a, "midtoneGrain", 0, 0, 100) / 100 * strength, grain * .75, graded),
                    zone_grain(number(a, "highlightGrain", 0, 0, 100) / 100 * strength, grain * (.45 + .55 * silver), graded));
        if (!mono && profile && profile->layer_grain) separation = e.get("film_grain") / 100 * (revised(e) ? e.get("grain_chroma") / 100 : 1);
        if (separation > 0) gains = layer_gains(*profile->layer_grain);
        halo = strength * std::sqrt(e.get("halation_amount") / 100);
        active = e.text("grain_mode", "emulsion") == "emulsion" &&
                 (halo > 0 || amounts.x > 0 || amounts.y > 0 || amounts.z > 0);
        const double smallest = spread > .0001 ? std::exp(-spread) / std::sqrt(std::sinh(2 * spread) / (2 * spread)) : 1;
        const double floor = std::min(3000., std::ceil(2000 / (size * smallest / std::pow(3., layering / 2))));
        const double longEdge = double(std::max(w, h));
        const double previewField = std::min(3000., std::max(longEdge, floor));
        // 拖曳小圖的顆粒場以 1536 為上限，與 Swift Sampling.live 相同；放開後恢復完整取樣。
        const double field = !preview ? 3000 : live ? std::min(previewField, std::max(longEdge, 1536.)) : previewField;
        pitch = 3000 / field;
        scale = longEdge / field;
        width = std::size_t(std::ceil(w / scale));
        height = std::size_t(std::ceil(h / scale));
        threshold = light_threshold(e.get("halation_threshold", 75));
        base = e.get("halation_base", 50) / 100;
        sigma = field * e.get("halation_radius", .1, .01, .3) / 100 * 36 / relative_width(e, profile);
        ring = e.get("halation_ring") / 100;
        thickness = halation_base_mm * field / visible_width(e);
        // 修訂後「紅暈範圍」以預設 0.1 為準縮放光環，玻璃板採用玻璃的厚度；見 PhotoFilmHalation.thickness。
        reduces = revised(e);
        even = reduces ? 1 : ring;
        single = reduces && (mono || (profile && (profile->additive || profile->id == "filmCyanotype" || profile->id == "filmAlbumen" || profile->id == "filmPalladium")));
        if (reduces) {
            const bool glass = profile && (profile->id == "filmCollodion" || profile->id == "filmAlbumen" || profile->id == "filmAutochrome" || profile->id == "filmPaget");
            thickness *= (glass ? halation_glass_mm / halation_base_mm : 1) * e.get("halation_radius", .1, .01, .3) / .1;
        }
    }
    // 快、中、慢三層的粒徑倍率（面積比 3:1:1/3）及隨曝光改變的捕光倍率；與 Swift sublayer 相同。
    double diameter(std::size_t layer) const {
        return layering > 0 && layer != 1 ? std::pow(3., layer == 0 ? layering / 2 : -layering / 2) : 1;
    }
    double capture(std::size_t layer, V incident) const {
        if (!(layering > 0) || layer == 1) return 1;
        const double stops = std::log2(std::max(dot(incident, V(.2126, .7152, .0722)), 1e-6) / .18);
        const double t = std::clamp((stops + 4) / 8, 0., 1.);
        // 三層獨立時不再依曝光換層，粒徑差別留給感色層。
        return 1 + ((layer == 0 ? 1.8 - 1.6 * t : .2 + 1.6 * t) - 1) * layering * (1 - separation);
    }
    V depth(std::size_t layer) const { return depth(layer, separation); }
    V depth(std::size_t layer, double separated) const {
        const V tau = mix(V(.70), layer == 0 ? V(.25,.5,1.35) : layer == 1 ? V(.5,1.35,.25) : V(1.35,.25,.5), chroma);
        return separated > 0 ? mix(tau, layer == 0 ? V(0,0,2.1) : layer == 1 ? V(0,2.1,0) : V(2.1,0,0), separated) : tau;
    }
    // 各色顆粒的對比：由平坦場的 Poisson 共變異推得，亮度顆粒與中性時相同；與 Swift PhotoFilmGrain.gain 相同。
    V layer_gains(V ratio) const {
        const V weight(.2126, .7152, .0722);
        const double mu = 1.2 * 2.598076211 * (.25 * .25 + .25 * .35 + .35 * .35) / 3;
        auto luminance = [&](double separated, V gain) {
            const std::array<V, 3> depths{depth(0, separated), depth(1, separated), depth(2, separated)};
            // 只看 a，或同時穿過 a 與 b 兩色的透射期望值。
            auto transmitted = [&](int a, int b) {
                double product = 1;
                for (const V &layer : depths) {
                    const double exponent = mu * (std::exp(-layer[a] - (b < 0 ? 0 : layer[b])) - 1), delta = exponent * .25 * clumping;
                    product *= std::exp(exponent) * (1 + delta * delta / 6 + delta * delta * delta * delta / 120);
                }
                return product;
            };
            double variance = 0;
            for (int a = 0; a < 3; ++a) for (int b = 0; b < 3; ++b) {
                const double first = transmitted(a, -1), second = transmitted(b, -1);
                variance += weight[a] * weight[b] * gain[a] * gain[b] * (transmitted(a, b) - first * second) / ((1 - first) * (1 - second));
            }
            return variance;
        };
        const V shape = mix(V(1), ratio, separation);
        return shape * std::sqrt(luminance(0, V(1)) / luminance(separation, shape));
    }
    // 平坦場平均吸收率之比，讓分層不改變平均亮度。
    V gain(V incident) const {
        const double mu = 1.2 * 2.598076211 * (.25 * .25 + .25 * .35 + .35 * .35) / 3;
        V uniform(0), layered(0);
        for (std::size_t layer = 0; layer < 3; ++layer) {
            uniform += (exp(-depth(layer)) - 1) * mu;
            layered += (exp(-depth(layer) * capture(layer, incident)) - 1) * mu;
        }
        return (V(1) - exp(uniform)) / (V(1) - exp(layered));
    }
    double absorption() const {
        const double mu = 1.2 * 2.598076211 * (.25 * .25 + .25 * .35 + .35 * .35) / 3;
        V tau = mix(V(.70), V(.25, .5, 1.35), chroma);
        if (separation > 0) tau = mix(tau, V(0, 0, 2.1), separation);
        V exponent = (exp(-tau) - 1) * mu, delta = exponent * (.25 * clumping);
        V correction = V(1) + delta * delta / 6 + delta * delta * delta * delta / 120;
        return 1 - std::exp(exponent.x + exponent.y + exponent.z) * correction.x * correction.y * correction.z;
    }
};
} // namespace photocore::film_cpu
