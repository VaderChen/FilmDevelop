#pragma once
#include "film_internal.hpp"

#include <array>
#include <map>
#include <optional>
#include <string>

// 黑白相片的化學調色；模型、常數與來源見 PhotoPrintToner.swift，三個後端須同步。
namespace photocore::film_cpu {
struct Toner {
    std::array<float, 3> tint;                    // 各色版密度比例減 1
    float limit = 0, amount = 0, gain = 0, mix = 0; // 亮部優先的轉換上限、比例、最大密度增量、整體強度
};
// 風格強度的標準值 0.5 即完整套用，低於標準值才淡出。
inline std::optional<Toner> print_toner(const Effects &e, double strength) {
    const auto name = e.text("print_toner", "none");
    const double amount = e.get("toner_amount", 100) / 100;
    if (name == "none")
        return {};
    V k;
    if (name == "sepia") k = {.767, .903, 1.083};
    else if (name == "selenium") k = {.918, 1.027, 1.007};
    else if (name == "gold") k = {1.045, .995, .926};
    else if (name == "blue") k = {1.384, 1.049, .839};
    else throw std::invalid_argument("未知相片調色");
    if (!(amount > 0) || !(strength > 0))
        return {};
    const bool edge = (name == "sepia" || name == "blue") && amount < 1;
    return Toner{{float(k.x - 1), float(k.y - 1), float(k.z - 1)}, edge ? float(amount / std::max(1e-4, 1 - amount)) : 0.f,
                 float(amount), name == "selenium" ? float(.19 * amount) : 0.f, float(std::min(1., strength * 2))};
}
inline Pixel tone_print(Pixel p, const Toner &v) {
    const float y = p.a > 0 ? p.r / p.a : 0;
    const float d = std::clamp(-std::log2(std::max(y, .0001f)) * .30103f, 0.f, 4.f);
    const float converted = v.limit > 0 ? v.limit * (1 - std::exp(-d / v.limit)) : v.amount * d;
    const float t = std::clamp((d - 1.9f) / .22f, 0.f, 1.f), extra = v.gain * t * t * (3 - 2 * t);
    auto apply = [&](float value, float tint) { return value * (1 + (std::exp2(-3.321928f * (converted * tint + extra)) - 1) * v.mix); };
    return {apply(p.r, v.tint[0]), apply(p.g, v.tint[1]), apply(p.b, v.tint[2]), p.a};
}
// 預先染色的電影正片；顏色與來源見 PhotoBaseTint.swift。傳回各色版的透光率。
inline std::optional<V> base_tint(const Effects &e, double strength) {
    static const std::map<std::string, V> colors{
        {"roseDoree", {1, 0.386, 0.438}},
        {"peachblow", {1, 0.447, 0.473}},
        {"afterglow", {1, 0.494, 0.438}},
        {"firelight", {1, 0.524, 0.405}},
        {"candleflame", {1, 0.724, 0.468}},
        {"sunshine", {1, 0.871, 0.476}},
        {"verdante", {0.592, 1, 0.771}},
        {"aquagreen", {0.023, 1, 0.781}},
        {"turquoise", {0.021, 0.678, 1}},
        {"azure", {0.022, 0.412, 1}},
        {"nocturne", {0.161, 0.326, 1}},
        {"purplehaze", {0.512, 0.476, 1}},
        {"fleurDeLis", {0.396, 0.365, 1}},
        {"amaranth", {0.963, 0.345, 1}},
        {"caprice", {1, 0.512, 0.855}},
        {"inferno", {1, 0.17, 0.49}},
    };
    const auto name = e.text("base_tint", "none");
    if (name == "none")
        return {};
    const auto found = colors.find(name);
    if (found == colors.end())
        throw std::invalid_argument("未知正片染色");
    const double amount = std::clamp(e.get("base_tint_amount", 100) / 100, 0., 1.), mix = std::clamp(strength * 2, 0., 1.);
    if (!(amount > 0) || !(mix > 0))
        return {};
    auto channel = [&](double value) { return 1 + (std::pow(value, amount) - 1) * mix; };
    return V(channel(found->second.x), channel(found->second.y), channel(found->second.z));
}
inline Pixel tint_base(Pixel p, const V &v) { return {float(p.r * v.x), float(p.g * v.y), float(p.b * v.z), p.a}; }
} // namespace photocore::film_cpu
