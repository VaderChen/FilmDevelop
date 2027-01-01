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
    ///
    /// Redscale 原本是設計值：白色只到 L* 65 的橘色，要再多 4 級曝光才轉黃。改以實拍的統計求解（維基共享資源 21 張、7 位拍攝者，
    /// 略過 3 張曝光過度或太暗的），目標是灰階在各亮度的色調：L* 31 為 a* 18、b* 20，L* 55 為 26、41，L* 71 為 10、60，L* 79 為 1、65；
    /// 其中一張以七種曝光拍攝同一景，天空由 L* 50 的紅橘色（a* 30）轉到 L* 78 的黃色（a* 2），L* 55～79 與跨拍攝者的中位數相差 4 以內。
    /// 綠感層多得 1.1 級曝光，等於常見的「以較低感光度拍攝」；修訂後中灰亮度不變，白色為 L* 82 的淡黃。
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
        case .filmRedscale: return .init(chroma: 0.86, layerEV: .init(0.43, 1.10, 0), paper: .init(1.45, 2.6))
        // 三款 ILFORD 黑白片：掃描的中灰斜率與印在相紙上相同。Delta 3200 原廠反差圖的平均斜率為 0.60，與一般底片相近；
        // 紙黑也與其他黑白片一致。
        case .filmFP4: return .init(chroma: p.scannerChroma, layerEV: p.layerEV, paper: .init(1.41, p.printMaxDensity))
        case .filmDelta3200: return .init(chroma: p.scannerChroma, layerEV: p.layerEV, paper: .init(1.12, 2.6))
        case .filmOrtho80: return .init(chroma: p.scannerChroma, layerEV: p.layerEV, paper: .init(1.25, p.printMaxDensity))
        default: return nil
        }
    }

    /// 「效果計算」新版使用的影調。
    struct Tone {
        /// 印相斜率與最大密度。
        let paper: SIMD2<Double>
        /// 三層曝光偏移的倍率：斜率提高會把同樣的偏移放大成更重的偏色。
        var cast = 1.0
        /// 取代三層曝光偏移；nil 表示只套用 `cast`。
        var layerEV: SIMD3<Double>? = nil
        /// 三層的反差，取代 PhotoFilmSpectralProfile.layerGain；nil 表示不變。
        var gain: SIMD3<Double>? = nil
        /// 掃描彩度的倍率：斜率提高會連帶提高彩度，用來維持已對照相片調好的彩度。
        var chroma = 1.0
        /// 取代底片原本的感光層分配；nil 表示不變。
        var layers: PhotoFilmLayerMapping? = nil
    }

    /// nil 表示不變。
    /// SX-70 早期憑印象設定，風格強度 100 時灰階只從 54 到 155，中灰斜率 0.43，整張像蒙了一層灰。Polaroid 的 Time-Zero 資料表（SX-70 相機的底片）
    /// 沒有曲線，但標示「中等反差」；同系列的 T-779 資料表把中等反差定義為斜率 1.10～1.70。成品（含預設的顯影補償）取中間的 1.4；最大密度為設計值。
    /// 原本三層的反差各不相同（0.93、0.86、1.04），斜率提高後亮部變成粉紫色；改為大致相同，藍層略低，亮部呈奶油色，
    /// 與 T-779 亮部偏黃的方向一致。
    ///
    /// 彩色負片：黑白片掃描的中灰斜率約為負片斜率的 1.6～1.8 倍，彩色片裡卻有六款只有 1.1～1.4 倍，同一種掃描器對同樣反差的負片給出不同的成品，
    /// 風格強度 100 時白色只到 164～187，照片像蒙了一層灰。這裡提高到 1.6 倍。
    /// 12 張照片與「同一張負片印在 Endura 或 2383」相比，平均 ΔE 全部變小：Portra 160 12.7→8.2、Portra 400 11.6→9.7、
    /// PRO 400H 13.1→9.4、Reala 100 14.7→10.2、VISION3 500T 8.9→6.0、250D 8.3→6.2。
    /// 5247 與 5248 也只有 1.4 倍，但白色已與修訂後的 500T 相當，再提高會與 VISION3 幾乎分不出來（平均 ΔE 3.9 與 3.3），維持不變。
    static func tone(_ stock: PhotoFilmStock) -> Tone? {
        switch stock {
        case .filmPolaroidSX70: .init(paper: .init(2.27, 1.8), cast: 0.6, gain: .init(0.95, 0.94, 0.91))
        case .filmPortra160: .init(paper: .init(1.14, 2.6), chroma: 0.80)
        case .filmPortra400: .init(paper: .init(1.10, 2.6), chroma: 0.91)
        case .filmPro400H: .init(paper: .init(1.15, 2.6), chroma: 0.95)
        case .filmReala100: .init(paper: .init(1.32, 2.6), chroma: 0.87)
        case .filmVision250D: .init(paper: .init(1.19, 2.6), chroma: 0.88)
        case .filmVision500T: .init(paper: .init(1.24, 2.6), chroma: 0.82)
        case .filmLomoPurple: .init(paper: .init(1.25, 2.6), gain: .init(1.014, 1, 0.986), chroma: 1.65, layers: .exchanged)
        default: nil
        }
    }

    /// 只有第三版使用的影調；沒有時第三版沿用 `tone`。
    ///
    /// Cross Process（正片以負片藥水沖洗）早期憑印象設定，整張比同一款正片正常沖洗還平：12 張照片的 L* 標準差只有 Ektachrome E100 的 0.74 倍，
    /// 亮部停在 217／197／209，暗部發灰。同一場景分別以兩種方式沖洗的實拍對照（Kodak E100 三組、Agfa Precisa CT 七組）正好相反，
    /// 反差高 1.26～1.74 倍，亮部直上全白。掃描自動拉開黑白點約占 1.09 倍，扣除後取 1.20 倍，並計入三層的負片斜率：
    /// 正片在 C-41 中的斜率約為彩色負片的 1.5 倍，所以曝光寬容度也跟著變小。
    /// 偏色隨底片而異，這裡取 Kodak：E100 正沖本身為中性的兩組，負沖後暗部到中間調的 a* 平均 −11、b* +5；E100VS 的 9 張則偏金黃，亮部 b* +13。
    /// 灰階在 L* 15、37、62、86 的 a*／b* 因此定為 −8/+3、−10/+7、−8/+9、−2/+8，兩端回到中性。
    static func graduatedTone(_ stock: PhotoFilmStock) -> Tone? {
        switch stock {
        case .filmCrossProcess: .init(paper: .init(1.94, 2.6), layerEV: .init(-0.07, 0.20, -0.13), gain: .init(1.64, 1.50, 1.52), chroma: 0.99)
        default: nil
        }
    }

    static func tone(_ stock: PhotoFilmStock, _ effects: PhotoFilmEffects) -> Tone? {
        guard effects.revised else { return nil }
        return (effects.graduated ? graduatedTone(stock) : nil) ?? tone(stock)
    }

    static func applies(to stock: PhotoFilmStock) -> Bool { values(.init(stock: stock)) != nil }
}

extension PhotoFilmSpectralProfile {
    /// 配方選用的修訂：色彩修訂依用量內插，影調隨「效果計算」的版本。
    func revised(_ effects: PhotoFilmEffects) -> Self {
        var result = revised(effects.colorRevision ?? 0)
        guard let tone = PhotoFilmColorRevision.tone(stock, effects) else { return result }
        result.printSlope = tone.paper.x; result.printMaxDensity = tone.paper.y
        result.scannerChroma *= tone.chroma
        result.layerMapping = tone.layers ?? layerMapping
        result.layerEV *= tone.cast
        if let released = Self.all.first(where: { $0.stock == stock }) { // 保留長曝與溫度的倍率與偏移
            if let gain = tone.gain { result.layerGain *= gain / released.layerGain }
            if let exposure = tone.layerEV { result.layerEV += exposure - released.layerEV * tone.cast }
        }
        return result
    }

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
