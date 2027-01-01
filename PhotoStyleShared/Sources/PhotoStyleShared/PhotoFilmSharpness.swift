import Foundation
import simd

/// 由原廠 MTF 曲線擬合的乳劑清晰度。小訊號響應為 光學 + edge·(光學亮度 − G(edgeReach))：
/// 光學部分是每層一窄一寬兩個高斯的相加；鄰接效應來自顯影時藥水與溴離子的橫向擴散，使中頻超過 100%。
/// 曲線讀自資料表的向量圖，2.5–80 週期／mm 的 RMS 誤差為 0.007–0.033。
struct PhotoFilmSharpness {
    /// 鄰接效應的強度與擴散距離（µm），三層共用同一份藥水。
    let edge: Double, edgeReach: Double
    /// 紅、綠、藍感光層：窄核的比例、窄核與寬核的標準差（µm）。紅感層在最底層，光散射最多。
    let share: SIMD3<Double>, core: SIMD3<Double>, spread: SIMD3<Double>

    private typealias Layer = (Double, Double, Double)
    private init(_ edge: Double, _ reach: Double, _ red: Layer, _ green: Layer, _ blue: Layer) {
        self.edge = edge; edgeReach = reach
        share = .init(red.0, green.0, blue.0); core = .init(red.1, green.1, blue.1); spread = .init(red.2, green.2, blue.2)
    }
    /// 資料表只有一條目視曲線時，三層相同。
    private init(_ edge: Double, _ reach: Double, _ all: Layer) { self.init(edge, reach, all, all, all) }

    /// 沒有可用資料的片種（SX-70、Technicolor、濕版、紅外線黑白）為 nil，沿用藝術柔化。
    static func measured(_ stock: PhotoFilmStock) -> PhotoFilmSharpness? {
        switch stock {
        case .filmPortra160: return .init(0.350, 20.2, (0.326, 3.45, 9.44), (0.549, 2.34, 10.85), (0.595, 2.24, 6.15))
        case .filmPortra400: return .init(0.259, 29.3, (0.428, 3.09, 9.59), (0.298, 0.50, 5.06), (0.640, 1.99, 8.60))
        case .filmPortra800: return .init(0.350, 30.3, (0.500, 4.55, 16.40), (0.263, 0.50, 5.55), (0.750, 2.41, 20.00))
        case .filmEktar100: return .init(0.303, 33.7, (0.200, 2.69, 7.68), (0.505, 2.60, 6.72), (0.549, 2.10, 11.65))
        case .filmVision50D: return .init(0.350, 17.4, (0.420, 3.89, 9.34), (0.573, 3.45, 10.41), (0.404, 2.54, 13.22))
        case .filmVision250D: return .init(0.189, 16.0, (0.368, 3.14, 9.24), (0.433, 1.54, 7.02), (0.666, 2.37, 6.89))
        case .filmVision200T: return .init(0.350, 16.0, (0.312, 3.09, 8.64), (0.387, 1.60, 6.52), (0.751, 2.69, 8.30))
        // 500T 的圖把紅、藍標示對調；依同系列其餘三款與層序，仍以最模糊的一條為紅。CineStill 是去除抗暈層的 500T。
        case .filmVision500T, .filmCineStill800T: return .init(0.192, 19.9, (0.403, 3.15, 9.88), (0.590, 2.60, 7.60), (0.354, 0.83, 5.23))
        case .filmEktachrome100: return .init(0.000, 29.0, (0.749, 4.85, 20.00), (0.568, 3.00, 8.49), (0.533, 2.20, 6.84))
        case .filmKodachrome64: return .init(0.323, 51.3, (0.427, 3.70, 8.34))
        case .filmVelvia50: return .init(0.323, 44.9, (0.262, 1.10, 6.46))
        case .filmProvia100F: return .init(0.270, 60.0, (0.687, 4.19, 10.79))
        case .filmAstia100F: return .init(0.039, 60.0, (0.480, 2.27, 9.62))
        case .filmAerochrome: return .init(0.214, 60.0, (0.374, 5.37, 18.21))
        case .filmPro400H: return .init(0.149, 60.0, (0.635, 2.49, 9.94))
        case .filmSuperia400: return .init(0.257, 60.0, (0.627, 2.59, 9.50))
        case .filmReala100: return .init(0.209, 60.0, (0.622, 2.64, 7.10))
        case .filmVelvia100: return .init(0.144, 60.0, (0.485, 2.23, 9.37))
        // 原圖是方波的對比轉移函數，已換算為正弦波。
        case .filmEternaVivid160: return .init(0.078, 60.0, (0.465, 3.36, 9.43))
        case .filmSuperia1600: return .init(0.169, 60.0, (0.669, 2.75, 12.75))
        case .filmVerita200D: return .init(0.122, 22.7, (0.359, 3.51, 7.94), (0.392, 2.62, 5.70), (0.572, 3.24, 9.88))
        case .filmEktachrome7239: return .init(0.159, 60.0, (0.506, 5.13, 20.00))
        case .filmEktachrome64T: return .init(0.146, 60.0, (0.559, 3.63, 13.10))
        // 5247 只有一條目視 MTF 曲線。
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint: return .init(0.198, 60.0, (0.541, 2.74, 8.13))
        case .filmEastman5248: return .init(0.274, 16.0, (0.489, 3.25, 9.77), (0.628, 1.99, 7.42), (0.868, 1.76, 4.87))
        case .filmEktachrome100VS: return .init(0.135, 16.0, (0.522, 4.45, 14.32), (0.538, 3.04, 9.28), (0.516, 1.41, 5.92))
        case .filmEktachromeP1600: return .init(0.350, 16.4, (0.449, 4.86, 20.00))
        case .filmUltra100: return .init(0.346, 60.0, (0.200, 2.01, 4.99))
        case .filmPortraitXPS160: return .init(0.118, 60.0, (0.576, 3.65, 9.76))
        case .filmUltra50: return .init(0.202, 60.0, (0.406, 2.83, 6.87))
        case .filmScala200: return .init(0.047, 60.0, (0.495, 3.59, 10.11))
        case .filmVista200: return .init(0.146, 60.0, (0.741, 3.22, 11.04))
        // T-990 在相片上量到每 mm 3.1 線對，沒有鄰接效應；寬度為相片上的實際尺寸。
        // instax 與 669 只公布解析力（10 與 9 線對），和 T-990 的 7～10 線對同級，沿用同一組。
        case .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid600: return .init(0, 60.0, (0.746, 61.0, 196.6))
        // T-667 與 T-55 同樣在相片上量測，到每 mm 4 週期為止；擬合誤差都在 0.01 以內。
        case .filmPolaroid667: return .init(0, 60.0, (0.772, 45.7, 255.8))
        case .filmPolaroid55: return .init(0, 60.0, (0.848, 35.8, 210.9))
        case .filmTriX400: return .init(0.163, 52.5, (0.873, 3.86, 3.86))
        case .filmTMax400: return .init(0.350, 27.7, (0.526, 1.59, 5.92))
        case .filmTMaxP3200: return .init(0.131, 60.0, (0.723, 1.83, 8.11))
        // 沒有 MTF 圖；原廠的低反差解析力為 32 線對，P3200 為 40，光學寬度依此放大 1.25 倍。
        case .filmRecording2475: return .init(0.131, 60.0, (0.723, 2.29, 10.14))
        case .filmDoubleX: return .init(0.283, 60.0, (0.429, 2.68, 8.36))
        case .filmTMax100: return .init(0.161, 41.8, (1.000, 1.74, 3.00))
        // F-13，D-76 10 分鐘。原廠曲線在低頻只到 75～79%，是光線在片基中散開所致，已由紅暈計算；這裡以低頻為 100% 擬合。
        case .filmHighSpeedInfrared: return .init(0.080, 60.0, (0.546, 3.53, 10.69))
        // P-255，Technidol 8 分鐘。
        case .filmTechnicalPan: return .init(0.254, 45.8, (0.256, 0.50, 3.00))
        // 以下沒有公布 MTF，取同級底片的數值。ACROS 的解像力（60／200 線）與 T-MAX 100（63／200 線）相當。
        case .filmAcros100: return measured(.filmTMax100)
        case .filmHP5, .filmSFX200, .filmDelta3200, .filmNeopan1600: return measured(.filmTriX400)
        // 只有「顆粒細、解析力優異」的文字說明。
        case .filmKodalith: return measured(.filmTechnicalPan)
        case .filmFP4, .filmOrtho80, .filmKonicaInfrared750, .filmCommercial, .filmSolarization: return measured(.filmTMax400)
        case .filmGold200, .filmSwitchAzure, .filmLomoPurple, .filmLomoTurquoise, .filmLomoMetropolis, .filmRedscale, .filmPortra400BW: return measured(.filmPortra400)
        case .filmPhoenix200: return measured(.filmPortra800)
        case .filmBleachBypass: return measured(.filmVision500T)
        case .filmCrossProcess: return measured(.filmEktachrome100)
        case .filmInfrared400, .filmKodachrome1940, .filmPolaroidSX70, .filmTechnicolor, .filmTechnicolorTwoColor, .filmCollodion,
             .filmAutochrome, .filmDufaycolor, .filmPaget, .filmCyanotype, .filmAlbumen, .filmPalladium, .filmAgfacolor: return nil
        }
    }

    /// 套用的份量與曲線；關閉或片種沒有資料時為 nil。
    static func active(effects e: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> (amount: Double, sharpness: PhotoFilmSharpness)? {
        let amount = (e.filmSharpness ?? 0) / 100 * (strength.isFinite ? min(1, max(0, strength)) : 0)
        guard amount > 0, let sharpness = stock.flatMap(measured) else { return nil }
        return (amount, sharpness)
    }

    /// 模糊以像素寬度內的積分計算，會額外加寬；傳回積分後變異數恰為 sigma² 的寬度（像素）。
    static func pixelWidth(_ sigma: Double) -> Double {
        func variance(_ width: Double) -> Double {
            let scale = width * 2.0.squareRoot()
            return (1...max(1, Int((4 * width).rounded(.up)))).reduce(0) { sum, offset in
                let k = Double(offset)
                return sum + k * k * (erf((k + 0.5) / scale) - erf((k - 0.5) / scale))
            }
        }
        var low = 0.0, high = sigma + 0.3
        for _ in 0..<30 {
            let middle = (low + high) / 2
            if variance(middle) < sigma * sigma { low = middle } else { high = middle }
        }
        return high
    }

    /// 三層的窄核、寬核與鄰接範圍，換算為影像上的寬度；scale 是每 µm 的像素數。
    func pixelWidths(scale: Double) -> (core: SIMD3<Double>, spread: SIMD3<Double>, edge: Double) {
        func widths(_ v: SIMD3<Double>) -> SIMD3<Double> { .init(Self.pixelWidth(v.x * scale), Self.pixelWidth(v.y * scale), Self.pixelWidth(v.z * scale)) }
        return (widths(core), widths(spread), Self.pixelWidth(edgeReach * scale))
    }

    /// 亮度與周圍平均的比值取 edge 次方。以比例計算如同作用在密度上，高反差邊緣不會被扣成負值。
    static let edgeBody = """
        float level = max(dot(optical,vec3(0.2126,0.7152,0.0722)),0.0)+0.0001;
        float ratio = clamp(level/(max(around,0.0)+0.0001),0.2,5.0);
        return vec4(mix(image.rgb,optical*pow(ratio,edge),amount),image.a);
    """
}
