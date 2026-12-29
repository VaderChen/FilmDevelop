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
/// - VERITA 200D：Kodak H-1-5206；Ektachrome 7239：Kodak H-1-5239
/// - Agfa Ultra 100：Agfa F-AF-E6；Agfa Scala 200x：Agfa F-PF-D4
/// - PRO 400H、Superia X-TRA 400：Fujifilm Professional Film Data Guide
/// - Phoenix 200：HARMAN 技術資料的楔形光譜圖沒有刻度數值，只採用峰值與肩部位置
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
    static let genericCalibration: [SIMD3<Double>] = [.init(0.818, 0.136, 0.046), .init(-0.290, 1.349, -0.059), .init(0.014, 0.002, 0.984)]

    /// ILFORD 黑白片的日光感度，每帶一值、合計為 1。由原廠感光圖判讀，再以 24 色卡的真實反射光譜修正色彩轉光譜的誤差；
    /// 平均曝光誤差約 0.05 級，ORTHO 與 SFX 約 0.1 級。
    /// 原廠圖是鎢絲燈下的楔形光譜圖，縱軸為對數；光源修正量由原廠的濾鏡係數與日光／鎢絲燈感度比反推。
    static func monochrome(_ stock: PhotoFilmStock) -> [Double]? {
        switch stock {
        case .filmHP5: return [0.0412, 0.0962, 0.1292, 0.1290, 0.1261, 0.1382, 0.1412, 0.1097, 0.0592, 0.0299, 0, 0, 0]
        case .filmFP4: return [0.0309, 0.0710, 0.1120, 0.1220, 0.1226, 0.1315, 0.1291, 0.1174, 0.0993, 0.0641, 0, 0, 0]
        case .filmOrtho80: return [0.0807, 0.1663, 0.1980, 0.1752, 0.1490, 0.1513, 0.0796, 0, 0, 0, 0, 0, 0]
        case .filmSFX200: return [0.0429, 0.1024, 0.1331, 0.1243, 0.0991, 0.0829, 0.0692, 0.0608, 0.0626, 0.0583, 0.0537, 0.0549, 0.0559]
        case .filmDelta3200: return [0.0411, 0.0931, 0.1254, 0.1218, 0.1108, 0.1153, 0.1134, 0.0917, 0.0697, 0.0560, 0.0475, 0.0143, 0]
        // 濕版只對藍光與紫外線感光；沒有刻度可讀的原圖，這裡取銀鹵化物未增感的長波端約 500 nm 作近似。
        case .filmCollodion: return [0.34, 0.33, 0.22, 0.09, 0.02, 0, 0, 0, 0, 0, 0, 0, 0]
        // Kodak H-1-5222、F-4043 與 F-4016：取淨密度 0.3 與 1.0 兩條感度的平均，接近中灰的曝光。
        case .filmDoubleX: return [0.0661, 0.1257, 0.1549, 0.1285, 0.1025, 0.1067, 0.1133, 0.0986, 0.0639, 0.0398, 0, 0, 0]
        case .filmTMax400: return [0.0551, 0.0745, 0.0985, 0.1023, 0.1243, 0.1703, 0.1625, 0.1382, 0.0567, 0.0178, 0, 0, 0]
        case .filmTMax100: return [0.1014, 0.1243, 0.1266, 0.1047, 0.1065, 0.1308, 0.128, 0.0984, 0.0597, 0.0196, 0, 0, 0]
        // Agfa F-PF-D4；紅色端只到 650 nm，因此平均誤差較大（0.10 級）。
        case .filmScala200: return [0.0623, 0.0764, 0.1137, 0.1136, 0.1247, 0.1531, 0.1831, 0.1238, 0.0303, 0.019, 0, 0, 0]
        default: return nil
        }
    }

    static func measured(_ stock: PhotoFilmStock) -> Self? {
        switch stock {
        case .filmKodachrome64:
            return .init(
                red: [0, 0, 0, 0.0006, 0.0014, 0.0029, 0.0058, 0.0292, 0.121, 0.285, 0.4718, 0.0809, 0.0016],
                green: [0, 0.0008, 0.0069, 0.0193, 0.072, 0.2298, 0.4584, 0.2073, 0.0053, 0.0002, 0, 0, 0],
                blue: [0.0661, 0.3764, 0.3489, 0.172, 0.0335, 0.003, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.824, 0.120, 0.057), .init(-0.308, 1.346, -0.038), .init(0.023, -0.008, 0.985)])
        case .filmAstia100F:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0006, 0.0111, 0.0426, 0.1442, 0.3341, 0.422, 0.0438, 0.0016],
                green: [0, 0, 0.0003, 0.0077, 0.0576, 0.2241, 0.4402, 0.2427, 0.0269, 0.0005, 0, 0, 0],
                blue: [0.0371, 0.221, 0.4065, 0.2608, 0.0667, 0.0077, 0.0003, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.822, 0.119, 0.059), .init(-0.351, 1.385, -0.034), .init(0.015, -0.005, 0.990)])
        case .filmPro400H:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0002, 0.0048, 0.0642, 0.3451, 0.4215, 0.1601, 0.0039, 0.0001],
                green: [0, 0.0001, 0.0029, 0.0136, 0.0963, 0.2866, 0.4288, 0.1689, 0.0027, 0.0001, 0, 0, 0],
                blue: [0.0796, 0.2388, 0.3132, 0.3477, 0.0199, 0.0008, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.812, 0.152, 0.036), .init(-0.309, 1.363, -0.054), .init(0.022, -0.013, 0.991)],
                cyanInhibition: [0, 0.0002, 0.0076, 0.1198, 0.3357, 0.3729, 0.1551, 0.0084, 0.0003, 0, 0, 0, 0], cyanAmount: 0.2)
        case .filmReala100:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0005, 0.013, 0.0754, 0.2522, 0.4103, 0.2302, 0.0179, 0.0006],
                green: [0, 0, 0.0017, 0.0257, 0.1773, 0.3908, 0.3046, 0.0921, 0.0074, 0.0002, 0, 0, 0],
                blue: [0.1424, 0.2085, 0.3068, 0.2923, 0.0459, 0.0041, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.831, 0.137, 0.032), .init(-0.229, 1.312, -0.083), .init(0.016, -0.002, 0.986)],
                cyanInhibition: [0, 0.0003, 0.0118, 0.1057, 0.328, 0.3785, 0.1631, 0.0123, 0.0004, 0, 0, 0, 0], cyanAmount: 0.2)
        case .filmVelvia100:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0006, 0.0098, 0.0314, 0.1239, 0.3356, 0.4085, 0.087, 0.0032],
                green: [0, 0, 0.0002, 0.0048, 0.0472, 0.2146, 0.4115, 0.2884, 0.0328, 0.0006, 0, 0, 0],
                blue: [0.044, 0.2546, 0.403, 0.2264, 0.0641, 0.0076, 0.0003, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.819, 0.118, 0.063), .init(-0.372, 1.401, -0.029), .init(0.016, -0.004, 0.988)])
        // 鎢光片以 3200 K 光源換算。
        case .filmEternaVivid160:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0001, 0.003, 0.0612, 0.2869, 0.353, 0.2692, 0.0258, 0.0009],
                green: [0, 0, 0.0001, 0.004, 0.0453, 0.1774, 0.4412, 0.3156, 0.0159, 0.0005, 0, 0, 0],
                blue: [0.0449, 0.185, 0.255, 0.4398, 0.0702, 0.0049, 0.0002, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.812, 0.130, 0.058), .init(-0.417, 1.445, -0.028), .init(0.006, 0.004, 0.990)])
        case .filmSuperia1600:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0005, 0.0131, 0.0653, 0.2125, 0.3511, 0.3265, 0.0303, 0.0007],
                green: [0, 0, 0.0015, 0.0188, 0.0932, 0.2022, 0.365, 0.2579, 0.0558, 0.0054, 0.0002, 0, 0],
                blue: [0.1102, 0.2106, 0.2852, 0.3661, 0.0262, 0.0017, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.813, 0.137, 0.050), .init(-0.382, 1.429, -0.047), .init(0.019, -0.008, 0.989)],
                cyanInhibition: [0, 0.0001, 0.0051, 0.0875, 0.2991, 0.394, 0.1953, 0.0183, 0.0005, 0, 0, 0, 0], cyanAmount: 0.2)
        case .filmVerita200D:
            return .init(
                red: [0, 0, 0, 0.0001, 0.0018, 0.0038, 0.0054, 0.0392, 0.2155, 0.337, 0.3627, 0.0341, 0.0004],
                green: [0.0121, 0.0118, 0.0112, 0.0301, 0.1206, 0.2308, 0.3776, 0.1977, 0.0079, 0.0002, 0, 0, 0],
                blue: [0.1856, 0.2431, 0.2878, 0.267, 0.016, 0.0006, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.824, 0.134, 0.042), .init(-0.293, 1.368, -0.075), .init(0.023, -0.010, 0.987)])
        case .filmEktachrome7239:
            return .init(
                red: [0.0181, 0.0257, 0.0137, 0.0102, 0.0115, 0.0142, 0.0224, 0.0373, 0.0664, 0.1502, 0.4061, 0.218, 0.0063],
                green: [0.0324, 0.0494, 0.0317, 0.0299, 0.0519, 0.1276, 0.2898, 0.3014, 0.0835, 0.0024, 0.0001, 0, 0],
                blue: [0.2547, 0.3382, 0.234, 0.1173, 0.0437, 0.0109, 0.001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.826, 0.132, 0.042), .init(-0.429, 1.505, -0.076), .init(0.022, 0.003, 0.975)])
        case .filmUltra100:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0009, 0.0028, 0.032, 0.2538, 0.4868, 0.2197, 0.0038, 0.0001],
                green: [0, 0, 0.0005, 0.0054, 0.0822, 0.2165, 0.5534, 0.1415, 0.0004, 0, 0, 0, 0],
                blue: [0.1477, 0.2199, 0.279, 0.3393, 0.0124, 0.0017, 0.0001, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.826, 0.127, 0.047), .init(-0.303, 1.337, -0.033), .init(0.024, -0.016, 0.992)])
        case .filmSuperia400:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0001, 0.0046, 0.0803, 0.317, 0.4156, 0.1721, 0.0099, 0.0003],
                green: [0, 0, 0.0006, 0.0136, 0.0935, 0.2155, 0.4616, 0.2121, 0.003, 0.0001, 0, 0, 0],
                blue: [0.0705, 0.1951, 0.3054, 0.3983, 0.0302, 0.0006, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.810, 0.149, 0.041), .init(-0.349, 1.395, -0.046), .init(0.016, -0.005, 0.989)],
                cyanInhibition: [0, 0.0001, 0.0039, 0.081, 0.3461, 0.4063, 0.1537, 0.0087, 0.0003, 0, 0, 0, 0], cyanAmount: 0.2)
        case .filmPhoenix200:
            return .init(
                red: [0, 0, 0, 0, 0, 0.0004, 0.0062, 0.0432, 0.1286, 0.1781, 0.239, 0.3054, 0.0991],
                green: [0, 0.0001, 0.0019, 0.02, 0.0998, 0.2902, 0.3855, 0.1768, 0.0246, 0.001, 0, 0, 0],
                blue: [0.1968, 0.2832, 0.2861, 0.2107, 0.0232, 0, 0, 0, 0, 0, 0, 0, 0],
                calibration: [.init(0.816, 0.118, 0.066), .init(-0.286, 1.335, -0.050), .init(0.024, -0.009, 0.985)])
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

    /// 套用第四感色層的抑制；在感光層校正之後進行。
    func inhibited(_ bands: [SIMD3<Double>]) -> [SIMD3<Double>] {
        guard !cyanInhibition.isEmpty else { return bands }
        return bands.indices.map { bands[$0] - SIMD3(cyanAmount * cyanInhibition[$0], 0, 0) }
    }
}

/// 顯影前把三層感光量重新分配給染料層的特殊底片。
enum PhotoFilmLayerMapping: Int, Sendable {
    case none, purple, infrared, twoColor, redscale

    init(_ stock: PhotoFilmStock) {
        switch stock {
        case .filmLomoPurple: self = .purple
        case .filmAerochrome: self = .infrared
        case .filmTechnicolorTwoColor: self = .twoColor
        case .filmRedscale: self = .redscale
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
        }
    }

    static let metal = """
            if (mode.w > 3.5f) {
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
