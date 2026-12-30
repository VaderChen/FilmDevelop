import Foundation
import simd

/// 已發行底片的彩度、灰階偏色與印相反差修訂。
///
/// 早期的掃描彩度與三層曝光偏移是憑感覺調的設計值，後來以量測過的印相路徑回頭比對，發現三個問題：
/// 1. 掃描彩度與同一張負片印成相片的結果脫節。以 18 個色塊的彩度比計算，VISION3 四款印在 2383 上只差一成（0.75～0.83），
///    掃描卻從 0.68 到 1.18；Portra 160 掃描只有原景的 0.34，印在 Endura 上是 0.58。
/// 2. 三層曝光偏移讓中性灰明顯偏黃：Gold 200 的 b* 達 +17，Portra 800 達 +11。
/// 3. 黑白片的掃描反差同樣應與相片一致。同一張負片「掃描」與「印在相紙」的中灰斜率相除，其他黑白片大多在 0.94～1.20，FP4 PLUS、Delta 3200 與
///    ORTHO PLUS 只有 0.65、0.70、0.80；其中 FP4 的負片斜率最高，成品卻比 HP5 平淡。
///
/// 已儲存的照片帶著當時的配方，不能因為更新而變樣，因此修訂值另存於此，由選用欄位 `color_revision` 決定用量：
/// 沒有這個欄位或 0 為原本的樣貌，新選用的底片預設 100。
enum PhotoFilmColorRevision {
    struct Values {
        /// 取代 PhotoFilmSpectralProfile.scannerChroma。
        let chroma: Double
        /// 取代 PhotoFilmSpectralProfile.layerEV。
        let layerEV: SIMD3<Double>
        /// 取代 PhotoFilmSpectralProfile 的 printSlope 與 printMaxDensity；nil 表示不變。
        var paper: SIMD2<Double>? = nil
    }

    /// Portra 與 Gold 200 以同一張負片印在 Endura 上的結果為準，SX-70 以相片本身為準；24 色卡的平均 ΔE 都比修訂前小。
    /// 彩度維持 Kodak 自述的順序：Portra 160 < 400 < 800 < Ektar 100。
    /// VISION3 以量測的「負片印在 2383 上」為準，搭配層間效應 75 與分色校正 35（見 PhotoFilmStock.defaultEffects）：
    /// 平均 ΔE 由 500T 17.9、200T 10.2、250D 13.7、50D 9.8 降到約 9～10。最佳倍率為 1.30、1.05、1.25、1.00，
    /// 再微調到讓四款與鄰近片種仍分得出來的組合。
    /// Reala 100 搭配分色校正 60：膚色原本偏紅約 9°，修訂後與原景相差 2° 以內；彩度提高兩成，補回分色降低的部分並靠近印片。
    static func values(_ p: PhotoFilmSpectralProfile) -> Values? {
        switch p.stock {
        case .filmPortra160: return .init(chroma: 1.25, layerEV: p.layerEV)
        case .filmPortra400: return .init(chroma: 1.12, layerEV: .init(0.10, 0.03, -0.065))
        case .filmPortra800: return .init(chroma: 1.05, layerEV: .init(0.09, 0.022, -0.06))
        case .filmGold200: return .init(chroma: 1.15, layerEV: .init(0.32, 0.08, -0.265))
        case .filmPolaroidSX70: return .init(chroma: 1.0, layerEV: .init(0.20, -0.05, -0.18))
        case .filmVision50D: return .init(chroma: 1.08, layerEV: p.layerEV)
        case .filmVision250D: return .init(chroma: 1.25, layerEV: p.layerEV)
        case .filmVision200T: return .init(chroma: 1.00, layerEV: p.layerEV)
        case .filmVision500T: return .init(chroma: 1.25, layerEV: p.layerEV)
        case .filmReala100: return .init(chroma: 1.22, layerEV: p.layerEV)
        // 三款 ILFORD 黑白片：掃描的中灰斜率與印在相紙上相同。Delta 3200 原廠反差圖的平均斜率為 0.60，與一般底片相近；
        // 紙黑也與其他黑白片一致。
        case .filmFP4: return .init(chroma: p.scannerChroma, layerEV: p.layerEV, paper: .init(1.41, p.printMaxDensity))
        case .filmDelta3200: return .init(chroma: p.scannerChroma, layerEV: p.layerEV, paper: .init(1.12, 2.6))
        case .filmOrtho80: return .init(chroma: p.scannerChroma, layerEV: p.layerEV, paper: .init(1.25, p.printMaxDensity))
        default: return nil
        }
    }

    static func applies(to stock: PhotoFilmStock) -> Bool { values(.init(stock: stock)) != nil }
}

extension PhotoFilmSpectralProfile {
    /// 依用量在原本與修訂後的彩度、三層曝光與印相反差之間內插；0 時完全不變。
    func revised(_ amount: Double) -> Self {
        guard amount > 0, let target = PhotoFilmColorRevision.values(self) else { return self }
        let mix = min(1, amount / 100)
        var result = self
        result.scannerChroma += (target.chroma - scannerChroma) * mix
        result.layerEV += (target.layerEV - layerEV) * mix
        if let paper = target.paper {
            result.printSlope += (paper.x - printSlope) * mix
            result.printMaxDensity += (paper.y - printMaxDensity) * mix
        }
        return result
    }
}
