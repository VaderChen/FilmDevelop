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
    static let all = [endura, print2383, ilfochrome, print2393, print3513]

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
        case .filmSwitchAzure: 0.70
        case .filmVision50D: 0.555
        case .filmVision250D, .filmVision200T: 0.557
        case .filmVision500T: 0.534
        case .filmCineStill800T: 0.533
        case .filmHP5: 0.651
        case .filmFP4, .filmSolarization: 0.792
        case .filmTriX400: 0.631
        case .filmAcros100: 0.605
        case .filmReala100: 0.666
        case .filmDoubleX: 0.654
        case .filmTMax400: 0.678
        case .filmEternaVivid160: 0.549
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint: 0.600
        case .filmEastman5248: 0.593
        case .filmPortra400BW: 0.603
        case .filmTMaxP3200: 0.705
        case .filmNeopan1600: 0.864
        case .filmKodalith: 1.981
        case .filmCommercial: 0.880
        case .filmRecording2475: 0.866
        case .filmKonicaInfrared750: 1.566
        case .filmSuperia1600: 0.736
        case .filmTMax100: 0.601
        case .filmTechnicalPan: 0.655
        case .filmHighSpeedInfrared: 0.851
        case .filmVerita200D: 0.510
        case .filmUltra100: 0.644
        case .filmPortraitXPS160: 0.579
        case .filmUltra50: 0.664
        case .filmVista200: 0.702
        case .filmOrtho80: 0.704
        case .filmSFX200: 0.643
        case .filmDelta3200: 0.628
        default: stock.isMonochrome ? 0.64 : 0.55
        }
    }

    /// 輸入照片已含相機的色調曲線；換回場景反差時除以這個比例（設計值），避免反差重複計算。
    static let renderedContrast = 1.35

    /// 電影拷貝片；其他材料傳回 nil。
    static func cinema(_ paper: PhotoFilmEffects.PaperProfile) -> (material: Self, index: Int)? {
        switch paper {
        case .cinema: (print2383, 1)
        case .cinemaPremier: (print2393, 3)
        case .cinemaEterna: (print3513, 4)
        default: nil
        }
    }

    let sensitivity: [SIMD3<Double>]
    let dyes: [SIMD3<Double>]
    let curve: Curve
    /// 紅、藍感光層相對綠層的曝光換算（曲線的級數乘上 x＋y·tanh，藍層為 z、w）；nil 表示三層共用綠層的曲線。
    ///
    /// 由原廠三條 Status A 曲線換成各層染料量，並計入電影負片三層的斜率比：Vision3 四款的圖面判讀為紅／綠 0.841～0.856、
    /// 藍／綠 0.958～0.966，取 0.851 與 0.963。中灰的配光使三層相等，偏移為零；暗部略偏青、亮部偏黃綠，是電影拷貝片的特徵。
    let layers: SIMD4<Double>?

    /// 400–700 nm 每 25 nm；感度為線性值，染料見 PhotoFilmDyeData。
    private init(red: [Double], green: [Double], blue: [Double], dyes: [SIMD3<Double>], curve: Curve, layers: SIMD4<Double>? = nil) {
        let bands = red.indices.map { SIMD3(red[$0], green[$0], blue[$0]) }
        let sum = bands.reduce(SIMD3<Double>.zero, +)
        sensitivity = bands.map { $0 / sum }
        self.dyes = dyes
        self.curve = curve
        self.layers = layers
    }

    /// KODAK PROFESSIONAL ENDURA Premier（E-4070，RA-4）；曲線取綠記錄，擬合誤差為密度 0.016。
    static let endura = Self(
        red: [0, 0, 0, 0, 0, 0.0073, 0.0259, 0.0364, 0.0673, 0.1706, 0.2508, 0.5035, 0.7578],
        green: [0, 0.1127, 0.3094, 0.7677, 2.3029, 3.495, 7.7271, 0.1436, 0, 0, 0, 0, 0],
        blue: [3.4624, 5.547, 14.0723, 27.5356, 0.6026, 0, 0, 0, 0, 0, 0, 0, 0],
        dyes: PhotoFilmDyeData.endura,
        curve: .init(maximum: 2.4009, share: 0.781, first: .init(2.7646, 0.5707), second: .init(3.1524, -0.452)))

    /// KODAK VISION Color Print Film 2383（H-1-2383，ECP-2D）；曲線取綠記錄，擬合誤差為密度 0.008。
    static let print2383 = Self(
        red: [0, 0, 0, 0, 0, 0, 0, 0, 0.0045, 0.0116, 0.019, 0.0501, 0.0675],
        green: [0, 0, 0.0112, 0.0447, 0.0976, 0.1482, 0.3797, 0.0435, 0.0003, 0, 0, 0, 0],
        blue: [0.4637, 0.9724, 2.5208, 2.3867, 0.0385, 0, 0, 0, 0, 0, 0, 0, 0],
        dyes: PhotoFilmDyeData.print2383,
        curve: .init(maximum: 4.0788, share: 0.05, first: .init(1.8943, -0.2765), second: .init(1.2828, 1.2977)))

    /// KODAK VISION Premier Color Print Film 2393（H-1-2393t，1998，ECP-2）：綠記錄的中間調與 2383 相同，最高密度達 5.5，螢幕上看不出差別；
    /// 個性在三層曲線的差異。擬合誤差為密度 0.006。
    static let print2393 = Self(
        red: [0, 0, 0, 0, 0, 0, 0, 0.001, 0.0052, 0.013, 0.0213, 0.0702, 0.0837],
        green: [0, 0, 0.0125, 0.0511, 0.1259, 0.1571, 0.3983, 0.0369, 0.0001, 0, 0, 0, 0],
        blue: [0.429, 1.0448, 2.8276, 2.098, 0.0275, 0, 0, 0, 0, 0, 0, 0, 0],
        dyes: PhotoFilmDyeData.print2393,
        curve: .init(maximum: 5.5119, share: 0.3115, first: .init(1.4156, 0.4671), second: .init(1.4, 2.2315)),
        layers: .init(0.8915, 0.1215, 0.9663, 0.1325))

    /// FUJICOLOR POSITIVE FILM ETERNA-CP 3513DI（KB-505E，2005，ECP-2B）：暗部反差比 2383 低；綠感光層取 428 nm 以上，以下是印片時由
    /// SC-41 濾除的紫外感度。圖面的密度到 4.0 為止，上限由肩部外推。擬合誤差為密度 0.004。
    static let print3513 = Self(
        red: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0.5253, 2.4327, 4.7246, 5.1263],
        green: [0, 0.4324, 2.3121, 6.5995, 14.6481, 21.9857, 48.2875, 1.6022, 0, 0, 0, 0, 0],
        blue: [29.7222, 45.5824, 127.2296, 329.5665, 8.8568, 0, 0, 0, 0, 0, 0, 0, 0],
        dyes: PhotoFilmDyeData.print3513,
        curve: .init(maximum: 4.2902, share: 0.115, first: .init(1.9583, -0.3376), second: .init(1.2649, 1.6493)),
        layers: .init(1.0042, 0.2243, 0.9556, 0.1696))

    /// ILFOCHROME（CIBACHROME，銀染料漂白法）：幻燈片直接放大成相片，曝光越多密度越低，所以曲線的斜率為負。
    ///
    /// 感光層、染料與曲線形狀取自 Ilfochrome Micrographic 技術資料第 14、15 頁（Type P，P-5 沖洗）；感光圖以標準光源 A 量測，
    /// 已含放大機的鎢絲燈。相紙的光譜沒有公布，兩者同為 Ilfochrome 染料，因此共用。青染料的 640 與 685 nm 雙峰是這種材料的特徵。
    /// Ilfochrome Classic（TDS 305US，2003）只列出密度範圍 2.4、曝光範圍 2.2 log E 與中間調反差 1.3；把 Type P 的綠記錄縱向放大到 2.4、
    /// 橫向拉長 1.2 倍後，曝光範圍為 2.21，反差與 Type P 的比例也和兩份資料相同（1.40／1.50 對 1.3／1.4）。擬合誤差為密度 0.013。
    static let ilfochrome = Self(
        red: [0, 0, 0, 0, 0, 0, 0, 0.4075, 3.4814, 11.6712, 47.8104, 8.9651, 0.0316],
        green: [0, 0, 0.1382, 4.2053, 45.2291, 134.2627, 288.3124, 20.5389, 0.0261, 0, 0, 0, 0],
        blue: [26.9176, 61.5203, 74.3504, 23.352, 2.4558, 0.1438, 0, 0, 0, 0, 0, 0, 0],
        dyes: PhotoFilmDyeData.ilfochrome,
        curve: .init(maximum: 2.3915, share: 0.6853, first: .init(-1.0331, -1.6925), second: .init(-1.7867, 0.3878)))

    /// Ilfochrome 的自我遮色：綠、紅感光層顯影時釋放碘離子，抑制黃染料的漂白，抵銷洋紅與青染料在藍光的多餘吸收；灰階不變。
    ///
    /// 美國專利 4879203 以灰色與單獨藍光曝光比較黃層的感度，密度 0.4 處相差 0.13～0.31 log E，既有的膠態銀作法與最高的一例相同，取 0.31。
    /// 三個數字為青、洋紅、黃密度佔上限的比例對黃層曝光的影響（級），總和為 0。青與洋紅的分配依兩種染料在藍光的吸收比例（設計值）。
    static let ilfochromeMask = SIMD3<Double>(0.38, 1.29, -1.67)

    /// ILFORD MULTIGRADE IV FB Fiber，2 號濾鏡（MULTIGRADE 1+9，2 分鐘）；擬合誤差為密度 0.017。
    static let multigradeCurve = Curve(maximum: 2.0027, share: 0.5704, first: .init(1.7916, -0.2924), second: .init(3.3631, 1.017))
}
