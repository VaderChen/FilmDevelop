import Foundation
import simd

/// 預先曝光（flashing）：拍攝之前或之後，讓整張底片均勻多受一點弱光。
///
/// 兩次曝光直接相加，因此與底片過期共用同一段計算：暗部被抬高、趾部反差下降、暗部細節增加，亮部幾乎不變。
/// 電影業以百分比稱呼補光的強弱，但沒有統一的定義（Kodak 的攝影手冊、American Cinematographer 1973 年 3 月號），
/// 這裡改用明確的量：補光的曝光占中灰曝光的百分比。12.5 是低三級，25 是低兩級。
///
/// - 負片印製或掃描時整體調回中灰的亮度，但不扣除補光，亮部因此略暗；幻燈片與即影即有直接觀看，中灰會跟著變亮（isViewedDirectly）。
/// - 補光可用有色光，顏色主要留在暗部。色溫以 mired 計，±100 相當於 Kodak 85B 與 80A 濾鏡的 ±131 mired。
public enum PhotoFilmPreflash {
    /// 相對於 D65 附近的黑體，每 65.5 mired 一點，由藍到暖；亮度皆為 1。
    static let colors: [SIMD3<Double>] = [
        .init(0.6729, 0.997, 1.9933),
        .init(0.8071, 1.0096, 1.4732),
        .init(1, 1, 1),
        .init(1.234, 0.9663, 0.6443),
        .init(1.4927, 0.9145, 0.3953)
    ]
    static let luminance = SIMD3(0.2126729, 0.7151522, 0.0721750)

    static func color(_ value: Double) -> SIMD3<Double> {
        let x = min(4, max(0, value / 50 + 2)), i = min(3, Int(x)), t = x - Double(i)
        return SIMD3((0..<3).map { pow(colors[i][$0], 1 - t) * pow(colors[i + 1][$0], t) })
    }
    /// 補光的曝光，以線性光表示；未使用時為 nil。黑白底片不分顏色。
    static func light(_ effects: PhotoFilmEffects, monochrome: Bool) -> SIMD3<Double>? {
        let amount = min(100, max(0, effects.flashExposure ?? 0)) / 100
        return amount > 0 ? 0.18 * amount * (monochrome ? .one : color(effects.flashColor ?? 0)) : nil
    }
}
