import Foundation
import simd

/// 由原廠資料表的圖判讀的印相材料：感光層、染料與特性曲線。數值為圖面判讀，不是量測檔。
struct PhotoFilmPrintMaterial: Sendable {
    /// 相紙的特性曲線以快、慢兩種乳劑相加表示：上限、慢乳劑比例、各自的斜率（每級）與中心；中灰密度位於 0 級。
    struct Curve: Sendable {
        let maximum: Double, share: Double
        let first: SIMD2<Double>, second: SIMD2<Double>

        func density(_ ev: Double) -> Double {
            maximum * (share / (1 + exp(-first.x * (ev - first.y))) + (1 - share) / (1 + exp(-second.x * (ev - second.y))))
        }
    }

    /// 供顯示卡取用的材料表，順序即索引。
    static let all = [endura, print2383]

    /// 印到原廠相紙時，負片要用真實反差：模型的負片密度為了藝術曲線放大過。數值為特性曲線圖在中灰的斜率。
    static func negativeGamma(_ stock: PhotoFilmStock) -> Double {
        switch stock {
        case .filmPortra160: 0.543
        case .filmPortra400: 0.553
        case .filmPortra800: 0.533
        case .filmEktar100: 0.564
        case .filmGold200: 0.569
        case .filmPro400H: 0.561
        case .filmSuperia400: 0.701
        case .filmPhoenix200: 1.27
        case .filmVision50D: 0.555
        case .filmVision250D, .filmVision200T: 0.557
        case .filmVision500T: 0.534
        case .filmCineStill800T: 0.533
        case .filmHP5: 0.651
        case .filmFP4: 0.792
        case .filmTriX400: 0.631
        case .filmAcros100: 0.605
        case .filmReala100: 0.666
        case .filmDoubleX: 0.654
        case .filmTMax400: 0.678
        case .filmEternaVivid160: 0.549
        case .filmSuperia1600: 0.736
        case .filmTMax100: 0.601
        case .filmVerita200D: 0.510
        case .filmUltra100: 0.644
        case .filmOrtho80: 0.704
        case .filmSFX200: 0.643
        case .filmDelta3200: 0.628
        default: stock.isMonochrome ? 0.64 : 0.55
        }
    }

    /// 輸入照片已含相機的色調曲線；換回場景反差時除以這個比例（設計值），避免反差重複計算。
    static let renderedContrast = 1.35

    let sensitivity: [SIMD3<Double>]
    let dyes: [SIMD3<Double>]
    let curve: Curve

    /// 400–700 nm 每 25 nm；感度為線性值，染料為各染料的相對密度。
    private init(red: [Double], green: [Double], blue: [Double], cyan: [Double], magenta: [Double], yellow: [Double], curve: Curve) {
        let layers = red.indices.map { SIMD3(red[$0], green[$0], blue[$0]) }
        let sum = layers.reduce(SIMD3<Double>.zero, +)
        sensitivity = layers.map { $0 / sum }
        // 每個波段的總和為 1，等量染料才會是中性灰；只保留染料之間的重疊比例。
        dyes = cyan.indices.map { let d = SIMD3(cyan[$0], magenta[$0], yellow[$0]); return d / d.sum() }
        self.curve = curve
    }

    /// KODAK PROFESSIONAL ENDURA Premier（E-4070，RA-4）；曲線取綠記錄，擬合誤差為密度 0.016。
    static let endura = Self(
        red: [0, 0, 0, 0, 0, 0.0073, 0.0259, 0.0364, 0.0673, 0.1706, 0.2508, 0.5035, 0.7578],
        green: [0, 0.1127, 0.3094, 0.7677, 2.3029, 3.495, 7.7271, 0.1436, 0, 0, 0, 0, 0],
        blue: [3.4624, 5.547, 14.0723, 27.5356, 0.6026, 0, 0, 0, 0, 0, 0, 0, 0],
        cyan: [0.077, 0.055, 0.035, 0.031, 0.041, 0.068, 0.156, 0.352, 0.700, 0.928, 1.002, 0.781, 0.439],
        magenta: [0.118, 0.055, 0.085, 0.223, 0.507, 0.839, 1.002, 0.670, 0.217, 0.060, 0.022, 0.012, 0.008],
        yellow: [0.609, 0.887, 0.986, 0.751, 0.362, 0.127, 0.041, 0.014, 0.006, 0.006, 0.006, 0.006, 0.006],
        curve: .init(maximum: 2.4009, share: 0.781, first: .init(2.7646, 0.5707), second: .init(3.1524, -0.452)))

    /// KODAK VISION Color Print Film 2383（H-1-2383，ECP-2D）；曲線取綠記錄，擬合誤差為密度 0.008。
    static let print2383 = Self(
        red: [0, 0, 0, 0, 0, 0, 0, 0, 0.0045, 0.0116, 0.019, 0.0501, 0.0675],
        green: [0, 0, 0.0112, 0.0447, 0.0976, 0.1482, 0.3797, 0.0435, 0.0003, 0, 0, 0, 0],
        blue: [0.4637, 0.9724, 2.5208, 2.3867, 0.0385, 0, 0, 0, 0, 0, 0, 0, 0],
        cyan: [0.28, 0.17, 0.06, 0.032, 0.030, 0.060, 0.16, 0.36, 0.65, 0.91, 1.07, 1.065, 0.87],
        magenta: [0.06, 0.085, 0.072, 0.20, 0.51, 0.80, 0.86, 0.51, 0.20, 0.07, 0.032, 0.017, 0.010],
        yellow: [0.39, 0.70, 0.81, 0.57, 0.27, 0.085, 0.040, 0.022, 0.010, 0.006, 0.005, 0.005, 0.005],
        curve: .init(maximum: 4.0788, share: 0.05, first: .init(1.8943, -0.2765), second: .init(1.2828, 1.2977)))

    /// ILFORD MULTIGRADE IV FB Fiber，2 號濾鏡（MULTIGRADE 1+9，2 分鐘）；擬合誤差為密度 0.017。
    static let multigradeCurve = Curve(maximum: 2.0027, share: 0.5704, first: .init(1.7916, -0.2924), second: .init(3.3631, 1.017))
}
