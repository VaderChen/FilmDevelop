#pragma once
#include "digital_math.hpp"
#include "film_revision.hpp"
// 第二版的曝光、亮度、對比與 HDR（effects_revision 2）。
// 算法說明與參數推導見 PhotoTonalCurveProcessor.swift；digital.glsl 使用同一組參數。
namespace photocore::film_cpu {
struct TonalCurve {
    enum Mode { exposure = 0, tone = 1, range = 2 };
    int mode = tone;
    std::array<double, 8> p{};
    double detail = 1, epsilon = .01;
    bool restores_color = false;
    static constexpr double pivot = .482, width = .45;

    static std::optional<TonalCurve> exposures(double global, double highlights, double midtones, double shadows, bool display_referred, bool shoulder) {
        if (global == 0 && highlights == 0 && midtones == 0 && shadows == 0) return std::nullopt;
        auto soften = [](double value, double nominal, double limit, double pace) {
            return std::copysign(limit * (1 - std::exp(-std::min(std::abs(value), nominal) / pace)) / (1 - std::exp(-nominal / pace)), value);
        };
        const double high = highlights < midtones ? soften(highlights - midtones, 2, 1.8, 5) : soften(highlights - midtones, 5, 3.4, 4),
                     low = shadows > midtones ? soften(shadows - midtones, 5, 2.8, 3) : std::max(-5., shadows - midtones);
        TonalCurve c;
        c.mode = exposure;
        c.p = {low, -low / 3.5, high / 2.25, midtones + global, display_referred ? .6 * std::max(0., std::min(-high, -(midtones + high))) : 0, .6 * std::max(0., low), 1e6, 0};
        const double top = c.value(0);
        c.restores_color = high < 0 && !(shoulder && top > 1e-4);
        if (shoulder && top > 1e-4) {
            const double knee = std::min(-1.6, -.9 * top - .3);
            c.p[6] = knee;
            c.p[7] = -1 / knee - 1 / (top - knee);
        }
        return c;
    }
    static std::optional<TonalCurve> tones(double contrast, double brightness) {
        contrast = std::clamp(contrast, -1., 1.);
        brightness = std::clamp(brightness, -1., 1.);
        if (std::abs(contrast) <= .001 && std::abs(brightness) <= .001) return std::nullopt;
        const double k = std::abs(contrast) > .001 ? (contrast > 0 ? 6 : -4.6) * std::sqrt(std::abs(contrast)) : 0, half = std::abs(k) / 2;
        double scale = 1, end = 1;
        if (k != 0) {
            scale = std::cosh(half * (1 - pivot)) / std::sinh(half);
            const double slope = half * (std::cosh(half) / std::sinh(half) - std::tanh(half * (1 - pivot)));
            end = k > 0 ? slope : 1 / slope;
        }
        TonalCurve c;
        c.p = {.5 + .15 * brightness, k, scale, end};
        c.detail = 1 + .15 * std::max(contrast, 0.);
        return c;
    }
    static std::optional<TonalCurve> ranges(const Json &adjustment) {
        const ToneSettings settings(adjustment);
        const auto &q = settings.points;
        const double detail = (settings.detail - 1) / .1;
        if (settings.amount <= .0001 || (q == std::array<double, 5>{0, .25, .5, .75, 1} && detail <= 0)) return std::nullopt;
        TonalCurve c;
        c.mode = range;
        c.p = {q[0], q[1], q[2], q[3], q[4], settings.amount};
        c.detail = detail;
        c.epsilon = .6;
        c.restores_color = true;
        return c;
    }
    // 偏向最亮通道的平均；飽和色不會單一通道先溢出。
    static float signal(const Pixel &pixel) {
        const V c = max(straight(pixel), 0), q = c * c;
        const double energy = q.x + q.y + q.z;
        return float(std::log2(std::max(energy > 1e-12 ? dot(q, c) / energy : 0., 1e-6)));
    }
    double value(double l) const {
        if (mode == exposure) {
            auto softplus = [](double x) { return std::max(x, 0.) + .4 * std::log1p(std::exp(-std::abs(x) / .4)); };
            const double x = l + 2.4739311883324124, dark = softplus(x + 4.5) - softplus(x + 1), bright = softplus(x + .25) - softplus(x - 2);
            const double y = l + p[0] + p[1] * dark + p[2] * bright + p[3] + p[4] * smooth(1.75, 2.47, x) - p[5] * smooth(0, 3.5, -5 - x);
            const double over = y - p[6];
            return over > 0 ? p[6] + over / (1 + p[7] * over) : y;
        }
        double v = std::exp2(l / 2.2);
        v = v < 1 ? v / ((1 / p[0] - 2) * (1 - v) + 1) : 1 + (v - 1) * (1 - p[0]) / p[0];
        const double extra = std::max(v - 1, 0.) * p[3], inside = std::min(v, 1.), half = std::abs(p[1]) / 2;
        if (p[1] > 0) v = std::sinh(half * inside) * p[2] / std::cosh(half * (inside - pivot)) + extra;
        else if (p[1] < 0) v = std::atanh(inside * std::cosh(half * pivot) / (p[2] + inside * std::sinh(half * pivot))) / half + extra;
        return 2.2 * std::log2(std::max(v, 1e-6));
    }
    double range_value(double l) const {
        const double v = std::exp2(l / 1.6), d0 = p[1] - p[0], d1 = p[2] - p[1], d2 = p[3] - p[2], d3 = p[4] - p[3];
        const double m1 = tone_slope(d0, d1), m2 = tone_slope(d1, d2), m3 = tone_slope(d2, d3);
        double result = p[4] + v - 1;
        if (v <= .25) result = tone_segment(v * 4, p[0], p[1], d0, m1).x;
        else if (v <= .5) result = tone_segment(v * 4 - 1, p[1], p[2], m1, m2).x;
        else if (v <= .75) result = tone_segment(v * 4 - 2, p[2], p[3], m2, m3).x;
        else if (v <= 1) result = tone_segment(v * 4 - 3, p[3], p[4], m3, d3).x;
        return 1.6 * std::log2(std::max(result, 1e-6));
    }
    // l 為像素的對數亮度，base 為導向濾波後的基底。
    V apply(V color, double l, double base) const {
        const double change = target(l, base) - l, darker = change - (mode == exposure ? p[3] : 0);
        color = color * std::exp2(change);
        const double luminance = dot(color, exact_w);
        if (!restores_color || darker >= 0 || luminance <= 0) return color;
        const double room = luminance / std::max(luminance - std::min({color.x, color.y, color.z}), 1e-9);
        return V(luminance) + (color - V(luminance)) * std::max(1., std::min(std::exp2(darker / -6), room));
    }
    double target(double l, double base) const {
        const double d = l - base;
        if (mode == range) {
            // 比基底亮的像素不壓得比自己在曲線上的位置更低，白背景靠近深色物體時才不會出現灰暈。
            const double follow = range_value(base) - base, change = d > 0 ? std::max(follow, range_value(l) - l) : follow;
            const double moved = l + p[5] * (change + detail * d), v = std::exp2(l / 1.6), rise = std::exp2(moved / 1.6) - v, room = std::max(1 - v, 0.);
            return rise <= 0 ? moved : room > 1e-6 ? 1.6 * std::log2(v + room * (1 - std::exp(-rise / room))) : l;
        }
        if (std::abs(d) >= width) return value(l);
        const double side = d < 0 ? base - width : base + width;
        const TonePoint middle{value(base), detail}, outer{value(side), std::max((value(side + .015625) - value(side - .015625)) * 32, 0.)};
        return d < 0 ? detail_segment((d + width) / width, outer, middle, width) : detail_segment(d / width, middle, outer, width);
    }
    // 計算核心的參數：模式、八個係數、細節倍率與是否補回彩度。
    std::vector<float> parameters() const {
        std::vector<float> result{float(mode)};
        for (double v : p) result.push_back(float(v));
        result.push_back(float(detail));
        result.push_back(restores_color ? 1.f : 0.f);
        return result;
    }
};
// 第二版的彩度：保護膚色色相，接近色域邊界時漸緩。
inline V refined_color(V rgb, double vibrance, double saturation) {
    const auto lab = rgb_to_lab({rgb.x, rgb.y, rgb.z});
    const double fy = (lab[0] + 16) / 116, a = lab[1], b = lab[2], chroma = std::hypot(a, b);
    const double skin = vibrance > 0 ? smooth(.7880107536, .9781476007, (a * .6427876097 + b * .7660444431) / std::max(chroma, 1e-6)) * (1 - smooth(45, 75, chroma)) : 0;
    const double gain = std::max(0., 1 + saturation) * std::max(0., 1 + vibrance * (1 - smooth(0, 80, chroma)) * (1 - .65 * skin));
    if (gain <= 1) return lab_color_rgb(fy, a * gain, b * gain);
    if (dot(rgb, exact_w) <= 0) return rgb;
    const double lower = std::min({0., rgb.x, rgb.y, rgb.z}), upper = std::max({1., rgb.x, rgb.y, rgb.z}) + .035;
    auto fits = [&](double extra) {
        const V v = lab_color_rgb(fy, a * (1 + extra), b * (1 + extra));
        return std::min({v.x, v.y, v.z}) >= lower && std::max({v.x, v.y, v.z}) <= upper;
    };
    const double wanted = gain - 1;
    double room = 3 * wanted;
    if (!fits(room)) {
        double lo = 0, hi = room;
        for (int i = 0; i < 12; ++i) { const double mid = (lo + hi) * .5; if (fits(mid)) lo = mid; else hi = mid; }
        room = lo;
    }
    const double ratio = wanted / std::max(room, 1e-6), scale = 1 + wanted / std::pow(1 + ratio * ratio * ratio * ratio, .25);
    return lab_color_rgb(fy, a * scale, b * scale);
}
}
