#pragma once
#include <array>

// 片基全反射的紅暈分布：光線超過臨界角才會被片基背面完全反射，亮點周圍因此是間隙、光環與長尾。
// 四個高斯為該分布的擬合，標準差以片基厚度為單位，權重合計為 1。
// 推導依據、擬合誤差與常數須與 PhotoFilmHalation.swift 同步。
namespace photocore::film_cpu {
struct HalationComponent { double weight, sigma; };
inline constexpr double halation_base_mm = .13;
// 濕版、蛋白相紙的底版、Autochrome 與 Paget 是玻璃板。
inline constexpr double halation_glass_mm = 2;
inline constexpr std::array<HalationComponent, 4> halation_components{{{.764, .71}, {-2.105, .91}, {1.724, 1.27}, {.617, 3.47}}};
} // namespace photocore::film_cpu
