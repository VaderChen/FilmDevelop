import Foundation
import simd

/// 依底片種類決定的顆粒特性。
///
/// 彩色底片：銀鹽漂掉後留下的染料雲分布在三個分開的乳劑層，彼此沒有關聯，感藍層的顆粒通常最粗。原本三層晶體
/// 都同時影響紅綠藍，得到的是中性顆粒；這裡讓每層晶體只管一個顏色，亮度上的顆粒強度維持不變。
///
/// 黑白底片：密度就是銀粒遮蔽的面積，依 Nutting 與 Selwyn 的關係，密度起伏與淨密度的平方根成正比，亮部的顆粒
/// 因此比暗部明顯。染料顆粒相反：耦合劑耗盡後起伏不再增加，原廠曲線由暗部往亮部遞減，即原本的影調分配。
public struct PhotoFilmGrain {
    /// 0 為原本的中性顆粒，1 為三層完全獨立。
    let separation: Double
    /// 紅、綠、藍各層的顆粒對比，已扣除獨立後亮度顆粒的變化。
    let gain: SIMD3<Double>

    /// 紅、綠、藍層的顆粒，以綠感層為 1。取自資料表的分層 RMS 曲線（48 µm 孔徑，中間曝光的平均），
    /// 再除以各層特性曲線的斜率，換算成等效的曝光起伏。
    static func layers(_ stock: PhotoFilmStock) -> SIMD3<Double>? {
        switch stock {
        case .filmVision50D: return .init(1.03, 1, 1.91)
        case .filmVision250D: return .init(1.07, 1, 1.92)
        case .filmVision200T: return .init(0.97, 1, 2.31)
        case .filmVision500T, .filmCineStill800T, .filmBleachBypass: return .init(0.92, 1, 2.61)
        case .filmVerita200D: return .init(1.10, 1, 2.00)
        // Kodak H-1-7248 的分層 RMS 曲線；5247 沒有公布分層資料，取同一家族。
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint, .filmEastman5248: return .init(0.79, 1, 1.97)
        // Kodak 5294 電影反轉片，與 135 的 E100 為同一種乳劑。反轉片以紅、藍兩層較粗。
        case .filmEktachrome100, .filmCrossProcess: return .init(1.59, 1, 1.76)
        // 以下沒有公布分層資料，取同類且感度相近的底片。
        case .filmVelvia50, .filmVelvia100, .filmProvia100F, .filmAstia100F, .filmKodachrome64, .filmKodachrome1940, .filmAerochrome, .filmPolaroidSX70, .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid600, .filmEktachrome7239, .filmEktachrome64T, .filmEktachrome100VS, .filmEktachromeP1600:
            return layers(.filmEktachrome100)
        case .filmPortra160, .filmEktar100, .filmReala100, .filmEternaVivid160, .filmUltra100, .filmPortraitXPS160, .filmUltra50, .filmAgfacolor, .filmSwitchAzure: return layers(.filmVision50D)
        case .filmPortra400, .filmPro400H, .filmSuperia400, .filmGold200, .filmPhoenix200, .filmLomoPurple, .filmLomoTurquoise, .filmLomoMetropolis, .filmRedscale, .filmVista200: return layers(.filmVision250D)
        case .filmPortra800, .filmSuperia1600: return layers(.filmVision500T)
        // 特藝彩色以各自獨立的黑白底片記錄分色，每條底片的顆粒相同。
        case .filmTechnicolor, .filmTechnicolorTwoColor: return .init(1, 1, 1)
        // 加色法只有一層黑白乳劑，但每個濾色片只管一種顏色，三色的顆粒因此互不相關。
        case .filmDufaycolor, .filmPaget: return .init(1, 1, 1)
        case .filmHP5, .filmFP4, .filmOrtho80, .filmSFX200, .filmInfrared400, .filmDelta3200, .filmTriX400, .filmAcros100,
             .filmCollodion, .filmDoubleX, .filmTMax400, .filmTMax100, .filmScala200,
             .filmTechnicalPan, .filmCyanotype, .filmAlbumen, .filmPalladium, .filmHighSpeedInfrared, .filmPortra400BW, .filmTMaxP3200, .filmPolaroid667, .filmPolaroid55,
             .filmRecording2475, .filmKonicaInfrared750, .filmNeopan1600, .filmKodalith, .filmCommercial, .filmSolarization: return nil
        // 彩色斑點由濾色粒鑲嵌計算，見 PhotoFilmMosaic；乳劑本身的銀粒維持中性。
        case .filmAutochrome: return nil
        }
    }

    /// 關閉、黑白或沒有片種時為 nil，沿用原本的程式碼。
    static func active(effects e: PhotoFilmEffects, monochrome: Bool, stock: PhotoFilmStock?) -> PhotoFilmGrain? {
        let separation = min(1, max(0, (e.filmGrain ?? 0) / 100)) * e.layerIndependence
        guard separation > 0, !monochrome, let ratio = stock.flatMap(layers) else { return nil }
        return .init(separation: separation, gain: gain(chroma: e.grainChroma / 100, clumping: e.clumping, separation: separation, ratio: ratio))
    }

    /// 黑白底片改用銀粒影調分配的份量；彩色底片與沒有片種時為 0。黑白幻燈片的銀集中在暗部，與原本的分配同向；
    /// 染料成像的黑白片沒有銀粒，也都是 0。
    public static func silver(effects e: PhotoFilmEffects, stock: PhotoFilmStock?) -> Double {
        stock?.isMonochrome == true && stock?.isMonochromeReversal != true && stock?.isChromogenic != true ? min(1, max(0, (e.filmGrain ?? 0) / 100)) : 0
    }

    /// 每層晶體對紅綠藍的光學深度；每個顏色三層合計都是 2.1，平均吸收率因此相同。
    static func depth(_ layer: Int, chroma: Double, separation: Double) -> SIMD3<Double> {
        let mixed = [SIMD3(0.25, 0.5, 1.35), SIMD3(0.5, 1.35, 0.25), SIMD3(1.35, 0.25, 0.5)][layer] * chroma + 0.70 * (1 - chroma)
        let own = [SIMD3(0, 0, 2.1), SIMD3(0, 2.1, 0), SIMD3(2.1, 0, 0)][layer]
        return mixed * (1 - separation) + own * separation
    }

    /// 平坦場的 Poisson 統計：先算出三色起伏的共變異，再讓加權後的亮度起伏與中性顆粒相同。
    static func gain(chroma: Double, clumping: Double, separation: Double, ratio: SIMD3<Double>) -> SIMD3<Double> {
        let weights = SIMD3(0.2126, 0.7152, 0.0722), mu = 1.2 * 2.598076211 * (0.25 * 0.25 + 0.25 * 0.35 + 0.35 * 0.35) / 3
        func luminance(_ separation: Double, _ gain: SIMD3<Double>) -> Double {
            let depths = (0..<3).map { depth($0, chroma: chroma, separation: separation) }
            // 穿透率的期望值；密度調變的修正與合成時的平均吸收率相同。
            func transmitted(_ tau: (SIMD3<Double>) -> Double) -> Double {
                depths.reduce(1) { product, layer in
                    let exponent = mu * (exp(-tau(layer)) - 1), delta = exponent * 0.25 * clumping
                    return product * exp(exponent) * (1 + delta * delta / 6 + pow(delta, 4) / 120)
                }
            }
            var variance = 0.0
            for a in 0..<3 {
                for b in 0..<3 {
                    let first = transmitted { $0[a] }, second = transmitted { $0[b] }
                    let covariance = transmitted { $0[a] + $0[b] } - first * second
                    variance += weights[a] * weights[b] * gain[a] * gain[b] * covariance / ((1 - first) * (1 - second))
                }
            }
            return variance
        }
        let shape = SIMD3(repeating: 1 - separation) + ratio * separation
        return shape * (luminance(0, .one) / luminance(separation, shape)).squareRoot()
    }
}
