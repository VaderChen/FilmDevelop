import Foundation
import simd

/// 互易律失效：曝光很久或極短時，底片的感度會下降，各感光層下降的幅度不同，因此還會偏色。
///
/// 數值取自原廠的補償表：「加開幾級光圈」就是同一時間下損失的曝光量；同時建議加濾色片時，
/// 濾色片擋住的色層少損失一些（加開的級數已含濾色片的係數）。以時間補償的資料 Tc = Tm^P，換成同一時間下的
/// 損失是 (1 − 1/P)·log2(Tm)。表中兩點之間依曝光時間的對數內插，超出最後一點沿用最後一段的斜率。
/// `contrast` 為反差的倍率：亮部與暗部的照度不同，失效程度也不同，原廠以縮短顯影抵銷。
/// 支點是補償後的正確曝光，因此套用時損失量也要乘上反差：照原廠建議加開光圈後，中灰回到原位。
enum PhotoFilmReciprocity {
    struct Node: Sendable {
        let seconds: Double
        let loss: SIMD3<Double>
        let contrast: Double

        init(_ seconds: Double, _ stops: Double, filter: SIMD3<Double> = .zero, contrast: Double = 1) {
            self.init(seconds, layers: SIMD3(repeating: stops) - filter / log10(2), contrast: contrast)
        }

        init(_ seconds: Double, layers: SIMD3<Double>, contrast: Double = 1) {
            self.seconds = seconds; loss = layers; self.contrast = contrast
        }
    }

    /// CC 濾色片擋住的感光層與密度；數字為百分之一密度。
    private static func red(_ d: Double) -> SIMD3<Double> { .init(0, d, d) / 100 }
    private static func green(_ d: Double) -> SIMD3<Double> { .init(d, 0, d) / 100 }
    private static func blue(_ d: Double) -> SIMD3<Double> { .init(d, d, 0) / 100 }
    private static func magenta(_ d: Double) -> SIMD3<Double> { .init(0, d, 0) / 100 }
    private static func yellow(_ d: Double) -> SIMD3<Double> { .init(0, 0, d) / 100 }

    /// Tc = Tm^P，一秒以內不需補償。
    private static func power(_ p: Double) -> [Node] { [.init(1, 0), .init(10, (1 - 1 / p) * log2(10))] }

    /// 沒有公布一秒以上數值的彩色負片：Fujifilm 與 Agfa 有公布的十多款在 10 秒平均 0.8 級、100 秒平均 1.7 級。
    private static let colorNegative: [Node] = [.init(1, 0), .init(10, 0.8), .init(100, 1.7)]
    /// 沒有公布數值的舊型反轉片：Agfachrome RSX II 50 與 100 的級數，不取其偏色。
    private static let colorReversal: [Node] = [.init(1, 0), .init(10, 0.5), .init(100, 1)]

    /// 各底片的補償表；nil 為早期材料，沒有可參考的資料，沿用原本的共用估計。
    static func nodes(_ stock: PhotoFilmStock) -> [Node]? {
        switch stock {
        // 一秒以內不需補償，更久須自行測試（Kodak E-4046、E-4050、E-4051、E-4040 與各 VISION3 資料表）。
        case .filmPortra160, .filmPortra400, .filmPortra800, .filmEktar100, .filmGold200, .filmVision50D, .filmVision250D,
             .filmVision200T, .filmVision500T, .filmVerita200D, .filmCineStill800T, .filmBleachBypass, .filmLomoPurple, .filmLomoTurquoise, .filmLomoMetropolis, .filmRedscale, .filmAgfacolor:
            return colorNegative
        // Kodak E-147：1/10,000～1/10 秒不需補償，更久沒有公布。
        case .filmEktachrome7239, .filmCrossProcess, .filmEktachromeP1600: return colorReversal
        // Kodak E-4000：120 秒加 CC10R；加開的級數取濾色片本身的係數。
        case .filmEktachrome100: return [.init(10, 0), .init(120, 1.0 / 3, filter: red(10))]
        // Kodak E-130：1/100～10 秒不需補償，100 秒加開 1/3 級並加 CC05R。
        case .filmEktachrome64T: return [.init(10, 0), .init(100, 1.0 / 3, filter: red(5))]
        // Kodak E-163：1/10,000～10 秒不需補償；更久沿用同一家族的 E100。
        case .filmEktachrome100VS: return nodes(.filmEktachrome100)
        // Fujifilm AF3-0221E2、AF3-036E、AF3-202E、AF3-149E。
        case .filmVelvia50:
            return [.init(1, 0), .init(4, 1.0 / 3, filter: magenta(5)), .init(8, 0.5, filter: magenta(7.5)),
                    .init(16, 2.0 / 3, filter: magenta(10)), .init(32, 1, filter: magenta(12.5))]
        case .filmProvia100F: return [.init(128, 0), .init(240, 1.0 / 3, filter: green(2.5))]
        case .filmVelvia100:
            return [.init(60, 0), .init(120, 1.0 / 3, filter: magenta(2.5)), .init(240, 0.5, filter: magenta(2.5)),
                    .init(480, 2.0 / 3, filter: magenta(2.5))]
        case .filmAstia100F:
            return [.init(60, 0), .init(120, 1.0 / 3, filter: blue(5)), .init(240, 0.5, filter: blue(5)), .init(480, 2.0 / 3, filter: blue(5))]
        // Kodak E-55、E-88 只到 1/10 秒，一秒起不建議使用。
        case .filmKodachrome64: return [.init(0.01, 0), .init(0.1, 1.0 / 3, filter: red(5))]
        // Kodak TI-2323：1/10 秒加開 1 級並加 CC20B。藍濾色片擋住感紅與感綠層，紅外線照樣通過。
        case .filmAerochrome: return [.init(0.01, 0), .init(0.1, layers: SIMD3(repeating: 1) - SIMD3(0, 0.2, 0.2) / log10(2))]
        // Fujifilm Professional Data Guide（AF3-207U）與 Motion Picture Film Manual。
        case .filmPro400H: return [.init(1, 0), .init(4, 0.5), .init(16, 1)]
        case .filmReala100: return [.init(1, 0), .init(4, 1.0 / 3), .init(16, 1)]
        case .filmSuperia400: return [.init(2, 0), .init(4, 1.0 / 3), .init(16, 2.0 / 3), .init(64, 1)]
        case .filmSuperia1600: return [.init(2, 0), .init(4, 2.0 / 3), .init(16, 1.5), .init(64, 2)]
        case .filmEternaVivid160: return [.init(0.1, 0), .init(1, 1.0 / 3)]
        // Kodak TI0835：1 秒加開 1/2 級並加 CC10Y；H-1-7248：1 秒加開 1/3 級。
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint: return [.init(0.1, 0), .init(1, 0.5, filter: yellow(10))]
        case .filmEastman5248: return [.init(0.1, 0), .init(1, 1.0 / 3)]
        // Kodak F-4012：1/10,000～120 秒不需補償；更久沒有公布，取 T-MAX 400 每十倍時間的幅度。
        case .filmPortra400BW: return [.init(120, 0), .init(1200, 1)]
        // Agfa F-AF-E6 與 F-PF-D3。
        case .filmUltra100: return [.init(1, 0), .init(10, 0.5)]
        // Agfa 專業底片技術資料（1998 年 9 月）。
        case .filmPortraitXPS160, .filmUltra50: return [.init(1, 0), .init(10, 1), .init(100, 2)]
        case .filmVista200: return [.init(1, 0), .init(10, 1)]
        case .filmScala200: return [.init(0.5, 0), .init(1, 0.5), .init(10, 1), .init(100, 2)]
        // HARMAN 2017 年各片的指數；Ortho Plus 不在表內，取第三方轉載的 1.25。
        case .filmHP5, .filmPhoenix200, .filmSwitchAzure: return power(1.31)
        // Fujifilm 沒有公布 Neopan 1600 的補償；同為傳統顆粒的高感度片，取 HP5 的指數。
        case .filmNeopan1600: return power(1.31)
        // Kodak F-12（Ektagraphic HC，與 Kodalith Ortho 6556 Type 3 同一種乳劑）：1、10、100 秒加開 1、2、3 級。
        case .filmKodalith: return [.init(0.1, 0), .init(1, 1), .init(10, 2), .init(100, 3)]
        // Kodak F-16：10 秒加 1/2 級、100 秒加 1 級；另建議 1/10、1、10、100 秒縮短顯影 10、20、30、40%，1/100 秒延長 10%。
        // 同一份資料的 HC-110 反差指數與時間的 0.31 次方成正比，換算成反差倍率。
        case .filmCommercial:
            return [.init(0.01, 0, contrast: 0.97), .init(0.04, 0), .init(0.1, 0, contrast: 1.03), .init(1, 0, contrast: 1.07),
                    .init(10, 0.5, contrast: 1.12), .init(100, 1, contrast: 1.17)]
        // 藍曬以 FP4 PLUS 的底片計算；印相的曝光時間另由紙張決定。
        case .filmFP4, .filmCyanotype, .filmPalladium, .filmSolarization: return power(1.26)
        case .filmDelta3200: return power(1.33)
        case .filmSFX200: return power(1.43)
        case .filmOrtho80: return power(1.25)
        // Kodak F-4017、F-4016、F-4043。Tri-X 另建議 1、10、100 秒縮短顯影 10、20、30%，1/1,000 與 1/10,000 秒延長 10、15%；
        // 同一份資料的顯影曲線，斜率與時間的 0.49 次方成正比，換算成反差倍率。
        case .filmTriX400:
            return [.init(0.0001, 0.5, contrast: 0.93), .init(0.001, 0, contrast: 0.95), .init(0.01, 0), .init(0.1, 0),
                    .init(1, 1, contrast: 1.05), .init(10, 2, contrast: 1.12), .init(100, 3, contrast: 1.19)]
        case .filmTMax100: return [.init(0.0001, 1.0 / 3), .init(0.001, 0), .init(0.1, 0), .init(1, 1.0 / 3), .init(10, 0.5), .init(100, 1)]
        case .filmTMax400: return [.init(1, 0), .init(10, 1.0 / 3), .init(100, 1.5)]
        // Kodak F-4001：1/10,000～1 秒不需補償；更久沒有公布，取同類乳劑的 T-MAX 400。
        case .filmTMaxP3200: return nodes(.filmTMax400)
        // Kodak 2475 資料表：1、10、100 秒加開 2/3、1 又 1/3、2 又 1/3 級，反差增加 10、20、30%。
        case .filmRecording2475: return [.init(0.1, 0), .init(1, 2.0 / 3, contrast: 1.10), .init(10, 4.0 / 3, contrast: 1.20), .init(100, 7.0 / 3, contrast: 1.30)]
        // Kodak P-255：10 秒加 1/2 級、100 秒加 1 又 1/2 級；另建議 1 秒起縮短顯影 10%，1/1,000 與 1/10,000 秒延長 20、30%。
        // 同一份資料的 Technidol 曲線，斜率與時間的 0.30 次方成正比，換算成反差倍率。
        case .filmTechnicalPan:
            return [.init(0.0001, 0, contrast: 0.92), .init(0.001, 0, contrast: 0.95), .init(0.01, 0), .init(0.1, 0),
                    .init(1, 0, contrast: 1.03), .init(10, 0.5, contrast: 1.03), .init(100, 1.5, contrast: 1.03)]
        // Kodak F-13：1/1,000 秒的曝光時間乘 1.25、100 秒乘 1.6，1/100～10 秒不需補償。
        case .filmHighSpeedInfrared: return [.init(0.001, 0.32), .init(0.01, 0), .init(10, 0), .init(100, 0.68)]
        // Kodak 5222：一秒以內不需補償；更久沿用同代 Tri-X 每十倍時間 1 級的幅度。
        case .filmDoubleX: return [.init(1, 0), .init(10, 1, contrast: 1.07), .init(100, 2, contrast: 1.14)]
        // 沒有公布數值；Tri-X 400、Agfapan APX 100 與 400 三款傳統黑白片的補償相同。
        case .filmInfrared400, .filmKonicaInfrared750: return [.init(0.1, 0), .init(1, 1, contrast: 1.05), .init(10, 2, contrast: 1.12), .init(100, 3, contrast: 1.19)]
        // Fujifilm AF3-083E：120 秒以內不需補償，120～1,000 秒加開 1/2 級。
        case .filmAcros100: return [.init(60, 0), .init(120, 0.25), .init(1000, 0.75)]
        // Polaroid T-990 的分層曲線，以最靈敏的 1/50 秒為準。
        case .filmPolaroidSX70, .filmPolaroidSpectra:
            return [.init(0.0003, layers: .init(0.29, 0.23, 0.21)), .init(0.001, layers: .init(0.21, 0.19, 0.18)), .init(0.02, 0),
                    .init(0.1, layers: .init(0.16, 0.15, 0.18)), .init(0.3, layers: .init(0.31, 0.29, 0.42)),
                    .init(1, layers: .init(0.39, 0.34, 0.74)), .init(3, layers: .init(0.43, 0.42, 1.15)),
                    .init(10, layers: .init(0.50, 0.45, 1.26)), .init(30, layers: .init(0.59, 0.55, 1.29)),
                    .init(100, layers: .init(0.99, 0.92, 1.81)), .init(300, layers: .init(1.33, 1.29, 2.31))]
        // Polaroid T-779 的日光補償表：時間越長，紅層損失最多。
        case .filmPolaroid600:
            return [.init(0.001, 0), .init(0.008, 1.0 / 3), .init(1.0 / 15, 2.0 / 3, filter: red(10) + yellow(5)),
                    .init(1, 4.0 / 3, filter: red(20) + yellow(10)), .init(10, 2.5, filter: red(30) + yellow(15))]
        // Polaroid T-88 的分層曲線，以最靈敏的 1/30 秒為準；時間越長，紅層損失最多，成品越偏青。
        case .filmPolaroid669:
            return [.init(0.0003, layers: .init(0, 0.17, 0.23)), .init(0.001, layers: .init(0, 0.23, 0.37)), .init(0.003, layers: .init(0, 0.23, 0.33)),
                    .init(0.01, layers: .init(0, 0.10, 0.17)), .init(0.03, 0), .init(0.1, layers: .init(0.03, 0.03, 0)),
                    .init(0.3, layers: .init(0.37, 0.17, 0)), .init(1, layers: .init(0.73, 0.43, 0.17)), .init(3, layers: .init(0.97, 0.60, 0.30)),
                    .init(10, layers: .init(1.17, 0.90, 0.40)), .init(30, layers: .init(1.50, 1.20, 0.67)), .init(100, layers: .init(1.83, 1.60, 0.93))]
        // Polaroid T-667 與 T-55 的曲線；1/20 秒以內不需補償。
        case .filmPolaroid667:
            return [.init(0.06, 0), .init(0.1, 0.05), .init(0.3, 0.24), .init(1, 0.57), .init(3, 0.95), .init(10, 1.45), .init(30, 1.99), .init(70, 2.46)]
        case .filmPolaroid55:
            return [.init(0.07, 0), .init(0.3, 0.11), .init(1, 0.29), .init(3, 0.51), .init(10, 0.79), .init(30, 1.06), .init(70, 1.27)]
        // instax 沒有公布；取同廠即影即有 FP-100C（2005 年資料指南）：1/10 秒加 1/3 級與 5Y，1 秒加 1 又 1/3 級與 20Y。
        case .filmInstax: return [.init(0.01, 0), .init(0.1, layers: .init(0.33, 0.33, 0.17)), .init(1, layers: .init(1.33, 1.33, 0.67))]
        case .filmTechnicolor, .filmTechnicolorTwoColor, .filmCollodion, .filmAutochrome, .filmDufaycolor, .filmPaget, .filmAlbumen, .filmKodachrome1940: return nil
        }
    }

    /// 某一曝光時間的三層損失（級）與反差倍率。
    static func response(_ nodes: [Node], seconds: Double) -> (loss: SIMD3<Double>, contrast: Double) {
        let first = nodes[0]
        // 第一點沒有損失時，更短的時間也不需補償；有損失時沿用第一段的斜率。
        if seconds <= first.seconds, first.loss == .zero { return (first.loss, first.contrast) }
        let upper = min(nodes.count - 1, max(1, nodes.firstIndex { seconds < $0.seconds } ?? nodes.count - 1))
        let a = nodes[upper - 1], b = nodes[upper]
        let t = log(seconds / a.seconds) / log(b.seconds / a.seconds)
        return (simd_max(.zero, a.loss + (b.loss - a.loss) * t), a.contrast + (b.contrast - a.contrast) * t)
    }

    /// 各層曝光要扣除的級數；已含反差的倍率，以及沖洗溫度（見 PhotoFilmTemperature）與拍攝光線（見 PhotoFilmTakingLight）的影響。
    static func offset(_ p: PhotoFilmSpectralProfile, effects: PhotoFilmEffects) -> SIMD3<Double> {
        let result = response(p, effects: effects), light = PhotoFilmTakingLight.shift(p.stock, effects: effects)
        // 光線造成的偏移沒有補償，與場景的曝光一樣乘上各層的增益。
        func shifted(_ loss: SIMD3<Double>) -> SIMD3<Double> { light == .zero ? loss : loss - light * p.layerGain }
        guard let heat = PhotoFilmTemperature.response(p.stock, celsius: effects.developerTemperature) else { return shifted(result.loss * result.contrast) }
        return shifted((result.loss + heat.loss) * result.contrast * heat.gain)
    }

    /// 片種的補償資料在配方中的損失與反差；`reciprocityData` 為 0 時與原本的共用公式相同。
    static func response(_ p: PhotoFilmSpectralProfile, effects e: PhotoFilmEffects) -> (loss: SIMD3<Double>, contrast: Double) {
        let t = e.exposureSeconds
        let long = max(0, log2(max(1, t))), short = max(0, log2(0.001 / max(t, 0.0001)))
        let amount = e.reciprocityAmount / 100
        let base = amount * (0.12 * long + 0.05 * short)
        // 共用公式的分層係數是明示的藝術先驗；沒有從數位照片快門反推底片。
        let shared = p.monochrome ? SIMD3<Double>(repeating: base) : .init(base * 1.12, base, base * 1.28)
        let share = (e.reciprocityData ?? 0) / 100
        guard share > 0, amount > 0, let nodes = nodes(p.stock) else { return (shared, 1) }
        let measured = response(nodes, seconds: t)
        return (shared + (measured.loss * amount - shared) * share, 1 + (measured.contrast - 1) * amount * share)
    }
}
