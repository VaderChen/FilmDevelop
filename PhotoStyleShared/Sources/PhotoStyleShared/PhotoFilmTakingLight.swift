import Foundation
import simd

/// 拍攝光線與底片的設定不符，又沒有加濾鏡：日光底片在鎢絲燈下偏橘，燈光底片在日光下偏藍。
///
/// 彩色底片的三個感色層依指定的光源（日光 5500 K 或鎢絲燈 3200 K）配成平衡，光源改變時，三層各自多曝或少曝。
/// 這和事後調整色溫不同：偏移發生在特性曲線之前，因此暗部與亮部偏得不一樣，曝光過多的色層也會先飽和。
///
/// 兩種光源相差 131 mired（Kodak 85B 與 80A 濾鏡的份量），即滑桿的 ±100。以 Wien 近似計算黑體的光譜變化時，結果只與
/// mired 差有關，不必知道原本的色溫；測光表以亮度為準，因此整體曝光除以亮度的變化。
/// 以 13 款原廠感光光譜和 24 色卡的反射率計算，同一層在各色塊的偏移只相差 0.03～0.07 級，用一個數值代表就足夠。
/// 各款不同：Portra 160 的藍感層為 1.26 級，Ektachrome 64T 為 1.52 級。
enum PhotoFilmTakingLight {
    /// 滑桿每 1 單位的 mired 差，乘上第二輻射常數（nm）。
    private static let exponent = 1.31e-6 * 1.4387769e7
    /// 測光所見的亮度，依 13 波段：日光（D55）與鎢絲燈（3200 K）。
    private static let daylight = [0.0009, 0.0062, 0.0350, 0.1200, 0.3478, 0.7926, 1.0000, 0.8803, 0.5933, 0.3014, 0.1063, 0.0273, 0.0042]
    private static let tungsten = [0.0004, 0.0029, 0.0161, 0.0679, 0.2446, 0.6490, 0.9525, 1.0000, 0.7816, 0.4384, 0.1719, 0.0467, 0.0086]

    /// 依 3200 K 配成平衡的底片。
    static func isTungsten(_ stock: PhotoFilmStock) -> Bool {
        switch stock {
        case .filmVision200T, .filmVision500T, .filmCineStill800T, .filmEternaVivid160, .filmEktachrome64T,
             .filmEastman5247, .filmEastman5248: return true
        default: return false
        }
    }

    /// 黑白底片不分顏色；另外幾款把感色層重新對應到染料，沒有可靠的偏移量。
    static func applies(to stock: PhotoFilmStock) -> Bool {
        !stock.isMonochrome && !stock.isContactPrint && PhotoFilmLayerMapping(stock) == .none
    }

    /// 三層曝光在滑桿 value（−100～100）時的變化，單位為級。
    static func spectralShift(_ stock: PhotoFilmStock, value: Double) -> SIMD3<Double> {
        let data = PhotoFilmSensitivityData.refined(stock) ?? PhotoFilmSensitivityData.measured(stock)
        let layers = data.map { d in d.red.indices.map { SIMD3(d.red[$0], d.green[$0], d.blue[$0]) } } ?? PhotoFilmSpectralProfile(stock: stock).sensitivity
        let luminance = isTungsten(stock) ? tungsten : daylight
        var exposed = SIMD3<Double>.zero, total = SIMD3<Double>.zero, metered = 0.0, reference = 0.0
        for (i, wavelength) in PhotoFilmSpectralProfile.wavelengths.enumerated() {
            let light = exp(-exponent * value / wavelength)
            exposed += layers[i] * light; total += layers[i]
            metered += luminance[i] * light; reference += luminance[i]
        }
        return SIMD3((0..<3).map { log2(exposed[$0] / total[$0]) - log2(metered / reference) })
    }

    /// 滑桿在 −100 與 +100 時的偏移；中間以二次式計算，誤差不到 0.02 級。
    static let extremes: [PhotoFilmStock: (cool: SIMD3<Double>, warm: SIMD3<Double>)] = Dictionary(uniqueKeysWithValues:
        PhotoFilmStock.allCases.filter(applies).map { ($0, (spectralShift($0, value: -100), spectralShift($0, value: 100))) })

    static func shift(_ stock: PhotoFilmStock, effects: PhotoFilmEffects) -> SIMD3<Double> {
        let x = min(1, max(-1, (effects.takingLight ?? 0) / 100))
        guard x != 0, let (cool, warm) = extremes[stock] else { return .zero }
        return ((warm - cool) * x + (warm + cool) * (x * x)) / 2
    }
}
