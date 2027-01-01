import Foundation
import simd

/// 由原廠資料表的光譜感度圖判讀的 13 波段感光量（400–700 nm，每 25 nm），以及感光層校正。
///
/// 圖表為對數、等能量感度；先乘上 D55 日光再取各波段平均，因此與「已白平衡的日光場景」一致。
/// 判讀誤差約 ±0.1（log₁₀），圖表也只代表典型乳劑，不是個別批次的量測。
/// 資料來源：
/// - Kodachrome 64：Kodak E-55
/// - Astia 100F：Fujifilm AF3-149E
/// - Reala 100：Fujifilm AF3-967E
/// - Velvia 100、Superia 1600：Fujifilm Professional Data Guide AF3-207U
/// - ETERNA Vivid 160：Fujifilm KB-0701E
/// - EASTMAN 5247：Kodak TI0835（1993）；EASTMAN EXR 100T 5248：Kodak H-1-7248（1999）
/// - Ektachrome E100VS：Kodak E-163（1998）；Portra 400BW：Kodak F-4012（2001）
/// - Ektachrome P1600：Kodak E-147（2007）；Polaroid 667 與 55：Polaroid T-667、T-55 資料表
/// - Kodak 2475：Kodak Recording Film 2475 資料表；Konica Infrared 750：Konica TDSB-701
/// - VERITA 200D：Kodak H-1-5206；Ektachrome 7239：Kodak H-1-5239
/// - Agfa Portrait XPS 160、Ultra 50：Agfa Range of Films Professional（1998）；Neopan 1600：Fujifilm Professional Data Guide（2005）
/// - Agfa Ultra 100、Vista 200：Agfa F-AF-E6；Agfa Scala 200x：Agfa F-PF-D4
/// - PRO 400H、Superia X-TRA 400：Fujifilm Professional Film Data Guide
/// - Portra 160／400／800：Kodak E-4051、E-4050、E-4040；Ektar 100：E-4046；Gold 200：E-7022；Ektachrome E100：E-4000
/// - VISION3 50D／250D／200T／500T：Kodak H-1-5203、5207、5213、5219（CineStill 800T 為去除抗光暈層的 500T）
/// - Velvia 50：Fujifilm AF3-0221E2；Provia 100F：AF3-036E
/// - Phoenix 200：HARMAN 技術資料的楔形光譜圖沒有刻度數值，只採用峰值與肩部位置
/// - Autochrome：未褪色澱粉粒的光學密度（Lavédrine 與 Gandolfo 量測，載於 Ciortan 等，Eur. Phys. J. Plus 140:384，2025）；
///   Dufaycolor：網屏透光率（Cornwell-Clyne 1951，載於 Hubička 等，arXiv 2501.06216）。兩者都乘上設計的全色乳劑：
///   約 425 nm 以下由攝影用黃濾光片擋掉，655 nm 以上不感光
/// - Aerochrome：Kodak TI-2323（EIR）；紅外線層只剩可見光端，見 PhotoFilmLayerMapping
/// - 黑白片（Tri-X 400：Kodak F-4017；Neopan 100 ACROS：Fujifilm AF3-083E）化為三層權重，
///   寫在 PhotoFilmSpectralProfile。
struct PhotoFilmSensitivityData: Sendable {
    let red: [Double]
    let green: [Double]
    let blue: [Double]
    /// 感光層校正的三列（紅、綠、藍感光層）；每列總和為 1，中性灰不變。
    let calibration: [SIMD3<Double>]
    /// Fuji 第四感色層：對青綠光感光，顯影時抑制紅感層，效果等於紅感層在該處有負感度。
    var cyanInhibition: [Double] = []
    /// 負感度總量相對於紅感層正感度的比例。原廠未公布數值；0.2 取自標準觀察者
    /// CIE RGB 紅色配色函數的負值比例（約 0.2），即該感色層設計所要接近的目標。
    var cyanAmount = 0.0

    /// 感光層校正。
    ///
    /// 由 RGB 還原的光譜刻意平滑，紅色物體在 575–600 nm 的反射被高估，綠感層因此多曝光約 1.2 級，
    /// 負片便把紅色印成橘色。這裡以 24 色卡的實測反射率（BabelColor 平均值，D65／D55）求出各層在
    /// 真實表面上的曝光，再以最小平方法解出保持中性灰的 3×3 修正；綠感層對色塊的平均誤差由 0.31 級
    /// 降為 0.02 級（留一驗證 0.03 級）。負值相當於彩色負片以遮罩與 DIR 耦合劑所做的層間修正。
    static let genericCalibration: [SIMD3<Double>] = [.init(0.735, 0.225, 0.040), .init(-0.290, 1.349, -0.059), .init(0.014, 0.002, 0.984)]
    /// 黑白片只有一層乳劑，不使用紅層提升，紅列維持單獨求解的值。
    static let monochromeCalibration: [SIMD3<Double>] = [.init(0.818, 0.136, 0.046), genericCalibration[1], genericCalibration[2]]

    /// 紅感層的提升量，乘在紅感層高出綠感層的部分，中性灰不變。
    ///
    /// 皮膚與紅色物體在 650 nm 以上的反射持續升高，由 RGB 還原的光譜在這段卻是平的，紅感層因此在膚色上
    /// 少曝光 0.17 級、紅色上少 0.5 級；3×3 修正要兼顧青、藍色塊，補不回來。以同一組色卡對全部片種共同求解，
    /// 各片種的紅列隨之重新求得，紅感層的均方根誤差由 0.22 級降為 0.15 級。
    static let redLift = 0.3
    /// 5247 的紅感層峰值在 659 nm，比其他底片長約 25 nm，更依賴紅色物體在長波段升高的反射；以同一組色卡單獨求解，
    /// 紅感層的均方根誤差由 0.26 級降為 0.19 級。
    static func redLift(_ stock: PhotoFilmStock) -> Double {
        switch stock {
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint: return 0.777
        case .filmLomoTurquoise, .filmSwitchAzure: return 0 // 成紅層感的是藍光
        default: return redLift
        }
    }
    /// 紅感層在葉綠上的減量，乘在 smoothstep(0, leafSpan, 綠感層高出另兩層的比例)，中性灰不變。
    ///
    /// 葉綠素在 675 nm 附近吸收，由 RGB 還原的平滑光譜沒有這個凹陷，植物的紅感層因此多曝光 0.18 級，在正片上
    /// 偏黃 10–20°。以 ECOSTRESS 光譜庫（NASA/JPL）十種草與樹葉的實測反射率求解，均方根誤差由 0.19 級降為
    /// 0.06 級；24 色卡的葉色與綠色是顏料，沒有這段吸收，誤差由 −0.11 級增為 −0.28 級。
    static let leafCut = 0.11
    /// Agfacolor 的紅感層一直感光到 750 nm，會吃到葉片的近紅外反射，方向與其他底片相反：以同一組葉片與 24 色卡
    /// 求解，葉片的均方根誤差由 0.30 級降為 0.06 級，綠葉因此偏橄欖色。
    static func leafCut(_ stock: PhotoFilmStock) -> Double {
        if stock == .filmKodachrome1940 { return -0.19 } // 綠葉比後期的 Kodachrome 更偏橄欖黃。
        if layerMixture(stock) != nil { return 0 } // 感光層已依實拍求解，不再疊加葉綠素的修正。
        return stock == .filmAgfacolor ? -0.18 : leafCut
    }
    static let leafSpan = 0.2
    /// 由 RGB 還原光譜後，對紅感層的兩項修正；amount 為感光層校正量 0–1。
    static func refineRed(_ h: SIMD3<Double>, lift: Double, leaf: Double) -> Double {
        let red = h.x + lift * max(0, h.x - h.y)
        let t = min(1, max(0, (h.y - max(red, h.z)) / max(h.y, 1e-9)) / leafSpan)
        return red * (1 - leaf * t * t * (3 - 2 * t))
    }

    /// 膚色在紅感層與藍感層的修正量（占該層曝光的比例），綠感層為基準；第二版效果計算才使用。
    ///
    /// 血紅素在 540–577 nm 吸收、600 nm 以上幾乎不吸收，由 RGB 還原的平滑光譜沒有這個落差：綠感層多曝光、紅感層少曝光，
    /// 膚色因此偏黃、彩度少約 15%。以 NIST 100 位受試者的實測反射率（J. Res. NIST 122:26，依深淺分 10 組）乘上原廠感度求解，
    /// 各組殘差多在 0.03 級以內。有第四感色層的 Fujifilm 負片原本就接近，幾乎不必修正。
    /// 依實拍求解感光層的片種、單色製程與看不到紅光的片種不使用。
    static func skinLift(_ stock: PhotoFilmStock) -> SIMD2<Double> {
        switch stock {
        case .filmAgfacolor: return .init(0.017, -0.008)
        case .filmAstia100F: return .init(0.103, 0.025)
        case .filmAutochrome: return .init(0.016, 0.065)
        case .filmBleachBypass, .filmCrossProcess: return .init(0.048, -0.019)
        case .filmCineStill800T, .filmVision500T: return .init(0.105, -0.017)
        case .filmDufaycolor, .filmPaget: return .init(0.027, 0.034)
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint: return .init(0.1, -0.049)
        case .filmEastman5248: return .init(0.1, 0.092)
        case .filmEktachrome100: return .init(0.106, -0.059)
        case .filmEktachrome100VS: return .init(0.108, -0.059)
        case .filmEktachrome64T: return .init(0.14, -0.067)
        case .filmEktachrome7239: return .init(0.133, -0.075)
        case .filmEktachromeP1600: return .init(0.088, -0.043)
        case .filmEktar100: return .init(0.087, -0.024)
        case .filmEternaVivid160: return .init(0.089, 0.073)
        case .filmGold200: return .init(0.102, -0.003)
        case .filmInstax: return .init(0.11, 0.052)
        case .filmKodachrome64, .filmKodachrome1940: return .init(0.11, -0.044)
        case .filmPhoenix200: return .init(0.114, -0.066)
        case .filmPolaroid600, .filmPolaroidSpectra: return .init(0.115, -0.022)
        case .filmPolaroid669: return .init(0.143, -0.038)
        case .filmPolaroidSX70: return .init(0.039, -0.026)
        case .filmPortra160: return .init(0.049, -0.019)
        case .filmPortra400: return .init(0.083, -0.035)
        case .filmPortra800: return .init(0.095, -0.035)
        case .filmPortraitXPS160: return .init(0.116, -0.019)
        case .filmPro400H: return .init(0.011, 0.002)
        case .filmProvia100F: return .init(0.099, -0.029)
        case .filmReala100: return .init(-0.012, -0.041)
        case .filmSuperia1600: return .init(0.053, 0.006)
        case .filmSuperia400: return .init(0.024, 0.032)
        case .filmUltra100: return .init(0.077, -0.001)
        case .filmUltra50: return .init(0.107, -0.039)
        case .filmVelvia100: return .init(0.119, 0.013)
        case .filmVelvia50: return .init(0.131, -0.048)
        case .filmVerita200D: return .init(0.076, -0.036)
        case .filmVision200T: return .init(0.108, -0.002)
        case .filmVision250D: return .init(0.104, -0.033)
        case .filmVision50D: return .init(0.093, -0.006)
        case .filmVista200: return .init(0.071, 0.027)
        default: return .zero
        }
    }
    /// 膚色的範圍：線性光的紅／綠與綠／藍比例。深淺不同的實測膚色都在 0.93 以上；中性灰、綠葉、藍天與飽和的紅、橙為 0。
    static func skinGate(_ rgb: SIMD3<Double>) -> Double {
        func gate(_ a: Double, _ b: Double, _ x: Double) -> Double { let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
        let warm = rgb.x / max(rgb.y, 1e-9), soft = rgb.y / max(rgb.z, 1e-9)
        return gate(1, 1.5, warm) * (1 - gate(3, 5, warm)) * gate(0.75, 1.1, soft) * (1 - gate(1.9, 3, soft))
    }

    /// ILFORD 黑白片的日光感度，每帶一值、合計為 1。由原廠感光圖判讀，再以 24 色卡的真實反射光譜修正色彩轉光譜的誤差；
    /// 平均曝光誤差約 0.05 級，ORTHO 與 SFX 約 0.1 級。
    /// 原廠圖是鎢絲燈下的楔形光譜圖，縱軸為對數；光源修正量由原廠的濾鏡係數與日光／鎢絲燈感度比反推。
    static func monochrome(_ stock: PhotoFilmStock) -> [Double]? {
        switch stock {
        case .filmHP5: return [0.0412, 0.0962, 0.1292, 0.1290, 0.1261, 0.1382, 0.1412, 0.1097, 0.0592, 0.0299, 0, 0, 0]
        case .filmFP4, .filmSolarization: return [0.0309, 0.0710, 0.1120, 0.1220, 0.1226, 0.1315, 0.1291, 0.1174, 0.0993, 0.0641, 0, 0, 0]
        case .filmOrtho80: return [0.0807, 0.1663, 0.1980, 0.1752, 0.1490, 0.1513, 0.0796, 0, 0, 0, 0, 0, 0]
        case .filmSFX200: return [0.0429, 0.1024, 0.1331, 0.1243, 0.0991, 0.0829, 0.0692, 0.0608, 0.0626, 0.0583, 0.0537, 0.0549, 0.0559]
        case .filmDelta3200: return [0.0411, 0.0931, 0.1254, 0.1218, 0.1108, 0.1153, 0.1134, 0.0917, 0.0697, 0.0560, 0.0475, 0.0143, 0]
        // 濕版只對藍光與紫外線感光；沒有刻度可讀的原圖，這裡取銀鹵化物未增感的長波端約 500 nm 作近似。
        case .filmCollodion: return [0.34, 0.33, 0.22, 0.09, 0.02, 0, 0, 0, 0, 0, 0, 0, 0]
        // Kodak H-1-5222、F-4043 與 F-4016：取淨密度 0.3 與 1.0 兩條感度的平均，接近中灰的曝光。
        case .filmDoubleX: return [0.0661, 0.1257, 0.1549, 0.1285, 0.1025, 0.1067, 0.1133, 0.0986, 0.0639, 0.0398, 0, 0, 0]
        case .filmTMax400: return [0.0551, 0.0745, 0.0985, 0.1023, 0.1243, 0.1703, 0.1625, 0.1382, 0.0567, 0.0178, 0, 0, 0]
        case .filmTMax100: return [0.1014, 0.1243, 0.1266, 0.1047, 0.1065, 0.1308, 0.128, 0.0984, 0.0597, 0.0196, 0, 0, 0]
        // Kodak F-4001；同樣取淨密度 0.3 與 1.0 的平均，圖從 420 nm 開始，以下沿用該處的感度。
        case .filmTMaxP3200: return [0.0722, 0.1048, 0.1327, 0.1235, 0.1218, 0.1439, 0.1331, 0.1002, 0.0559, 0.0119, 0, 0, 0]
        // Fujifilm Professional Data Guide（2005）的日光光譜圖；算出的 8、21、25 號濾鏡倍數為 2.0、2.9、6.5，原廠為 2、4、8。
        case .filmNeopan1600: return [0.1061, 0.1361, 0.119, 0.085, 0.0777, 0.0995, 0.1073, 0.1215, 0.087, 0.0582, 0.0027, 0, 0]
        // Kodalith 沒有公布感光光譜（TI1105 註明「待補」），只說是正色片；沿用 Ortho Plus 的分布。
        case .filmKodalith: return monochrome(.filmOrtho80)
        // Commercial Film 沒有光譜圖，只說是藍感光；未經增感的溴碘化銀感光到約 500 nm，取截止 470 nm。日光與鎢絲燈感度比為 50：8，
        // 比任何正色片都大，與只感藍光一致。
        case .filmCommercial: return [0.2227, 0.2798, 0.3368, 0.1475, 0.0126, 0.0006, 0, 0, 0, 0, 0, 0, 0]
        // Polaroid T-667 與 T-55。由曲線算出的日光濾鏡倍數，T-55 的 8、15、25、47、58 號與原廠相差 0.2 級以內，T-667 在 0.45 級以內。
        case .filmPolaroid667: return [0.0618, 0.137, 0.1842, 0.1046, 0.067, 0.0844, 0.0975, 0.0756, 0.0523, 0.0677, 0.0678, 0, 0]
        case .filmPolaroid55: return [0.1098, 0.0879, 0.1087, 0.0754, 0.0949, 0.1652, 0.156, 0.1285, 0.0735, 0, 0, 0, 0]
        // Kodak 2475 沒有公布感光光譜；由日光與鎢絲燈下 7 種濾鏡的 14 個倍數反推，起點為延伸紅感的全色片，均方根誤差 0.21 級。
        case .filmRecording2475: return [0.0408, 0.11, 0.1531, 0.0948, 0.0731, 0.093, 0.0788, 0.0484, 0.0496, 0.0749, 0.0956, 0.0751, 0.0128]
        // 可見光的部分；看不到 515～655 nm，712 nm 以上由 PhotoFilmInfraredExposure 計算。圖的縱軸沒有刻度，每格取 10 倍（假設）。
        case .filmKonicaInfrared750: return [0.0637, 0.2794, 0.3462, 0.1314, 0.0139, 0, 0, 0, 0, 0, 0.0006, 0.0201, 0.1448]
        // Kodak P-255，HC-110 沖洗；感度延伸到 690 nm，紅色端比藍色端還高。
        // Kodak F-13 的可見光部分；紅外光另外計算，見 PhotoFilmInfraredExposure。
        case .filmHighSpeedInfrared: return [0.2134, 0.2094, 0.2078, 0.0967, 0.0185, 0.0127, 0.0230, 0.0283, 0.0319, 0.0344, 0.0363, 0.0432, 0.0444]
        case .filmTechnicalPan: return [0.0719, 0.0894, 0.0829, 0.0696, 0.0782, 0.0883, 0.0779, 0.0646, 0.074, 0.0996, 0.1134, 0.0786, 0.0115]
        // Agfa F-PF-D4；紅色端只到 650 nm，因此平均誤差較大（0.10 級）。
        case .filmScala200: return [0.0623, 0.0764, 0.1137, 0.1136, 0.1247, 0.1531, 0.1831, 0.1238, 0.0303, 0.019, 0, 0, 0]
        // Kodak F-4012；650 nm 以上不感光。
        case .filmPortra400BW: return [0.0002, 0.0405, 0.0748, 0.0793, 0.1058, 0.158, 0.1785, 0.1851, 0.1235, 0.0543, 0, 0, 0]
        default: return nil
        }
    }

    static func measured(_ stock: PhotoFilmStock) -> Self? {
        switch stock {
        case .filmKodachrome64, .filmKodachrome1940:
            return .init(
                red: [0, 0, 0, 0.0006, 0.0014, 0.0029, 0.0058, 0.0292, 0.121, 0.285, 0.4718, 0.0809, 0.0016],
                green: [0, 0.0008, 0.0069, 0.0193, 0.072, 0.2298, 0.4584, 0.2073, 0.0053, 0.0002, 0, 0, 0],
                blue: [0.0661, 0.3764, 0.3489, 0.172, 0.0335, 0.003, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.757, 0.185, 0.058), .init(-0.308, 1.346, -0.038), .init(0.023, -0.008, 0.985)])
        case .filmAstia100F:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0006, 0.0111, 0.0426, 0.1442, 0.3341, 0.422, 0.0438, 0.0016],
                green: [0, 0, 0.0003, 0.0077, 0.0576, 0.2241, 0.4402, 0.2427, 0.0269, 0.0005, 0, 0, 0],
                blue: [0.0371, 0.221, 0.4065, 0.2608, 0.0667, 0.0077, 0.0003, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.748, 0.192, 0.060), .init(-0.351, 1.385, -0.034), .init(0.015, -0.005, 0.990)])
        case .filmPro400H:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0002, 0.0048, 0.0642, 0.3451, 0.4215, 0.1601, 0.0039, 0.0001],
                green: [0, 0.0001, 0.0029, 0.0136, 0.0963, 0.2866, 0.4288, 0.1689, 0.0027, 0.0001, 0, 0, 0],
                blue: [0.0796, 0.2388, 0.3132, 0.3477, 0.0199, 0.0008, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.806, 0.159, 0.035), .init(-0.309, 1.363, -0.054), .init(0.022, -0.013, 0.991)],
                cyanInhibition: [0, 0.0002, 0.0076, 0.1198, 0.3357, 0.3729, 0.1551, 0.0084, 0.0003, 0, 0, 0, 0], cyanAmount: 0.2)
        case .filmReala100:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0005, 0.013, 0.0754, 0.2522, 0.4103, 0.2302, 0.0179, 0.0006],
                green: [0, 0, 0.0017, 0.0257, 0.1773, 0.3908, 0.3046, 0.0921, 0.0074, 0.0002, 0, 0, 0],
                blue: [0.1424, 0.2085, 0.3068, 0.2923, 0.0459, 0.0041, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.824, 0.145, 0.031), .init(-0.229, 1.312, -0.083), .init(0.016, -0.002, 0.986)],
                cyanInhibition: [0, 0.0003, 0.0118, 0.1057, 0.328, 0.3785, 0.1631, 0.0123, 0.0004, 0, 0, 0, 0], cyanAmount: 0.2)
        case .filmVelvia100:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0006, 0.0098, 0.0314, 0.1239, 0.3356, 0.4085, 0.087, 0.0032],
                green: [0, 0, 0.0002, 0.0048, 0.0472, 0.2146, 0.4115, 0.2884, 0.0328, 0.0006, 0, 0, 0],
                blue: [0.044, 0.2546, 0.403, 0.2264, 0.0641, 0.0076, 0.0003, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.748, 0.186, 0.066), .init(-0.372, 1.401, -0.029), .init(0.016, -0.004, 0.988)])
        // 鎢光片以 3200 K 光源換算。
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint:
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0001, 0.005, 0.0663, 0.1804, 0.4091, 0.3191, 0.0199],
                green: [0, 0, 0.0002, 0.0054, 0.0245, 0.099, 0.3528, 0.4423, 0.0746, 0.0011, 0, 0, 0],
                blue: [0.2523, 0.281, 0.2598, 0.16, 0.0418, 0.0048, 0.0002, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.639, 0.291, 0.070), .init(-0.463, 1.468, -0.005), .init(0.020, 0.001, 0.979)])
        case .filmEastman5248:
            return .init(
                red: [0.0001, 0.0008, 0.0007, 0.0005, 0.0013, 0.0034, 0.0073, 0.0549, 0.1813, 0.2817, 0.4088, 0.0578, 0.0013],
                green: [0.0041, 0.005, 0.006, 0.0118, 0.0496, 0.2178, 0.5415, 0.162, 0.0022, 0.0001, 0, 0, 0],
                blue: [0.049, 0.1079, 0.2661, 0.5397, 0.0358, 0.0013, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.736, 0.221, 0.043), .init(-0.311, 1.350, -0.039), .init(0.009, -0.003, 0.994)])
        case .filmEternaVivid160:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0001, 0.003, 0.0612, 0.2869, 0.353, 0.2692, 0.0258, 0.0009],
                green: [0, 0, 0.0001, 0.004, 0.0453, 0.1774, 0.4412, 0.3156, 0.0159, 0.0005, 0, 0, 0],
                blue: [0.0449, 0.185, 0.255, 0.4398, 0.0702, 0.0049, 0.0002, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.715, 0.231, 0.054), .init(-0.417, 1.445, -0.028), .init(0.006, 0.004, 0.990)])
        case .filmSuperia1600:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0005, 0.0131, 0.0653, 0.2125, 0.3511, 0.3265, 0.0303, 0.0007],
                green: [0, 0, 0.0015, 0.0188, 0.0932, 0.2022, 0.365, 0.2579, 0.0558, 0.0054, 0.0002, 0, 0],
                blue: [0.1102, 0.2106, 0.2852, 0.3661, 0.0262, 0.0017, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.792, 0.159, 0.049), .init(-0.382, 1.429, -0.047), .init(0.019, -0.008, 0.989)],
                cyanInhibition: [0, 0.0001, 0.0051, 0.0875, 0.2991, 0.394, 0.1953, 0.0183, 0.0005, 0, 0, 0, 0], cyanAmount: 0.2)
        case .filmVerita200D:
            return .init(
                red: [0, 0, 0, 0.0001, 0.0018, 0.0038, 0.0054, 0.0392, 0.2155, 0.337, 0.3627, 0.0341, 0.0004],
                green: [0.0121, 0.0118, 0.0112, 0.0301, 0.1206, 0.2308, 0.3776, 0.1977, 0.0079, 0.0002, 0, 0, 0],
                blue: [0.1856, 0.2431, 0.2878, 0.267, 0.016, 0.0006, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.744, 0.222, 0.034), .init(-0.293, 1.368, -0.075), .init(0.023, -0.010, 0.987)])
        case .filmEktachromeP1600: // E-147
            return .init(
                red: [0.0003, 0.001, 0.0014, 0.0024, 0.0037, 0.0048, 0.0068, 0.0213, 0.1165, 0.2692, 0.4974, 0.0745, 0.0006],
                green: [0.0012, 0.0042, 0.0064, 0.0195, 0.0881, 0.219, 0.3692, 0.2786, 0.0136, 0.0003, 0, 0, 0],
                blue: [0.0757, 0.351, 0.3797, 0.1457, 0.0421, 0.0055, 0.0003, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.820, 0.123, 0.057), .init(-0.337, 1.380, -0.043), .init(0.022, -0.007, 0.985)])
        case .filmEktachrome100VS: // E-163
            return .init(
                red: [0, 0, 0, 0, 0.0003, 0.0027, 0.0048, 0.0212, 0.1552, 0.3357, 0.451, 0.0286, 0.0005],
                green: [0, 0.0001, 0.0028, 0.0146, 0.0736, 0.2063, 0.4012, 0.2927, 0.0086, 0.0001, 0, 0, 0],
                blue: [0.109, 0.3527, 0.4097, 0.12, 0.0082, 0.0005, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.747, 0.200, 0.053), .init(-0.353, 1.387, -0.034), .init(0.030, -0.015, 0.985)])
        case .filmEktachrome64T: // E-130，3200 K
            return .init(
                red: [0, 0, 0.0005, 0.0014, 0.0017, 0.0028, 0.0061, 0.0176, 0.0573, 0.1914, 0.5844, 0.1275, 0.0094],
                green: [0, 0.0003, 0.0025, 0.0092, 0.0349, 0.1309, 0.4276, 0.3748, 0.0195, 0.0003, 0, 0, 0],
                blue: [0.2304, 0.3002, 0.3631, 0.0891, 0.0156, 0.0015, 0.0002, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.808, 0.124, 0.068), .init(-0.406, 1.418, -0.012), .init(0.028, -0.008, 0.980)])
        case .filmEktachrome7239:
            return .init(
                red: [0.0181, 0.0257, 0.0137, 0.0102, 0.0115, 0.0142, 0.0224, 0.0373, 0.0664, 0.1502, 0.4061, 0.218, 0.0063],
                green: [0.0324, 0.0494, 0.0317, 0.0299, 0.0519, 0.1276, 0.2898, 0.3014, 0.0835, 0.0024, 0.0001, 0, 0],
                blue: [0.2547, 0.3382, 0.234, 0.1173, 0.0437, 0.0109, 0.001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.742, 0.213, 0.045), .init(-0.429, 1.505, -0.076), .init(0.022, 0.003, 0.975)])
        case .filmUltra100:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0009, 0.0028, 0.032, 0.2538, 0.4868, 0.2197, 0.0038, 0.0001],
                green: [0, 0, 0.0005, 0.0054, 0.0822, 0.2165, 0.5534, 0.1415, 0.0004, 0, 0, 0, 0],
                blue: [0.1477, 0.2199, 0.279, 0.3393, 0.0124, 0.0017, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.739, 0.218, 0.043), .init(-0.303, 1.337, -0.033), .init(0.024, -0.016, 0.992)])
        case .filmPortraitXPS160: // Agfa 專業底片技術資料（1998 年 9 月）
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0002, 0.0055, 0.1045, 0.3078, 0.4557, 0.1245, 0.0018],
                green: [0, 0.0001, 0.0027, 0.0117, 0.0446, 0.1836, 0.4641, 0.2833, 0.0098, 0.0003, 0, 0, 0],
                blue: [0.1178, 0.2908, 0.3514, 0.2157, 0.0232, 0.0011, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.819, 0.116, 0.065), .init(-0.349, 1.372, -0.023), .init(0.023, -0.010, 0.987)])
        case .filmUltra50: // Agfa 專業底片技術資料（1998 年 9 月）
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0001, 0.0044, 0.0983, 0.33, 0.4593, 0.1062, 0.0015],
                green: [0, 0, 0.0002, 0.0042, 0.0448, 0.2434, 0.4878, 0.2118, 0.0076, 0.0002, 0, 0, 0],
                blue: [0.0867, 0.3386, 0.3909, 0.1744, 0.0091, 0.0002, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.824, 0.114, 0.062), .init(-0.311, 1.337, -0.026), .init(0.027, -0.013, 0.986)])
        case .filmVista200:
            return .init(
                red: [0, 0, 0, 0.001, 0.0028, 0.0064, 0.0121, 0.0474, 0.2931, 0.4531, 0.1818, 0.0023, 0],
                green: [0.0158, 0.0119, 0.009, 0.0188, 0.0891, 0.1899, 0.5049, 0.1602, 0.0005, 0, 0, 0, 0],
                blue: [0.1198, 0.1888, 0.2839, 0.3968, 0.0099, 0.0008, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.717, 0.257, 0.026), .init(-0.316, 1.381, -0.065), .init(0.024, -0.020, 0.995)])
        case .filmAutochrome:
            return .init(
                red: [0.0004, 0.0017, 0.0039, 0.0047, 0.0044, 0.0038, 0.004, 0.0873, 0.3077, 0.3401, 0.2206, 0.0212, 0.0003],
                green: [0.0004, 0.0017, 0.0055, 0.0223, 0.1633, 0.3511, 0.2836, 0.1216, 0.0338, 0.0101, 0.0047, 0.0017, 0.0002],
                blue: [0.0114, 0.0766, 0.236, 0.2854, 0.1849, 0.058, 0.0116, 0.0058, 0.0061, 0.0248, 0.0813, 0.0177, 0.0004],
                calibration: [.init(0.716, 0.253, 0.031), .init(-0.255, 1.368, -0.114), .init(-0.021, 0.015, 1.006)])
        case .filmDufaycolor, .filmPaget: // Paget 的拍攝網屏沒有公布光譜
            return .init(
                red: [0.0003, 0.0016, 0.0037, 0.0065, 0.0049, 0.0048, 0.0046, 0.0703, 0.3176, 0.3439, 0.2202, 0.0213, 0.0003],
                green: [0, 0, 0, 0.0092, 0.1611, 0.3168, 0.284, 0.1555, 0.0555, 0.0151, 0.0025, 0.0002, 0],
                blue: [0.0286, 0.1356, 0.2977, 0.2902, 0.1702, 0.0455, 0.0063, 0.0051, 0.0048, 0.0046, 0.0077, 0.0035, 0.0002],
                calibration: [.init(0.713, 0.253, 0.034), .init(-0.309, 1.392, -0.082), .init(-0.018, 0.032, 0.986)])
        case .filmCyanotype, .filmPalladium: // 三層都是同一張 FP4 PLUS 黑白底片
            let film = monochrome(.filmFP4)!
            return .init(red: film, green: film, blue: film, calibration: [.init(1, 0, 0), .init(0, 1, 0), .init(0, 0, 1)])
        // Meyer，Bild und Ton 11/1953，日光型負片的感度示意圖。縱軸沒有標示，以線性判讀：葉片與青綠色塊的色相
        // 才與 Schilling 1943 年的實拍色卡及現存拷貝相符；當成對數時，綠葉會偏藍綠。
        case .filmAgfacolor:
            return .init(
                red: [0, 0, 0, 0, 0.0003, 0.0209, 0.0691, 0.119, 0.1643, 0.1945, 0.1792, 0.1512, 0.1014],
                green: [0, 0.0005, 0.0176, 0.0747, 0.1538, 0.222, 0.2372, 0.1795, 0.0927, 0.0214, 0.0005, 0, 0],
                blue: [0.0946, 0.1795, 0.2721, 0.2601, 0.159, 0.0339, 0.0007, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.825, 0.079, 0.096), .init(-0.364, 1.475, -0.111), .init(-0.012, 0.033, 0.979)])
        case .filmAlbumen: // 三層都是同一張濕版火棉膠負片
            let film = monochrome(.filmCollodion)!
            return .init(red: film, green: film, blue: film, calibration: [.init(1, 0, 0), .init(0, 1, 0), .init(0, 0, 1)])
        case .filmInstax: // AF3-077E
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0005, 0.014, 0.1152, 0.4051, 0.4401, 0.0244, 0.0005],
                green: [0, 0, 0.0001, 0.0026, 0.0348, 0.1587, 0.413, 0.3814, 0.0091, 0.0003, 0, 0, 0],
                blue: [0.0921, 0.1884, 0.2937, 0.3537, 0.0707, 0.0013, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.819, 0.114, 0.067), .init(-0.416, 1.432, -0.017), .init(0.011, -0.001, 0.99)])
        case .filmPolaroid669: // T-88
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0, 0.0011, 0.021, 0.174, 0.6261, 0.1712, 0.0067],
                green: [0, 0, 0.0004, 0.0106, 0.049, 0.1851, 0.39, 0.3314, 0.0323, 0.0011, 0, 0, 0],
                blue: [0.2205, 0.2578, 0.2632, 0.2143, 0.0362, 0.0076, 0.0003, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.807, 0.121, 0.072), .init(-0.362, 1.385, -0.023), .init(0.017, 0.002, 0.981)])
        case .filmPolaroidSpectra, .filmPolaroid600: // T-990；T-779 沒有感光光譜圖，與它同為 ISO 640 的一體成像片
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0001, 0.0026, 0.037, 0.2774, 0.6515, 0.0308, 0.0006],
                green: [0, 0, 0, 0.0016, 0.0511, 0.2588, 0.3758, 0.3023, 0.01, 0.0003, 0, 0, 0],
                blue: [0.149, 0.2589, 0.3226, 0.2244, 0.0425, 0.0025, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.819, 0.117, 0.064), .init(-0.338, 1.367, -0.029), .init(0.018, -0.003, 0.985)])
        case .filmSuperia400:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0001, 0.0046, 0.0803, 0.317, 0.4156, 0.1721, 0.0099, 0.0003],
                green: [0, 0, 0.0006, 0.0136, 0.0935, 0.2155, 0.4616, 0.2121, 0.003, 0.0001, 0, 0, 0],
                blue: [0.0705, 0.1951, 0.3054, 0.3983, 0.0302, 0.0006, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.799, 0.160, 0.041), .init(-0.349, 1.395, -0.046), .init(0.016, -0.005, 0.989)],
                cyanInhibition: [0, 0.0001, 0.0039, 0.081, 0.3461, 0.4063, 0.1537, 0.0087, 0.0003, 0, 0, 0, 0], cyanAmount: 0.2)
        case .filmPhoenix200:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0004, 0.0062, 0.0432, 0.1286, 0.1781, 0.239, 0.3054, 0.0991],
                green: [0, 0.0001, 0.0019, 0.02, 0.0998, 0.2902, 0.3855, 0.1768, 0.0246, 0.001, 0, 0, 0],
                blue: [0.1968, 0.2832, 0.2861, 0.2107, 0.0232, 0, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.757, 0.175, 0.068), .init(-0.286, 1.335, -0.050), .init(0.024, -0.009, 0.985)])
        case .filmSwitchAzure:
            // HARMAN 資料表（B26）的楔形光譜圖，鎢絲燈光源；依高度換算成等能感度。這裡是乳劑層本身的感光，
            // 成像顏色的互換見 layerMixture。
            return .init(
                red: [0, 0, 0, 0, 0, 0.0001, 0.0023, 0.0318, 0.0714, 0.1034, 0.2506, 0.5292, 0.0112],
                green: [0, 0.0001, 0.0023, 0.0137, 0.0512, 0.2044, 0.4947, 0.2308, 0.0027, 0.0001, 0, 0, 0],
                blue: [0.1730, 0.1881, 0.2217, 0.3403, 0.0709, 0.0058, 0.0002, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.807, 0.112, 0.081), .init(-0.315, 1.342, -0.027), .init(0.005, 0.015, 0.980)])
        case .filmAerochrome:
            // 依序為紅外、紅、綠感光層。
            return .init(
                red: [0, 0, 0, 0, 0.0001, 0.0038, 0.0579, 0.0907, 0.1114, 0.1454, 0.1867, 0.2271, 0.1768],
                green: [0, 0, 0, 0.0005, 0.0096, 0.0261, 0.0192, 0.0474, 0.1194, 0.2924, 0.4338, 0.0502, 0.0014],
                blue: [0, 0, 0, 0.001, 0.0673, 0.3268, 0.4118, 0.1817, 0.0108, 0.0005, 0, 0, 0],
                calibration: [.init(0.695, 0.085, 0.220), .init(-0.077, 0.876, 0.201), .init(-0.131, -0.168, 1.299)])
        default: return nil
        }
    }

    /// 早期片種的原廠感光光譜，只用在校正後的感光層；校正為 0 時仍是原本的近似感度，已存照片不變。
    static func refined(_ stock: PhotoFilmStock) -> Self? {
        switch stock {
        case .filmPortra160:
            return .init(
                red: [0, 0, 0, 0.0012, 0.007, 0.011, 0.016, 0.0746, 0.2902, 0.4542, 0.1357, 0.0097, 0.0003],
                green: [0.031, 0.0325, 0.0335, 0.0503, 0.1199, 0.2087, 0.3447, 0.171, 0.0082, 0.0003, 0, 0, 0],
                blue: [0.1566, 0.2271, 0.3146, 0.2879, 0.013, 0.0008, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.699, 0.320, -0.019), .init(-0.291, 1.416, -0.125), .init(0.025, -0.016, 0.991)])
        case .filmPortra400:
            return .init(
                red: [0, 0, 0, 0.0006, 0.0045, 0.0082, 0.0098, 0.0476, 0.1812, 0.2916, 0.399, 0.0569, 0.0005],
                green: [0.0208, 0.0213, 0.0226, 0.0402, 0.1177, 0.2116, 0.3537, 0.1994, 0.0126, 0.0002, 0, 0, 0],
                blue: [0.1852, 0.2415, 0.2958, 0.2562, 0.0198, 0.0013, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.742, 0.231, 0.027), .init(-0.291, 1.384, -0.093), .init(0.023, -0.009, 0.986)])
        case .filmPortra800:
            return .init(
                red: [0, 0, 0, 0.0002, 0.0016, 0.0036, 0.0057, 0.0326, 0.1589, 0.2561, 0.4157, 0.119, 0.0065],
                green: [0.0076, 0.0085, 0.0096, 0.0264, 0.1205, 0.2311, 0.3867, 0.2013, 0.0082, 0.0001, 0, 0, 0],
                blue: [0.1808, 0.2489, 0.2676, 0.2739, 0.0276, 0.0012, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.755, 0.196, 0.049), .init(-0.290, 1.356, -0.066), .init(0.021, -0.007, 0.986)])
        case .filmEktar100:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0002, 0.0043, 0.0367, 0.1923, 0.2679, 0.3935, 0.099, 0.0061],
                green: [0.0252, 0.0253, 0.0211, 0.0342, 0.1231, 0.2371, 0.3447, 0.1843, 0.0048, 0.0001, 0, 0, 0],
                blue: [0.1542, 0.2343, 0.3186, 0.2861, 0.0065, 0.0002, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.753, 0.216, 0.031), .init(-0.267, 1.364, -0.097), .init(0.024, -0.014, 0.990)])
        case .filmGold200:
            return .init(
                red: [0, 0, 0, 0.0013, 0.0057, 0.0099, 0.0165, 0.0415, 0.1128, 0.2297, 0.4557, 0.1198, 0.0072],
                green: [0.0221, 0.022, 0.0203, 0.0324, 0.1107, 0.2364, 0.4043, 0.1468, 0.0048, 0.0001, 0, 0, 0],
                blue: [0.1303, 0.211, 0.3151, 0.3331, 0.0099, 0.0005, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.757, 0.202, 0.041), .init(-0.261, 1.350, -0.089), .init(0.020, -0.008, 0.988)])
        case .filmVision50D:
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0009, 0.0248, 0.1776, 0.298, 0.4308, 0.0668, 0.001],
                green: [0, 0, 0.0004, 0.0128, 0.1018, 0.2517, 0.4302, 0.1946, 0.0082, 0.0002, 0, 0, 0],
                blue: [0.1332, 0.2077, 0.3196, 0.3307, 0.0084, 0.0003, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.757, 0.188, 0.055), .init(-0.296, 1.340, -0.044), .init(0.022, -0.012, 0.990)])
        case .filmVision250D:
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0006, 0.0177, 0.1402, 0.2985, 0.4036, 0.1322, 0.0072],
                green: [0, 0, 0.0004, 0.0136, 0.1116, 0.2456, 0.4039, 0.2136, 0.011, 0.0003, 0, 0, 0],
                blue: [0.1778, 0.2284, 0.3142, 0.2624, 0.0164, 0.0008, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.760, 0.182, 0.058), .init(-0.298, 1.343, -0.045), .init(0.022, -0.009, 0.987)])
        case .filmVision200T:
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0017, 0.0223, 0.1567, 0.3454, 0.4084, 0.0644, 0.0011],
                green: [0, 0, 0.0002, 0.0069, 0.0815, 0.2115, 0.4255, 0.2618, 0.0124, 0.0002, 0, 0, 0],
                blue: [0.1213, 0.2304, 0.3288, 0.2951, 0.0222, 0.0021, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.752, 0.189, 0.059), .init(-0.339, 1.374, -0.035), .init(0.021, -0.008, 0.987)])
        case .filmVision500T, .filmCineStill800T:
            return .init(
                red: [0, 0, 0, 0, 0.001, 0.0038, 0.0049, 0.0298, 0.1637, 0.3034, 0.3569, 0.1294, 0.007],
                green: [0, 0.0001, 0.003, 0.0139, 0.0892, 0.214, 0.3997, 0.2633, 0.0166, 0.0003, 0, 0, 0],
                blue: [0.1703, 0.2353, 0.2647, 0.2488, 0.0741, 0.0066, 0.0002, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.749, 0.190, 0.061), .init(-0.342, 1.383, -0.041), .init(0.013, 0.003, 0.984)])
        case .filmVelvia50:
            return .init(
                red: [0, 0, 0, 0, 0, 0, 0.0009, 0.0228, 0.1158, 0.2444, 0.4929, 0.111, 0.0123],
                green: [0, 0, 0.0003, 0.0091, 0.0596, 0.2005, 0.4205, 0.2966, 0.0129, 0.0004, 0, 0, 0],
                blue: [0.1643, 0.29, 0.3852, 0.1472, 0.0128, 0.0004, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.754, 0.181, 0.065), .init(-0.351, 1.378, -0.027), .init(0.027, -0.011, 0.984)])
        case .filmProvia100F:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0001, 0.0018, 0.0286, 0.1372, 0.3273, 0.4788, 0.0256, 0.0006],
                green: [0, 0, 0.0007, 0.0147, 0.0809, 0.2404, 0.3314, 0.2922, 0.0391, 0.0006, 0, 0, 0],
                blue: [0.0847, 0.2652, 0.4412, 0.1955, 0.0129, 0.0005, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.747, 0.198, 0.055), .init(-0.358, 1.400, -0.042), .init(0.027, -0.015, 0.988)])
        case .filmEktachrome100:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0001, 0.0015, 0.0128, 0.1315, 0.3147, 0.5195, 0.0196, 0.0004],
                green: [0, 0, 0.0003, 0.0085, 0.0761, 0.2037, 0.389, 0.311, 0.011, 0.0002, 0, 0, 0],
                blue: [0.1023, 0.3431, 0.3726, 0.1658, 0.0142, 0.002, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.752, 0.190, 0.058), .init(-0.356, 1.387, -0.031), .init(0.028, -0.014, 0.986)])
        default: return nil
        }
    }

    /// 套用第四感色層的抑制；在感光層校正之後進行。
    func inhibited(_ bands: [SIMD3<Double>]) -> [SIMD3<Double>] {
        guard !cyanInhibition.isEmpty else { return bands }
        return bands.indices.map { bands[$0] - SIMD3(cyanAmount * cyanInhibition[$0], 0, 0) }
    }
}

/// 感光層彼此混合的負片：染料層接收的感光量，列為成像後的紅、綠、藍層，欄為一般底片的紅、綠、藍感光層，每列合計為 1。
/// LomoChrome 兩款都沒有公布資料，係數由公開實拍的色塊統計求得，屬設計值。
extension PhotoFilmSensitivityData {
    /// Turquoise：官方描述為暖色轉藍、藍色轉金、綠色轉祖母綠，也就是紅、藍兩層的成色劑互換。單純互換會讓橙色變成純藍、綠葉偏青，
    /// 與實拍不符；以同場景對照的 12 個色塊，加上 9 張實拍的植物（色相中位 175°）與天空（61°）求解，連同各層的感度與反差偏移，
    /// 植物、天空與橙色的色相差在 8° 以內，黃色與琥珀色差約 20°。灰階因此略帶黃綠（彩度約 6）。
    /// Metropolis：三層都殘留藍光感度（相當於黃濾層很弱），天空與綠葉因此退淡，只有紅色保留。
    /// Switch Azure：HARMAN 說明「藍光記錄在紅色通道、綠光在綠色通道、紅光在藍色通道」。只用這個互換與原廠光譜，14 個實拍色塊的
    /// 色相差多半已在 28° 以內；剩下的混合量由同一組色塊（天空、植物、紅郵筒、黃花、磚牆、膚色與燈光，取自六篇公開評測）求解，
    /// 紅、綠葉、草地與深藍天的色相差降到 15° 以內，燈光、木屋與紫花仍差 24～30°。
    /// 早期 Kodachrome：1939～1945 年的 170 張原片（國會圖書館 FSA／OWI，公有領域，同一套流程掃描）與 88 張 Kodachrome 25／64
    /// （28 位上傳者）比較，後者依上傳者重抽求 95% 區間。有顯著差異的是：暗灰 b* +7.9（+4.3～+11.0）、a* +3.5，綠葉色相 −15°
    /// （−31～−9），綠與青的彩度約少三至四成五，天空彩度少 11（−16～−2），洋紅少三成；紅色的差異不顯著。
    /// 以 Kodachrome 64 的原廠資料為底求解：感紅、感綠層各多收約四分之一的藍光（鹵化銀本來就感藍，黃色濾層擋不乾淨時即是如此），
    /// 就能同時解釋綠、青、天空變淡。是統計結果的一種解釋，不是量測到的光譜。掃描亮部較暗屬於掃描設定，沒有納入。
    static func layerMixture(_ stock: PhotoFilmStock) -> [SIMD3<Double>]? {
        switch stock {
        case .filmLomoTurquoise: return [.init(0.08, 0.05, 0.87), .init(0.25, 0.52, 0.23), .init(0.54, 0.31, 0.15)]
        case .filmSwitchAzure: return [.init(0, 0.002, 0.998), .init(0.152, 0.775, 0.073), .init(0.713, 0.287, 0)]
        case .filmKodachrome1940: return [.init(0.81, -0.06, 0.25), .init(0.02, 0.69, 0.29), .init(0.05, -0.05, 1)]
        case .filmLomoMetropolis: return [.init(0.73, 0, 0.27), .init(0.11, 0.43, 0.46), .init(0.04, 0, 0.96)]
        default: return nil
        }
    }
}

/// 顯影前把三層感光量重新分配給染料層的特殊底片。
enum PhotoFilmLayerMapping: Int, Sendable {
    case none, purple, infrared, twoColor, redscale, unmasked, exchanged

    init(_ stock: PhotoFilmStock) {
        switch stock {
        case .filmLomoPurple: self = .purple
        case .filmAerochrome: self = .infrared
        case .filmTechnicolorTwoColor: self = .twoColor
        case .filmRedscale: self = .redscale
        case .filmAgfacolor: self = .unmasked
        default: self = .none
        }
    }

    /// 植物在近紅外的反射約為綠光的數倍，而 RGB 沒有這項資訊；只能由「綠多於藍、且不偏紅」推估葉片。
    /// 中性色、膚色與天空的推估值為零，紅外層因此退回紅色端的可見感度。綠色人造物會被誤認為植物。
    static let foliageGain = 6.0
    /// 天空與水面的散射光往紅外持續減弱；依紅與藍的比例外推，使天空呈深藍。藍色人造物同樣會變暗。
    static let skyFalloff = 0.6

    /// 雙色法沒有藍色記錄：紅綠兩條記錄染成橘紅與藍綠，因此綠與藍都由綠記錄推得。
    /// 三個係數決定兩種染料的色相；中性色的三層相同，維持灰色。
    static let twoColorDyes = SIMD3<Double>(0.16, 0.06, 0.45)

    /// 反裝底片的三層曝光，欄為場景的紅、綠、藍感光量。各層都感藍光，光線又先經過橘色片基；
    /// 藍感層位於黃色濾層之後，幾乎收不到光。衰減量是設計值，沒有可用的量測。
    static let redscaleLayers: [SIMD3<Double>] = [.init(1.1, 0, 0.4), .init(0, 0.21, 0.11), .init(0, 0, 0.03)]

    /// LomoChrome Purple 在「效果計算」新版的三層曝光，欄為場景的紅、綠、藍感光量，每列合計為 1。
    /// 洋紅層改感藍光、青層與黃層改感一部分綠光。原廠沒有公布資料；早期的 purple 在紅色佔優勢時保留原色，粉紅、棕色與膚色因此沒有轉色。
    /// 係數由同場景對照的 9 個色塊（同一艘船、沙灘與天空，一張一般負片、一張 Purple）加上 17 張實拍的植物、天空、紅衣與膚色統計求得：
    /// 粉紅的色相差由 70° 降到 28°、沙地由 53～69° 降到 12° 以內、深藍天由 39° 降到 4°，天空的彩度由實拍的 2.5 倍降到 1.4 倍，紅色維持紅色。
    static let exchangedLayers: [SIMD3<Double>] = [.init(0.425, 0.291, 0.284), .init(0.100, 0.108, 0.792), .init(0.112, 0.260, 0.628)]

    /// 沒有色罩的負片印到正片時，每種染料也會擋住另外兩層的光。以 log 曝光表示的 3×3，已減去單位矩陣；
    /// 每列總和為零，中性灰完全不變。由兩部分相乘而得：
    /// - 負片染料在 Agfacolor 電影正片上的實測印片密度（Müller，Agfa Mitteilungen Bd. III，1961），
    ///   每列換算成總和 1；兩種洋紅染料取平均，黃染料在紅、綠的兩格原文從缺，由同文的光譜圖補算。
    /// - 顯影時的層間抑制，權重沿用 PhotoFilmInterimage。強度 0.85 為設計值：原文只說感光層要重疊、曲線不平行，
    ///   沒有數字；以 Schilling 1943 年附圖的 7 個色塊求得，色相的均方根差為 5°，彩度平均相同。
    static let unmaskedLayers: [SIMD3<Double>] = [.init(0.439, -0.254, -0.185), .init(-0.194, 0.288, -0.094), .init(0.015, 0.011, -0.026)]
    /// 負片趾部的曝光（中灰以下約 4.7 級）；更暗處沒有顯影，也就沒有抑制與染料。
    static let unmaskedToe = 0.007

    /// h 依序為紅、綠、藍感光層的曝光；rgb 為線性場景色。
    func apply(_ h: SIMD3<Double>, rgb: SIMD3<Double>) -> SIMD3<Double> {
        func smooth(_ low: Double, _ high: Double, _ x: Double) -> Double {
            let t = min(1, max(0, (x - low) / (high - low)))
            return t * t * (3 - 2 * t)
        }
        switch self {
        case .none: return h
        case .purple:
            // 原廠描述保留紅色；在顯影前連續混合正常與轉色感光量。
            // 這是 RGB 藝術近似，不是原廠光譜量測。
            let preserve = smooth(0.15, 0.65, (rgb.x - max(rgb.y, rgb.z)) / max(1e-7, rgb.x))
            let shifted = SIMD3<Double>(0.45 * h.x + 0.55 * h.y, h.z, h.y)
            return shifted * (1 - preserve) + h * preserve
        case .infrared:
            let leaf = smooth(-0.05, 0.2, (rgb.y - rgb.x) / max(1e-7, rgb.y))
            let sky = pow(min(1, max(rgb.x, 1e-7) / max(rgb.z, 1e-7)), Self.skyFalloff)
            return SIMD3(h.x * sky + Self.foliageGain * leaf * max(0, rgb.y - rgb.z), h.y, h.z)
        case .twoColor:
            let balance = (h.x - h.y) / max(1e-7, max(h.x, h.y)), k = Self.twoColorDyes
            return SIMD3(h.x, h.y + (h.x - h.y) * (k.x + k.y * balance), h.y * (1 - k.z * balance * balance))
        case .redscale:
            return SIMD3((0..<3).map { simd_dot(Self.redscaleLayers[$0], h) })
        case .exchanged:
            return SIMD3((0..<3).map { simd_dot(Self.exchangedLayers[$0], h) })
        case .unmasked:
            let stops = SIMD3((0..<3).map { log(max(0, h[$0]) + Self.unmaskedToe) })
            return SIMD3((0..<3).map { max(0, h[$0]) * exp(simd_dot(Self.unmaskedLayers[$0], stops)) })
        }
    }

    static let metal = """
            if (mode.w > 5.5f) {
                h=float3(\(exchangedLayers.map { "dot(h,float3(\($0.x)f,\($0.y)f,\($0.z)f))" }.joined(separator: ",")));
            } else if (mode.w > 4.5f) {
                h=max(h,float3(0.0f));
                float3 stops=log(h+\(unmaskedToe)f);
                h*=exp(float3(\(unmaskedLayers.map { "dot(stops,float3(\($0.x)f,\($0.y)f,\($0.z)f))" }.joined(separator: ","))));
            } else if (mode.w > 3.5f) {
                h=float3(\(redscaleLayers.map { "dot(h,float3(\($0.x)f,\($0.y)f,\($0.z)f))" }.joined(separator: ",")));
            } else if (mode.w > 2.5f) {
                float balance=(h.r-h.g)/max(1e-7f,max(h.r,h.g));
                h=float3(h.r,h.g+(h.r-h.g)*(\(twoColorDyes.x)f+\(twoColorDyes.y)f*balance),h.g*(1.0f-\(twoColorDyes.z)f*balance*balance));
            } else if (mode.w > 1.5f) {
                float leaf=smoothstep(-0.05f,0.2f,(rgb.g-rgb.r)/max(1e-7f,rgb.g));
                float sky=pow(min(1.0f,max(rgb.r,1e-7f)/max(rgb.b,1e-7f)),\(skyFalloff)f);
                h.r=h.r*sky+\(foliageGain)f*leaf*max(0.0f,rgb.g-rgb.b);
            } else if (mode.w > 0.5f) {
                float dominance=(rgb.r-max(rgb.g,rgb.b))/max(1e-7f,rgb.r);
                float preserve=smoothstep(0.15f,0.65f,dominance);
                h=mix(float3(0.45f*h.r+0.55f*h.g,h.b,h.g),h,preserve);
            }
"""
}
