#pragma once
#include "film_internal.hpp"

#include <array>
#include <optional>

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
} // namespace photocore::film_cpu
