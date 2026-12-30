import Foundation
import simd

/// 層間效應：顯影時各感色層依已形成的密度釋放抑制劑，擴散後壓低相鄰色層與同層的顯影。
///
/// 每層收到的抑制量，減去「同曝光的灰階會收到的量」，換算成對數曝光偏移。因此任何均勻灰階
/// 的結果與關閉時完全相同；純色的斜率變陡而更飽和，灰階邊緣則因擴散而有輕微的鄰接反差。
///
/// 強度採層間效應的一般定義校準：單色分離曝光的斜率相對於白光曝光增加的百分比，取片基灰霧
/// 以上密度 1.0。100 對應 US5273870 實施例 1a（紅 42%、綠 45%、藍 25%），約 35 相當於同
/// 專利的對照片。層間分配、同層比例與擴散範圍是設計值，不是特定底片的量測。
///
/// 反轉片的層間效應來自首次顯影釋放的碘離子，量測方式也不同：受抑制層均勻曝光到密度 1.0，
/// 看釋放層由全曝光降到未曝光時密度變化多少。50 對應 EP0898200 各對照片的平均（紅對綠 0.38、
/// 紅對藍 0.28、綠對藍 0.33、綠對紅 0.25；沿用下方的層間分配，Provia 實算為 0.31、0.19、0.36、0.22），
/// 100 約為同專利加入釋放層後的高彩度底片。
enum PhotoFilmInterimage {
    static let steepening = SIMD3<Double>(0.42, 0.45, 0.25)
    /// 反轉片強度 100 時，每單位層間比例造成的密度變化占最大密度 3.6 的比例。
    static let reversalSteepening = SIMD3<Double>(0.21, 0.42, 0.36)
    /// 列為受抑制的紅、綠、藍感色層，欄為釋放層；綠層位於中間，與兩側相鄰。
    static let sameLayer = 0.25
    static let matrix: [SIMD3<Double>] = [.init(sameLayer, 0.65, 0.35), .init(0.5, sameLayer, 0.5), .init(0.35, 0.65, sameLayer)]

    /// 每層在釋放層全密度時的曝光偏移（EV）。
    static func strength(_ profile: PhotoFilmSpectralProfile, effects: PhotoFilmEffects) -> SIMD3<Double> {
        let amount = min(1, max(0, (effects.interimageAmount ?? 0) / 100))
        guard amount > 0, !profile.monochrome else { return .zero }
        let toe = profile.toe, shoulder = profile.shoulder, bend = profile.bend
        // 反轉片的影像密度是最大密度減去首次顯影的密度。
        let target = profile.reversal ? max(profile.maxDensity / 2, profile.maxDensity - 1) : min(1, profile.maxDensity / 2)
        var low = toe - 40, high = shoulder + 40
        for _ in 0..<60 {
            let middle = (low + high) / 2
            if profile.density(middle) < target { low = middle } else { high = middle }
        }
        func sigmoid(_ x: Double) -> Double { 1 / (1 + exp(-x)) }
        // 密度比例（0–1）對 EV 的斜率。
        let slope = (sigmoid(bend * (low - toe)) - sigmoid(bend * (low - shoulder))) / (shoulder - toe)
        return (profile.reversal ? reversalSteepening : steepening) * amount / slope
    }

    /// neutral[c] 為「各層同曝光時」三層的密度比例，以第 c 層的曝光推得；arrived 為擴散後的釋放量。
    static func shift(neutral: [SIMD3<Double>], arrived: SIMD3<Double>, strength: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3((0..<3).map { strength[$0] * simd_dot(matrix[$0], neutral[$0] - arrived) })
    }

    static let metal: String = {
        let rows = matrix.map { "float3(\($0.x)f,\($0.y)f,\($0.z)f)" }
        return "constant float3 spInterimage[3] = {\(rows.joined(separator: ","))};\n"
    }()
}
