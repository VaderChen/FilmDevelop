import Foundation
import simd

/// Original artistic profiles, NOT manufacturer measurements or CIE observer
/// data. Stocks listed in PhotoFilmSensitivityData use spectral sensitivities read
/// from published charts; their curves and dyes remain artistic. The fixed 13-band visible-light model cannot recover infrared or the
/// original spectrum from RGB. All construction/calibration uses Double.
/// Runtime projection uses these constants as Metal float, without an 8-bit LUT.
struct PhotoFilmSpectralProfile: Sendable {
    static let wavelengths = stride(from: 400.0, through: 700.0, by: 25).map { $0 }
    static let provenance = "Original artistic 13-band approximation; not measured film, CIE, or infrared data."
    static let all = PhotoFilmStock.allCases.map { Self(stock: $0) }

    let stock: PhotoFilmStock
    var reversal = false
    /// 加色法：每個微小濾色片各自調節透光量，三色的光再相加；染料表改存各波段三種濾色片的比例。
    var additive = false
    var monochrome: Bool { stock.isMonochrome }
    var toe = -7.0
    var shoulder = 4.5
    var bend = 1.1
    var maxDensity = 3.0
    /// 各感光層自己的特性曲線（起點、終點、彎曲、最大密度），以各層的中灰為 0 級；沒有時三層共用上面的曲線。
    /// 即影即有的三層最大密度與斜率差很多，黑色與亮部的色調由此而來。共用曲線取最大密度最高的一層。
    var layerCurves: [SIMD4<Double>]?
    var printSlope = 1.0
    var printMaxDensity = 2.6
    var retainedSilver = 0.0
    /// 掃描完成後的藝術性彩度意圖；避免染料分離校正將片種特色一起中和。
    /// 由原有染料頻寬設定推導，並非量測得到的物理彩度。
    var scannerChroma = 1.0
    var layerGain = SIMD3<Double>(repeating: 1)
    var layerEV = SIMD3<Double>(repeating: 0)
    /// 由原廠特性曲線圖擬合的 toe、shoulder、bend、maxDensity；layerCalibration 在上方的藝術曲線與它之間內插。
    var measuredCurve: SIMD4<Double>?
    /// 掃描與印相時扣除片基的比例；原廠曲線的趾部較高，不扣除會讓黑色浮起。
    var baseSubtraction = 0.0
    /// 過曝到飽和的負片沖印時再提亮的密度，見 PhotoFilmShootingExposure。
    var printLift = 0.0
    /// 增感／減感時，掃描器與相紙仍依正常沖洗的斜率設定；nil 為正常沖洗。
    var normalSlope: Double?
    var sensitivity: [SIMD3<Double>] = []
    /// 套用感光層校正後的感度；layerCalibration 在兩者之間內插，未使用時只讀 sensitivity。
    var calibratedSensitivity: [SIMD3<Double>] = []
    var negativeDyes: [SIMD3<Double>] = []
    /// 感光層校正時使用的染料；沒有原廠光譜的片種與 negativeDyes 相同。
    var calibratedDyes: [SIMD3<Double>] = []
    /// 放大成 Ilfochrome 相片時使用的染料比例，只有彩色幻燈片有資料。
    var enlargingDyes: [SIMD3<Double>] = []
    /// 校正後紅感層的提升量，見 PhotoFilmSensitivityData.redLift。
    var redLift = 0.0
    /// 校正後紅感層在葉綠上的減量，見 PhotoFilmSensitivityData.leafCut。
    var leafCut = 0.0
    /// 校正後紅、藍感層在膚色上的修正量，見 PhotoFilmSensitivityData.skinLift。
    var skinLift = SIMD2<Double>()
    /// 顯影前把三層感光量重新分配給染料層的方式。
    var layerMapping = PhotoFilmLayerMapping.none
    var printSensitivity: [SIMD3<Double>] = []
    var printDyes: [SIMD3<Double>] = []
    /// 原廠相紙的特性曲線；nil 為藝術相紙。
    var printCurve: PhotoFilmPrintMaterial.Curve?
    /// 拷貝片紅、藍感光層的曝光換算，見 PhotoFilmPrintMaterial.layers。
    var printLayers: SIMD4<Double>?
    var baseDensity: [Double] = []

    /// A partition of unity supplies a nonnegative radiance shape. Its amplitude
    /// is scene-linear RGB, so values above 1 remain above 1 before development.
    /// This is a declared synthetic RGB spectral basis, not a recovered spectrum.
    static let inputBasis: [SIMD3<Double>] = wavelengths.map { lambda in
        let v = SIMD3<Double>(gaussian(lambda, 620, 45), gaussian(lambda, 540, 32), gaussian(lambda, 450, 32))
        return v / (v.x + v.y + v.z)
    }

    /// Independent broad virtual scanner channels. Calibrating against the input
    /// basis gives exact linear RGB round-trip for that basis; it does not claim
    /// calibrated CIE colorimetry for arbitrary spectra.
    static let scanner: [SIMD3<Double>] = normalizeChannels(wavelengths.map { lambda in
        SIMD3<Double>(gaussian(lambda, 610, 38), gaussian(lambda, 545, 30), gaussian(lambda, 455, 28))
    })
    static let scannerToRGB: simd_double3x3 = {
        var response = simd_double3x3(columns: (.zero, .zero, .zero))
        for index in wavelengths.indices {
            let s = scanner[index], b = inputBasis[index]
            response.columns.0 += s * b.x
            response.columns.1 += s * b.y
            response.columns.2 += s * b.z
        }
        return response.inverse
    }()

    init(stock: PhotoFilmStock) {
        self.stock = stock
        var sensitivityWidth = 1.0
        var dyeWidth = 1.0
        var dyeShift = 0.0
        var greenCenter = 540.0
        var monoWeights = SIMD3<Double>(0.28, 0.61, 0.11)
        switch stock {
        case .filmPortra160:
            printSlope = 0.86; bend = 0.95; dyeWidth = 1.10
            layerEV = .init(0.04, 0, -0.04)
        case .filmPortra400:
            printSlope = 0.95; toe = -7.4; shoulder = 4.8; dyeWidth = 1.03
            layerEV = .init(0.07, 0.015, -0.05)
        case .filmPortra800:
            printSlope = 0.92; toe = -7.8; shoulder = 4.7; bend = 0.82
            dyeWidth = 1.12; layerEV = .init(0.12, 0.025, -0.09)
        case .filmEktar100:
            printSlope = 1.15; toe = -6.8; shoulder = 4.2; bend = 1.4
            dyeWidth = 0.90; sensitivityWidth = 0.90; layerGain = .init(1.04, 1, 1.025)
        case .filmVision50D:
            toe = -8.2; shoulder = 5.6; printSlope = 1.08; dyeWidth = 0.98
        case .filmVision250D:
            toe = -8; shoulder = 5.3; printSlope = 1.04; bend = 1.0
            layerEV = .init(0.025, 0.015, -0.015); layerGain = .init(1.01, 1, 0.98)
        case .filmVision200T:
            toe = -8; shoulder = 5.4; printSlope = 1.08; bend = 1.08
            dyeShift = 2
        case .filmVision500T:
            toe = -8.4; shoulder = 5.6; printSlope = 1.11; bend = 0.9
            layerGain = .init(0.98, 1, 1.02); dyeShift = 4
        case .filmEktachrome100:
            reversal = true; toe = -6.8; shoulder = 3.4; maxDensity = 3.5; bend = 1.2
            layerGain = .init(1, 1.01, 1.015); dyeWidth = 0.96
        case .filmVelvia50:
            reversal = true; toe = -5.7; shoulder = 2.8; maxDensity = 3.8; bend = 1.5
            sensitivityWidth = 0.86; dyeWidth = 0.88; layerGain = .init(1.015, 1.055, 1.02)
        case .filmProvia100F:
            reversal = true; toe = -7.4; shoulder = 3.8; maxDensity = 3.3; dyeWidth = 1.04
        case .filmHP5:
            toe = -7.6; shoulder = 4.8; printSlope = 1.05; bend = 1.15
        case .filmFP4:
            toe = -7; shoulder = 4.3; printSlope = 0.94; bend = 1.05
            monoWeights = .init(0.25, 0.63, 0.12)
        case .filmOrtho80:
            toe = -6.8; shoulder = 3.9; printSlope = 1.07; bend = 1.25
            monoWeights = .init(0, 0.67, 0.33)
        case .filmSFX200:
            toe = -7.2; shoulder = 4.3; printSlope = 1.08; monoWeights = .init(0.46, 0.51, 0.03)
        case .filmInfrared400:
            toe = -6.7; shoulder = 4.2; printSlope = 1.18; bend = 1.3
            monoWeights = .init(0.20, 0.79, 0.01)
        case .filmBleachBypass:
            toe = -7.5; shoulder = 4.8; printSlope = 1.14; retainedSilver = 0.38; dyeWidth = 1.12
        case .filmCrossProcess:
            toe = -6.2; shoulder = 3.6; printSlope = 1.12; bend = 1.3
            layerGain = .init(1.13, 0.88, 1.22); layerEV = .init(0.10, 0.16, -0.18); dyeShift = -4
        case .filmGold200:
            toe = -6.5; shoulder = 4.1; printSlope = 1.08; bend = 1.25
            dyeWidth = 0.95; layerEV = .init(0.40, 0.10, -0.33)
            layerGain = .init(1.035, 1, 0.975)
        case .filmCineStill800T:
            toe = -8.3; shoulder = 5.3; printSlope = 1.19; bend = 0.9
            // 輸入已經白平衡；不把日光下未校正的鎢絲片冷偏固定烙進每張照片。
            dyeShift = 4
            layerGain = .init(0.97, 1, 1.04)
        case .filmPolaroidSX70:
            toe = -6.6; shoulder = 3.6; printSlope = 0.74; printMaxDensity = 1.68
            bend = 0.85; dyeWidth = 1.35; sensitivityWidth = 1.18
            layerEV = .init(0.32, -0.08, -0.28); layerGain = .init(0.94, 0.89, 1.03)
        case .filmDelta3200:
            toe = -8.8; shoulder = 5.2; printSlope = 0.78; printMaxDensity = 2.2
            bend = 0.75; monoWeights = .init(0.30, 0.59, 0.11)
        case .filmLomoPurple, .filmLomoTurquoise, .filmLomoMetropolis, .filmSwitchAzure:
            toe = -6.8; shoulder = 4.1; printSlope = 1.10; bend = 1.2
            dyeWidth = 0.90; sensitivityWidth = 0.95
        case .filmKodachrome64, .filmKodachrome1940: dyeWidth = 0.92
        case .filmAerochrome: dyeWidth = 0.90
        case .filmAstia100F: dyeWidth = 1.08
        case .filmTechnicolor:
            // 綠記錄經綠色濾鏡拍攝，中心比一般彩色底片的綠感層短。
            dyeWidth = 0.84; sensitivityWidth = 0.82; greenCenter = 533
        case .filmTechnicolorTwoColor: dyeWidth = 0.95; sensitivityWidth = 0.90
        case .filmCollodion: monoWeights = .init(0.005, 0.03, 0.965)
        case .filmRedscale: break
        case .filmPro400H, .filmSuperia400, .filmPhoenix200, .filmTriX400, .filmAcros100,
             .filmReala100, .filmDoubleX, .filmTMax400, .filmVelvia100, .filmEternaVivid160,
             .filmSuperia1600, .filmTMax100, .filmVerita200D, .filmUltra100, .filmPortraitXPS160, .filmUltra50, .filmScala200,
             .filmVista200, .filmTechnicalPan, .filmCyanotype, .filmAlbumen, .filmPalladium, .filmAgfacolor, .filmHighSpeedInfrared, .filmEktachrome64T,
             .filmEastman5247, .filmPrint1970, .filmEastmanPrint, .filmEastman5248, .filmEktachrome100VS, .filmPortra400BW, .filmTMaxP3200,
             .filmEktachromeP1600, .filmPolaroid667, .filmPolaroid55,
             .filmRecording2475, .filmKonicaInfrared750, .filmNeopan1600, .filmKodalith, .filmSolarization:
            break
        case .filmCommercial: monoWeights = .init(0, 0.03, 0.97)
        case .filmEktachrome7239: dyeWidth = 1.06
        // 只在不使用原廠感光資料時採用；平時的染料見 PhotoFilmDyeData。
        case .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid600: dyeWidth = 1.2
        case .filmAutochrome, .filmDufaycolor, .filmPaget: additive = true
        }
        scannerChroma = 1 / (dyeWidth * dyeWidth)
        // Kodak 2018 原廠比較圖：Portra 160 < 400 < 800 < Ektar 彩度。
        // 染料頻寬的倒平方是藝術近似，不能當成片種彩度量測；800 單獨校正
        // 掃描輸出意圖，保留原染料、階調與膚色設定。1.04 是定性調整而非實測值。
        if stock == .filmPortra800 { scannerChroma = 1.04 }

        // Expand each film's existing artistic signature around neutral.
        // This profile is exclusive to film stocks: camera simulations and original
        // rendering never enter it. Preserve ordering, neutral anchors and scanner
        // calibration; no additional image pass or change to user exposure.
        // Keep low-contrast paper whites and calibrated monochrome filter response.
        if !stock.isMonochrome && printSlope >= 0.8 {
            printSlope = 1 + (printSlope - 1) * 1.5
        }
        scannerChroma = pow(scannerChroma, 1.5)
        layerEV *= 1.35
        layerGain = SIMD3<Double>(repeating: 1) + (layerGain - SIMD3<Double>(repeating: 1)) * 1.25

        // Per-stock artistic curation replaces generic amplification for these stocks.
        // Manufacturer descriptions guide qualitative direction, not these coefficients.
        // The four already-distinct looks intentionally retain the preceding parameters.
        switch stock {
        case .filmPortra160:
            printSlope = 0.82; scannerChroma = 0.76
            layerEV = .init(0.10, 0.03, -0.08); layerGain = .init(0.98, 1, 1.02)
        case .filmPortra400:
            printSlope = 0.98; scannerChroma = 0.98
            layerEV = .init(0.20, 0.06, -0.13); layerGain = .init(0.98, 1, 1.04)
        case .filmPortra800:
            printSlope = 1.12; scannerChroma = 1.18
            layerEV = .init(0.30, 0.07, -0.20); layerGain = .init(1.04, 1, 0.97)
        case .filmEktar100:
            printSlope = 1.28; scannerChroma = 1.38
            layerEV = .zero; layerGain = .init(1.05, 1, 1.035)
        case .filmVision50D:
            printSlope = 1.15; scannerChroma = 1.10
            layerEV = .zero; layerGain = .init(1.02, 1.02, 0.98)
        case .filmVision250D:
            printSlope = 0.96; scannerChroma = 0.96
            layerEV = .init(0.045, 0.025, -0.02); layerGain = .init(1, 1.02, 0.98)
        case .filmVision200T:
            printSlope = 1.04; scannerChroma = 1.04
            layerEV = .init(-0.04, 0, 0.045); layerGain = .init(1.03, 1, 0.97)
        case .filmVision500T:
            printSlope = 0.84; scannerChroma = 0.88
            layerEV = .init(-0.10, 0.015, 0.08); layerGain = .init(0.94, 1, 1.06)
        case .filmEktachrome100:
            toe = -8; shoulder = 4; bend = 1; maxDensity = 3.3
            layerGain = .init(repeating: 1)
        case .filmVelvia50:
            toe = -5.4; shoulder = 2.5; bend = 1.55
            layerGain = .init(1.02, 1.07, 1.01)
        case .filmProvia100F:
            layerGain = .init(1.01, 1, 0.99)
        case .filmHP5:
            printSlope = 1.18
        case .filmFP4:
            printSlope = 0.92; monoWeights = .init(0.23, 0.65, 0.12)
        case .filmOrtho80:
            printSlope = 1.00
        case .filmSFX200:
            printSlope = 1.10; monoWeights = .init(0.56, 0.43, 0.01)
        case .filmInfrared400:
            printSlope = 1.24; monoWeights = .init(0.10, 0.895, 0.005)
        case .filmBleachBypass:
            retainedSilver = 0.55
        case .filmLomoPurple:
            printSlope = 1.25; scannerChroma = 1.42
        case .filmLomoTurquoise: // 係數來源見 PhotoFilmSensitivityData.layerMixture
            printSlope = 1.25; scannerChroma = 1.52
            layerEV = .init(0.025, 0.07, -0.095); layerGain = .init(1.05, 0.96, 0.99)
        case .filmLomoMetropolis: printSlope = 1.45; scannerChroma = 0.96
        // 實拍的亮部偏粉紅、暗部偏青：成紅層的反差較高。
        case .filmSwitchAzure:
            printSlope = 1.25; scannerChroma = 1.71
            layerEV = .init(0.010, -0.031, 0.021); layerGain = .init(1.155, 0.916, 0.929)
        case .filmDelta3200:
            // Preserve its intentionally soft curve; stock-specific coarse grain
            // already differentiates it from HP5/FP4 without sacrificing white.
            break
        case .filmKodachrome64:
            // 曲線由 Kodak E-55 的特性曲線圖擬合，方法同下方的 measuredCurve。
            reversal = true; toe = -4.29; shoulder = 1.40; bend = 1.21; maxDensity = 3.43
        case .filmKodachrome1940:
            // 曲線沿用 Kodachrome 64；三層的偏移與反差使暗部偏暖褐、亮部維持中性，來源見 PhotoFilmSensitivityData.layerMixture。
            reversal = true; toe = -4.29; shoulder = 1.40; bend = 1.21; maxDensity = 3.43
            layerEV = .init(0.188, -0.016, -0.172); layerGain = .init(1.073, 1.141, 1.225)
        case .filmAstia100F:
            // 曲線由 Fujifilm AF3-149E 的特性曲線圖擬合。
            reversal = true; toe = -3.34; shoulder = 0.92; bend = 0.92; maxDensity = 3.37
        case .filmTechnicolor:
            // 三條分色負片沒有層間效應；染料純淨，另疊上由綠記錄印出的淡黑白影像。
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 1.28; printMaxDensity = 2.9
            scannerChroma = 1.85; retainedSilver = 0.06
        case .filmTechnicolorTwoColor:
            toe = -6.4; shoulder = 4.2; bend = 1.15; printSlope = 1.20; scannerChroma = 1.80
        case .filmRedscale:
            toe = -6.2; shoulder = 3.8; bend = 1.2; printSlope = 1.10; scannerChroma = 1.10
        case .filmCollodion:
            toe = -4.6; shoulder = 3.4; bend = 1.1; printSlope = 1.36; printMaxDensity = 2.2
        case .filmPro400H:
            toe = -8.2; shoulder = 5.4; bend = 0.85; printSlope = 0.86; scannerChroma = 0.92
            layerEV = .init(-0.05, 0.05, 0.05); layerGain = .init(1.05, 1, 0.99)
        case .filmSuperia400:
            toe = -6.9; shoulder = 4.4; bend = 1.15; printSlope = 1.14; scannerChroma = 1.16
            layerEV = .init(-0.05, 0.07, -0.05); layerGain = .init(1.07, 1, 1.03)
        // 兩款黑白片的三層權重由原廠光譜感度圖求得：以 24 色卡的真實曝光為目標，平均誤差約 0.05～0.07 級。
        case .filmTriX400:
            toe = -7.0; shoulder = 4.4; bend = 1.2; printSlope = 1.34
            monoWeights = .init(0.19, 0.31, 0.50)
        case .filmAcros100:
            toe = -8.0; shoulder = 7.0; bend = 1.5; printSlope = 1.06
            monoWeights = .init(0.24, 0.33, 0.43)
        case .filmPhoenix200:
            toe = -3.8; shoulder = 2.8; bend = 1.4; maxDensity = 2.1; printSlope = 1.80; scannerChroma = 1.28
            layerEV = .init(0.06, 0, -0.06); layerGain = .init(1.10, 1, 0.94)
        case .filmReala100:
            toe = -7.0; shoulder = 4.7; bend = 0.95; printSlope = 0.98; scannerChroma = 1.02
            layerEV = .zero; layerGain = .init(repeating: 1)
        case .filmDoubleX:
            toe = -7.2; shoulder = 4.9; bend = 1.2; printSlope = 1.24
            monoWeights = .init(0.08, 0.42, 0.50)
        case .filmTMax400:
            toe = -7.3; shoulder = 5.0; bend = 1.05; printSlope = 1.12
            monoWeights = .init(0.02, 0.64, 0.34)
        case .filmVelvia100:
            reversal = true; toe = -5.3; shoulder = 2.4; bend = 1.5; maxDensity = 3.6; dyeWidth = 0.88
        case .filmEternaVivid160:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 0.88; scannerChroma = 1.16
        case .filmSuperia1600:
            toe = -6.6; shoulder = 4.3; bend = 1.2; printSlope = 1.20; scannerChroma = 1.10
        case .filmTMax100:
            toe = -7.4; shoulder = 5.2; bend = 1.1; printSlope = 1.16
            monoWeights = .init(0.04, 0.46, 0.50)
        case .filmTMaxP3200:
            toe = -7.0; shoulder = 4.6; bend = 1.2; printSlope = 1.30
            monoWeights = .init(0.02, 0.52, 0.46)
        case .filmNeopan1600:
            toe = -6.6; shoulder = 4.2; bend = 1.2; printSlope = 1.55
            monoWeights = .init(0.14, 0.38, 0.48)
        // 掃描的中灰斜率同樣取負片斜率的 1.75 倍；Kodalith 因此只剩約兩級的中間調。
        case .filmKodalith:
            toe = -6.6; shoulder = 4.2; bend = 1.2; printSlope = 3.47
            monoWeights = .init(0, 0.67, 0.33)
        case .filmCommercial:
            toe = -6.6; shoulder = 4.2; bend = 1.2; printSlope = 1.54
        // 顯影中途曝光的底片習慣印在 3～4 號硬調相紙上：負片斜率 0.79 的標準掃描反差 1.39，再乘 1.4。
        case .filmSolarization:
            toe = -7; shoulder = 4.3; bend = 1.05; printSlope = 1.95
            monoWeights = .init(0.23, 0.65, 0.12)
        case .filmTechnicalPan:
            toe = -7.3; shoulder = 4.8; bend = 1.15; printSlope = 1.20
            monoWeights = .init(0.38, 0.28, 0.34)
        case .filmRecording2475:
            // 印相反差依負片斜率 0.87 決定，掃描與印在專業相紙的中灰斜率相同。
            toe = -6.6; shoulder = 4.2; bend = 1.2; printSlope = 1.55
            monoWeights = .init(0.28, 0.30, 0.42)
        case .filmKonicaInfrared750:
            // 負片斜率 1.57，是一般黑白片的 2.4 倍，直接印在標準相紙會只剩黑白；取配合軟調相紙的成品反差（設計值），仍高於 HIE。
            toe = -6.2; shoulder = 4.0; bend = 1.2; printSlope = 1.98
            monoWeights = .init(0.17, 0.03, 0.80)
        // 負片斜率 0.85，比一般黑白片高約三分之一；印相反差取 HP5 與 Tri-X 的高端。
        case .filmHighSpeedInfrared:
            toe = -6.4; shoulder = 4.7; bend = 1.1; printSlope = 1.30
            monoWeights = .init(0.21, 0.07, 0.72)
        // 印相反差依負片斜率換算：0.44 × gamma ÷ 每級密度，與 VISION3 的平均一致。
        case .filmVerita200D:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 0.95; scannerChroma = 1.24
            // 設計值：原廠說明「膚色溫暖、飽和度較高、黑色扎實」，沒有公布可換算的數字。
            layerEV = .init(0.05, 0.01, -0.04)
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 0.97; scannerChroma = 1.12
        case .filmEastman5248:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 0.96; scannerChroma = 1.04
        // 負片斜率 0.603 與 ACROS、T-MAX 100（0.605、0.601）相同，掃描反差取相同的中灰斜率；三層權重同樣由光譜感度求得。
        case .filmPortra400BW:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 1.15
            monoWeights = .init(0.12, 0.74, 0.14)
        case .filmUltra100:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 1.04; scannerChroma = 1.36
        // 掃描的中灰斜率取負片斜率的 1.6 倍（與其他負片一致）；彩度依原廠的分級「低」與「極高」，為設計值。
        case .filmPortraitXPS160:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 1.18; scannerChroma = 0.85
        case .filmUltra50:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 1.15; scannerChroma = 1.36
        // 兩款反轉片直接採用原廠曲線：Kodak H-1-5239 三層平均；Agfa F-PF-D4 的標準沖洗。
        case .filmEktachrome7239:
            reversal = true; toe = -3.01; shoulder = 0.10; bend = 0.83; maxDensity = 3.04
        // Kodak E-130 三層平均；加權誤差為密度 0.019。
        case .filmEktachrome64T:
            reversal = true; toe = -3.37; shoulder = 0.40; bend = 0.94; maxDensity = 3.08
        // Kodak E-163 三層平均；加權誤差為密度 0.044，主要在亮部尾端。
        case .filmEktachrome100VS:
            reversal = true; toe = -3.23; shoulder = 0.27; bend = 0.94; maxDensity = 3.29
        // Kodak E-147 三層平均（EI 1600，增感兩級）；中灰落在 14.5／1600，加權誤差為密度 0.011。
        case .filmEktachromeP1600:
            reversal = true; toe = -1.95; shoulder = 0.33; bend = 1.42; maxDensity = 2.68
        case .filmScala200:
            reversal = true; toe = -2.74; shoulder = 0.54; bend = 1.27; maxDensity = 2.95
            monoWeights = .init(0.02, 0.56, 0.42)
        case .filmVista200:
            toe = -6.6; shoulder = 4.4; bend = 1.2; printSlope = 1.14; scannerChroma = 1.20
        // 沒有公布的特性曲線；形狀取黑白幻燈片 Scala，最大密度與斜率為設計值。乾版的乳劑薄，黑色較淺。
        case .filmAutochrome:
            reversal = true; toe = -2.9; shoulder = 0.7; bend = 1.2; maxDensity = 2.4
        case .filmDufaycolor:
            reversal = true; toe = -2.9; shoulder = 0.75; bend = 1.2; maxDensity = 2.8
        // 最大密度使最暗處落在 L* 7～8，與存世原作的 1% 分位相同；中間調的斜率與 Autochrome 相同。
        case .filmPaget:
            reversal = true; toe = -2.5; shoulder = 0.6; bend = 1.2; maxDensity = 2.05
        // 即影即有：扣除白底後，以實測染料把儀器讀到的反射密度反算成各層的染料量，再逐層擬合；加權誤差為 0.003～0.015。
        // 擬合強制通過中灰（染料量 0.745），否則引擎把中灰平移成中性時，偏差會留在亮部成為多餘的偏色。
        // Polaroid T-990（21°C）、Fujifilm AF3-077E（25°C）、Polaroid T-88（21°C）。
        case .filmPolaroidSpectra:
            reversal = true; toe = -1.575; shoulder = 0.868; bend = 1.778; maxDensity = 1.904
            layerCurves = [.init(-1.322, 0.880, 2.164, 1.757), .init(-1.575, 0.868, 1.778, 1.904), .init(-0.390, 0.110, 1.605, 1.675)]
            layerGain = .init(repeating: 1)
        // Polaroid T-779（600 系列，21°C），向量圖描點，以 Spectra 的染料反算；加權誤差 0.007～0.012。暗部偏藍（b* −8）、亮部偏黃綠（+6），黑色比 Spectra 深。
        case .filmPolaroid600:
            reversal = true; toe = -1.123; shoulder = 0.090; bend = 1.544; maxDensity = 2.325 // 紅層最深
            layerCurves = [.init(-1.123, 0.090, 1.544, 2.325), .init(-1.407, 0.651, 2.083, 2.074), .init(-0.504, -0.004, 1.446, 1.798)]
            layerGain = .init(repeating: 1)
        case .filmInstax:
            reversal = true; toe = -1.546; shoulder = 0.438; bend = 1.506; maxDensity = 2.288
            layerCurves = [.init(-1.277, 0.387, 1.478, 2.108), .init(-1.546, 0.438, 1.506, 2.288), .init(-1.051, 0.342, 1.523, 1.988)]
        case .filmPolaroid669:
            reversal = true; toe = -0.894; shoulder = -0.394; bend = 0.939; maxDensity = 2.157
            layerCurves = [.init(-0.304, 0.196, 1.054, 1.551), .init(-0.894, -0.394, 0.939, 2.157), .init(-2.268, 2.205, 1.134, 1.546)]
        // 黑白撕拉片的相片，扣除白底 0.10 與 0.08。T-667 取 21°C、45 秒的曲線：1/4～3/4 斜率 1.58，原廠標示 1.55；加權誤差為密度 0.009。
        // 同一份資料的溫度圖在 21°C 的斜率為 2.1，與標示不符，只用來求溫度的影響。T-55 為 21°C 的正像，斜率 1.25（標示 1.35），誤差 0.013。
        case .filmPolaroid667:
            reversal = true; toe = -0.334; shoulder = 0.166; bend = 1.29; maxDensity = 1.584
            monoWeights = .init(0.18, 0.32, 0.50)
        case .filmPolaroid55:
            reversal = true; toe = -2.547; shoulder = 1.827; bend = 1.473; maxDensity = 1.791
            monoWeights = .init(0.02, 0.56, 0.42)
        // 藍曬：FP4 PLUS 底片（ID-11，G 0.62）接觸印在明膠上膠紙的 Herschel 配方上（Ware，Cyanomicon，圖 9.1，扣除紙白 0.06）。
        // 印相曝光取透明片基剛好印到最深（log H −0.30）的時間，是傳統的定時方法；中灰的紅色反射密度為 0.74（L* 約 64）。
        // 三條曲線的意義見 PhotoFilmDyeData；中灰的合計量固定，與其他正片相同。
        case .filmCyanotype:
            reversal = true; toe = -1.767; shoulder = -0.319; bend = 1.046; maxDensity = 2.865
            layerCurves = [.init(-1.543, 1.588, 1.947, 1.471), .init(-1.767, -0.319, 1.046, 2.865), .init(0.300, 3.212, 0.660, 0.997)]
        // 蛋白相紙：濕版負片接觸印相。相紙曲線取自 Reilly 等（IIC 1982，圖 1，扣除紙白 0.16），跨 3 個 log 單位，亮部反差很低。
        // 負片沒有公布曲線，取直線；密度範圍依 Reilly 專書第 7 章「約等於相紙的刻度長度，實務上略短」，斜率為 1.18，
        // 使景物的 160:1 用滿相紙，全白的景物落在相紙剛有影調處（log H 0.45）。負片斜率與曝光位置為設計值。
        // 第三條是固定的泛黃底色，不隨曝光改變。
        case .filmAlbumen:
            reversal = true; toe = -4.45; shoulder = 0.768; bend = 1.051; maxDensity = 3.5
            layerCurves = [.init(-4.45, 0.768, 1.051, 3.5), .init(-5.469, 2.789, 4, 2.206), .init(-1, 1, 1, 0.01)]
        // 鈀金印相：FP4 PLUS 底片接觸印相。相紙依 Ware（Journal of Photographic Science 34，1986，表 4，鈀金、相對濕度 55%）：
        // 最大斜率 0.66、由紙白以上 0.04 到最深的九成共 1.9 個 log H，最大密度取文中 1.3～1.4 的中間值。
        // 負片的密度範圍依該文 5.6 節配合相紙：透明片基印到最深的九成、全白的景物剛有影調，得反差 1.04；沒有另外調整的參數。
        // 前兩條相加為影像的金屬，第三條是固定的紙色。
        case .filmPalladium:
            reversal = true; toe = -3.745; shoulder = 1.705; bend = 1.487; maxDensity = 2.316
            layerCurves = [.init(-3.745, 1.705, 1.487, 2.316), .init(0.5, 1.859, 2.548, 0.8), .init(-1, 1, 1, 0.01)]
        // Agfacolor：負片曲線接上電影正片曲線（Behrendt 與 Köllner，1950，圖 1、9）。橫軸沒有刻度，依同廠其他圖面以密度軸
        // 相同的比例判讀，得負片斜率 0.62、正片 1.88；Meyer 與 Roth（1956）有刻度的正片曲線為 1.69 與 1.75，相差約一成。
        // 中灰落在負片趾部以上 1.4 個 log 單位，使暗部仍在直線段，符合原文對正確曝光的說明。
        case .filmAgfacolor:
            reversal = true; toe = -3.75; shoulder = 2.59; bend = 2.95; maxDensity = 2.21
        case .filmAerochrome:
            reversal = true; toe = -4.2; shoulder = 1.5; bend = 1.4; maxDensity = 3.4
        case .filmCrossProcess, .filmGold200, .filmCineStill800T, .filmPolaroidSX70:
            break
        }
        // 原廠圖以中灰對齊後擬合，越亮的部分權重越高；加權誤差為密度 0.02～0.035。
        // Velvia 50：Fujifilm AF3-0221E2；Provia 100F：Fujifilm AF3-036E；Ektachrome E100：Kodak E-4000；Velvia 100：Fujifilm AF3-202E。
        switch stock {
        case .filmVelvia50: measuredCurve = .init(-3.84, 0.62, 1.02, 3.77)
        case .filmVelvia100: measuredCurve = .init(-3.35, 0.39, 1.16, 3.51)
        case .filmProvia100F: measuredCurve = .init(-4.23, 1.48, 1.37, 3.37)
        case .filmEktachrome100: measuredCurve = .init(-3.87, 0.74, 0.98, 3.66)
        // 負片擬合綠記錄，中灰取圖上標示的 Log H Ref 或 14.5／ISO；密度依原本的中灰斜率換算，
        // 因此中間調與相紙反差不變，只改變趾部與肩部。擬合誤差為密度 0.003～0.017。
        // Kodak E-4051、E-4050、E-4040、E-4046、E-7022；Fujifilm 013AR0328A 與 2005 年資料指南。
        case .filmPortra160: measuredCurve = .init(-4.19, 6.62, 2.77, 2.78)
        case .filmPortra400: measuredCurve = .init(-4.27, 7.25, 2.76, 2.82)
        case .filmPortra800: measuredCurve = .init(-4.27, 6.53, 2.27, 2.53)
        case .filmEktar100: measuredCurve = .init(-4.26, 5.86, 2.45, 2.75)
        case .filmGold200: measuredCurve = .init(-4.18, 5.17, 1.58, 2.64)
        case .filmPro400H: measuredCurve = .init(-3.26, 6.90, 1.91, 2.22)
        case .filmSuperia400: measuredCurve = .init(-4.63, 10.81, 1.13, 4.09)
        case .filmSuperia1600: measuredCurve = .init(-3.32, 12.00, 1.49, 4.22)
        // Fujifilm KB-0701E；圖上的相機級數 0 即 18% 灰。
        case .filmEternaVivid160: measuredCurve = .init(-3.91, 6.83, 2.23, 2.91)
        // Kodak H-1-5206；相機級數 0 即 18% 灰。亮部 +5 級起收緊，比 VISION3 早。
        case .filmVerita200D: measuredCurve = .init(-5.85, 5.22, 2.05, 3.00)
        // Kodak TI0835 與 H-1-7248。5247 的圖只到中灰以上 3.7 級，三層在這裡仍是直線，肩部取 5 級；擬合誤差為密度 0.006 與 0.002。
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint: measuredCurve = .init(-4.12, 5.00, 2.25, 2.47)
        case .filmEastman5248: measuredCurve = .init(-4.55, 3.69, 2.66, 2.24)
        // Kodak F-4012；擬合誤差為密度 0.007。
        case .filmPortra400BW: measuredCurve = .init(-4.03, 6.12, 1.55, 2.78)
        case .filmUltra100: measuredCurve = .init(-4.83, 5.27, 1.50, 2.74)
        case .filmPortraitXPS160: measuredCurve = .init(-4.13, 5.32, 1.10, 2.60)
        case .filmUltra50: measuredCurve = .init(-5.48, 4.41, 1.10, 2.71)
        case .filmVista200: measuredCurve = .init(-4.51, 5.04, 1.16, 2.61)
        // 中灰取原廠公布的 18% 灰卡紅濾鏡濃度 1.02～1.20 的中點，落在 log H −1.03。
        case .filmReala100: measuredCurve = .init(-4.55, 7.10, 0.82, 3.07)
        // HARMAN 沒有標示中灰位置，以 ISO 感度點推算；寬容度明顯較窄，亮部很快到頂。
        case .filmPhoenix200: measuredCurve = .init(-2.80, 0.99, 1.28, 1.56)
        // 沒有公布特性曲線；寬容度約 5～6 級取自公開評測，斜率 0.70 為設計值。
        case .filmSwitchAzure: measuredCurve = .init(-3.1, 2.4, 1.3, 1.23)
        // Kodak VISION3 5203、5207、5213、5219 的感光特性圖；圖上的相機級數 0 即 18% 灰。
        case .filmVision50D: measuredCurve = .init(-5.20, 6.82, 1.79, 2.61)
        case .filmVision250D: measuredCurve = .init(-4.85, 6.88, 1.27, 2.64)
        case .filmVision200T: measuredCurve = .init(-4.63, 6.84, 1.69, 2.56)
        case .filmVision500T: measuredCurve = .init(-5.10, 7.14, 1.25, 2.61)
        // 500T 以 EI 800 曝光，整條曲線相對中灰平移 0.68 級。
        case .filmCineStill800T: measuredCurve = .init(-4.42, 7.82, 1.25, 2.69)
        // 黑白片以 ISO 感度點（片基灰霧上 0.1）加 4 級為中灰。HP5、FP4 與 Ortho Plus（ID-11，G 0.62）為 ILFORD 資料，Tri-X 為 Kodak F-4017 的 D-76 8 分鐘。
        case .filmHP5: measuredCurve = .init(-4.03, 7.09, 1.51, 2.69)
        case .filmFP4, .filmSolarization: measuredCurve = .init(-3.64, 3.86, 1.31, 2.00)
        case .filmTriX400: measuredCurve = .init(-3.83, 6.13, 1.15, 2.64)
        case .filmAcros100: measuredCurve = .init(-4.57, 10.74, 1.16, 3.08)
        case .filmOrtho80: measuredCurve = .init(-3.88, 3.12, 1.34, 1.99)
        // Double-X 為 D-96 6.5 分鐘（gamma 0.66），T-MAX 400 為 D-76 8 分鐘；由曲線推得的感度為 ISO 254 與 350。
        // T-MAX 100 為 D-76 6.5 分鐘，由 6 與 7.5 分鐘兩條曲線內插；推得 ISO 91。
        case .filmTMax100: measuredCurve = .init(-4.43, 5.30, 2.31, 2.31)
        // Kodak F-4001，T-MAX 顯影劑 20°C 12 分鐘（EI 3200），由 11 與 13 分鐘內插；中灰為 14.5／3200，擬合誤差為密度 0.008。
        case .filmTMaxP3200: measuredCurve = .init(-3.39, 4.63, 2.55, 2.18)
        // Fujifilm Professional Data Guide（2005），D-76 20°C 7½ 分鐘（EI 1600）；中灰為 14.5／1600，曲線推得 ISO 703。
        // 實際曲線在中灰附近由陡轉緩，亮部仍以較小的斜率上升；中灰以上 4 級以內的擬合誤差為密度 0.037。
        case .filmNeopan1600: measuredCurve = .init(-3.14, 3.54, 1.77, 1.82)
        // Kodak F-12（Ektagraphic HC）的 D-11 2½ 分鐘曲線；鎢絲燈 10 秒，中灰為 14.5／25 再加上原廠的 10 秒補償（2 級）。
        // 白色（中灰以上 2.3 級）的密度為 3.4、黑色接近片基，與原廠「不透明的黑、清澈的白」一致；擬合誤差為密度 0.012。
        case .filmKodalith: measuredCurve = .init(0.37, 2.98, 2.03, 2.22)
        // Kodak F-16 的 HC-110（B）3 分鐘曲線；鎢絲燈 20 秒，中灰為 14.5／8 再加 0.65 級。圖中到密度 2 仍未轉緩，
        // 肩部取中灰以上 9 級；擬合誤差為密度 0.016。
        case .filmCommercial: measuredCurve = .init(-3.31, 9.00, 0.93, 3.49)
        // 原廠給監視攝影的起點：EI 3200、DK-50 20°C 8 分鐘。中灰為 14.5／3200，曲線推得 ISO 1626，擬合誤差為密度 0.015。
        case .filmRecording2475: measuredCurve = .init(-3.15, 3.78, 1.72, 1.82)
        // TDSB-701，Konicadol DP（同 D-76）20°C 6 分鐘；推得 ISO 30（標示 32），中灰為 14.5／32，擬合誤差為密度 0.005。
        case .filmKonicaInfrared750: measuredCurve = .init(-3.23, 1.63, 1.46, 2.53)
        // Kodak F-13 的 D-76 曲線（20°C，CI 約 0.63）；擬合誤差為密度 0.005，中灰斜率 0.85。
        case .filmHighSpeedInfrared: measuredCurve = .init(-2.84, 2.93, 0.92, 1.70)
        // Technidol 9 分鐘；曲線推得 ISO 26 與斜率 0.655，原廠標示 EI 25 與 0.65。
        case .filmTechnicalPan: measuredCurve = .init(-4.42, 3.32, 2.26, 1.91)
        case .filmDoubleX: measuredCurve = .init(-4.41, 6.58, 2.49, 2.70)
        case .filmTMax400: measuredCurve = .init(-3.26, 7.79, 0.88, 2.86)
        // ILFOTEC DD-X 9 分鐘；感度為 ISO 1000，以 EI 3200 曝光等於欠曝 1.68 級。只擬合到中灰以上 5 級。
        case .filmDelta3200: measuredCurve = .init(-2.79, 4.19, 2.18, 1.47)
        // ILFORD 的 SFX 200 資料表沒有特性曲線圖，取 HP5 與 Tri-X 的平均作代表。
        case .filmSFX200: measuredCurve = .init(-3.93, 6.61, 1.33, 2.74)
        default: break
        }

        let measured = PhotoFilmSensitivityData.measured(stock)
        let layers = measured.map { data in data.red.indices.map { SIMD3(data.red[$0], data.green[$0], data.blue[$0]) } }
            ?? Self.normalizeChannels(Self.wavelengths.map { lambda in
                SIMD3<Double>(Self.gaussian(lambda, 625, 30 * sensitivityWidth),
                              Self.gaussian(lambda, greenCenter, 27 * sensitivityWidth),
                              Self.gaussian(lambda, 450, 26 * sensitivityWidth))
            })
        let mono = monochrome
        func finished(_ bands: [SIMD3<Double>]) -> [SIMD3<Double>] {
            if mono { return bands.map { .init(repeating: simd_dot($0, monoWeights)) } }
            if let mixture = PhotoFilmSensitivityData.layerMixture(stock) {
                let mixed = bands.map { band in SIMD3((0..<3).map { simd_dot(mixture[$0], band) }) }
                return stock == .filmKodachrome1940 ? Self.normalizeChannels(mixed) : mixed // 其餘片種的感光表已是合計為 1
            }
            return measured.map { Self.normalizeChannels($0.inhibited(bands)) } ?? bands
        }
        sensitivity = finished(layers)
        // 早期片種只在校正後改用原廠光譜，校正為 0 的已存照片不變。
        let refined = PhotoFilmSensitivityData.refined(stock)
        let source = refined.map { data in data.red.indices.map { SIMD3(data.red[$0], data.green[$0], data.blue[$0]) } } ?? layers
        let correction = mono ? PhotoFilmSensitivityData.monochromeCalibration
            : (refined ?? measured)?.calibration ?? PhotoFilmSensitivityData.genericCalibration
        let corrected = finished(source.map { layer in SIMD3((0..<3).map { simd_dot(correction[$0], layer) }) })
        // 紅外底片的紅層感紅外光，沒有這項誤差。
        redLift = mono || stock == .filmAerochrome ? 0 : PhotoFilmSensitivityData.redLift(stock)
        leafCut = mono || stock == .filmAerochrome ? 0 : PhotoFilmSensitivityData.leafCut(stock)
        skinLift = PhotoFilmSensitivityData.skinLift(stock)
        layerMapping = .init(stock)
        if stock == .filmInfrared400 {
            // 以可見光模擬的紅外意象，沒有可供校正的感光資料。
            calibratedSensitivity = sensitivity
        } else if mono {
            // 單一乳劑沒有層間抑制，感度不會是負值；正色片在紅色端需要下限，否則加上紅濾鏡後總感度會歸零。
            let bands = PhotoFilmSensitivityData.monochrome(stock)?.map { SIMD3<Double>(repeating: $0) } ?? corrected
            calibratedSensitivity = Self.normalizeChannels(zip(bands, sensitivity).map { simd_max($0, $1 * 0.1) })
        } else {
            calibratedSensitivity = corrected
        }
        negativeDyes = Self.wavelengths.map { lambda in
            Self.normalizedDyes(lambda, centers: .init(635 + dyeShift, 540, 445 - dyeShift),
                                widths: .init(46, 38, 35) * dyeWidth)
        }
        calibratedDyes = PhotoFilmDyeData.measured(stock) ?? negativeDyes
        enlargingDyes = PhotoFilmDyeData.enlarging(stock) ?? []
        // 濾色片與接觸印相的色料就是成品本身，沒有可退回的近似染料。
        if additive || stock.isContactPrint { negativeDyes = calibratedDyes }
        // Independent print material, deliberately not the negative's dyes or
        // sensitivity. Equal-dye density is neutral because each row sums to 1.
        printSensitivity = Self.normalizeChannels(Self.wavelengths.map { lambda in
            SIMD3<Double>(Self.gaussian(lambda, 615, 34), Self.gaussian(lambda, 535, 29), Self.gaussian(lambda, 445, 27))
        })
        printDyes = Self.wavelengths.map { Self.normalizedDyes($0, centers: .init(625, 535, 440), widths: .init(44, 35, 32)) }
        baseDensity = Self.wavelengths.map { lambda in
            reversal ? 0 : (monochrome ? 0.04 : 0.04 + 0.18 * Self.gaussian(lambda, 435, 52) + 0.06 * Self.gaussian(lambda, 540, 48))
        }
    }

    /// 各波段的透光率。三層染料重疊時密度相加；加色網屏則是三種濾色片透過的光相加。
    func transmittance(_ band: Int, density: SIMD3<Double>, dyes: [SIMD3<Double>]) -> Double {
        additive ? simd_dot(dyes[band], .init(pow(10, -density.x), pow(10, -density.y), pow(10, -density.z)))
            : pow(10, -simd_dot(dyes[band], density))
    }

    var printBias: Double {
        let ratio = -log10(0.18) / printMaxDensity
        return log(ratio / (1 - ratio))
    }

    func density(_ ev: Double) -> Double {
        func softplus(_ x: Double) -> Double { max(x, 0) + log1p(exp(-abs(x))) }
        return maxDensity * (softplus(bend * (ev - toe)) - softplus(bend * (ev - shoulder))) / (bend * (shoulder - toe))
    }

    /// 套用感光層校正後的曲線。反轉片原廠圖的三層曲線在密度 3 以下幾乎重疊，完整校正時三層增益因此相同；
    /// 負片保留各片種的三層增益。
    func calibrated(_ amount: Double) -> Self {
        guard amount > 0 else { return self }
        let mix = min(1, amount / 100)
        func blend(_ from: Double, _ to: Double) -> Double { from + (to - from) * mix }
        var result = self
        result.negativeDyes = zip(negativeDyes, calibratedDyes).map { $0 + ($1 - $0) * mix }
        guard let target = measuredCurve else { return result }
        result.toe = blend(toe, target.x); result.shoulder = blend(shoulder, target.y)
        result.bend = blend(bend, target.z); result.maxDensity = blend(maxDensity, target.w)
        if reversal {
            result.layerGain = .init(blend(layerGain.x, 1), blend(layerGain.y, 1), blend(layerGain.z, 1))
        } else {
            result.baseSubtraction = mix
        }
        return result
    }

    /// 增感或減感沖洗後的曲線，見 PhotoFilmPush。
    func pushed(_ stops: Double) -> Self {
        guard let change = PhotoFilmPush.change(stock, stops: stops) else { return self }
        var result = self
        result.toe += change.x; result.shoulder += change.y; result.bend *= change.z
        result.maxDensity *= change.w * (result.shoulder - result.toe) / (shoulder - toe)
        result.normalSlope = slope
        return result
    }

    /// 長時間曝光與沖洗溫度的反差，見 PhotoFilmReciprocity 與 PhotoFilmTemperature；感度的變化在感光時另外扣除。
    func timed(_ effects: PhotoFilmEffects) -> Self {
        let contrast = PhotoFilmReciprocity.response(self, effects: effects).contrast
        let heat = PhotoFilmTemperature.response(stock, celsius: effects.developerTemperature)
        guard contrast != 1 || heat != nil else { return self }
        var result = self
        result.layerGain *= contrast
        if let heat { result.layerGain *= heat.gain }
        return result
    }

    /// 掃描器與相紙依據的中灰斜率（每級密度）。
    /// 沖印與掃描時當作中灰的密度。
    var middleDensity: Double { density(0) - printLift }
    var slope: Double { normalSlope ?? max(1e-4, (density(0.001) - density(-0.001)) / 0.002) }

    /// 換成原廠相紙的感光層、染料與曲線；黑白片印在黑白相紙上，只有曲線不同，C-41 黑白片則印在彩色相紙上。
    func printed(on effects: PhotoFilmEffects) -> Self {
        guard effects.scannerProfile == .off, !reversal || effects.printsTransparency(stock) else { return self }
        var result = self
        switch effects.paperProfile {
        case .reference, .glossy, .matte, .warmFiber: return self
        case .ilfochrome:
            guard reversal else { return self }
            result.printSensitivity = PhotoFilmPrintMaterial.ilfochrome.sensitivity
            result.printDyes = PhotoFilmPrintMaterial.ilfochrome.dyes
            result.printCurve = PhotoFilmPrintMaterial.ilfochrome.curve
        case .professional where !stock.printsOnColorPaper:
            result.printCurve = PhotoFilmPrintMaterial.multigradeCurve
        case .professional, .cinema, .cinemaPremier, .cinemaEterna:
            let material = PhotoFilmPrintMaterial.cinema(effects.paperProfile)?.material ?? .endura
            result.printSensitivity = material.sensitivity
            result.printDyes = material.dyes
            result.printCurve = material.curve
            result.printLayers = monochrome ? nil : material.layers
        }
        return result
    }

    var reversalShift: Double {
        guard reversal else { return 0 }
        let target = maxDensity + log10(0.18)
        var low = -30.0, high = 30.0
        for _ in 0..<64 {
            let mid = (low + high) / 2
            if density(mid) < target { low = mid } else { high = mid }
        }
        return (low + high) / 2
    }

    /// Uncast neutral negative. Layer offsets are NOT recalibrated away.
    /// 額外的銀使整張底片變濃；修訂後放大時補回曝光，中灰不變。silver 為額外銀的比例。
    func printExposure(silver: Double) -> SIMD3<Double> {
        silver == 0 ? referencePrintExposure : referencePrintExposure * pow(10, -silver * (reversal ? -log10(0.18) : middleDensity))
    }

    var referencePrintExposure: SIMD3<Double> {
        // 幻燈片的中灰透光 18%；感光層與各波段的染料比例總和都是 1，三層得到相同的曝光。
        if reversal && printCurve != nil { return .init(repeating: 0.18) }
        let d = middleDensity
        let neutral = Self.wavelengths.indices.reduce(SIMD3<Double>.zero) { h, i in
            h + printSensitivity[i] * pow(10, -(d + baseDensity[i]))
        }
        guard stock == .filmRedscale else { return neutral }
        // 反裝底片的三層密度相差很大，放大時會以濾色片修正一部分偏色；全部修正就失去原本的橙紅。
        // 濾色固定以修訂前的曝光偏移計算，與其他平台預先算好的數值相同；跟著修訂重算會抵銷一部分曝光，相紙的中灰偏暗。
        let gray = PhotoFilmLayerMapping(stock).apply(.init(repeating: 0.18), rgb: .init(repeating: 0.18))
        let releasedEV = Self.all.first { $0.stock == stock }?.layerEV ?? layerEV
        let layers = SIMD3<Double>((0..<3).map { density(log2(gray[$0] / 0.18) * layerGain[$0] + releasedEV[$0]) })
        let cast = Self.wavelengths.indices.reduce(SIMD3<Double>.zero) { h, i in
            h + printSensitivity[i] * pow(10, -(simd_dot(negativeDyes[i], layers) + baseDensity[i]))
        }
        return .init((0..<3).map { neutral[$0] * pow(cast[$0] / neutral[$0], Self.redscaleFiltration) })
    }

    /// 每一級場景曝光在相紙上造成的曝光級數。
    var printGamma: Double { slope * log2(10) }

    /// 沖印以片基為黑點：未曝光片基的印相曝光換算成線性曝光（中灰為 1）。0 表示不扣除。
    func printBlack(light: [Double], silver: Double = 0) -> SIMD3<Double> {
        guard baseSubtraction > 0 else { return .zero }
        let base = Self.wavelengths.indices.reduce(SIMD3<Double>.zero) { h, i in
            h + printSensitivity[i] * light[i] * pow(10, -baseDensity[i])
        }
        let reference = printExposure(silver: silver), gamma = printGamma
        return .init((0..<3).map { baseSubtraction * min(0.9, pow(base[$0] / reference[$0], -1 / gamma)) })
    }

    /// Redscale 印相濾色的修正比例（設計值）。
    private static let redscaleFiltration = 0.5

    static func gaussian(_ lambda: Double, _ center: Double, _ width: Double) -> Double {
        exp(-0.5 * pow((lambda - center) / width, 2))
    }

    private static func normalizedDyes(_ lambda: Double, centers: SIMD3<Double>, widths: SIMD3<Double>) -> SIMD3<Double> {
        let v = SIMD3<Double>(gaussian(lambda, centers.x, widths.x), gaussian(lambda, centers.y, widths.y), gaussian(lambda, centers.z, widths.z)) + 0.006
        return v / (v.x + v.y + v.z)
    }

    private static func normalizeChannels(_ values: [SIMD3<Double>]) -> [SIMD3<Double>] {
        let sum = values.reduce(SIMD3<Double>.zero, +)
        return values.map { $0 / sum }
    }

    static func filterTransmission(_ filter: PhotoFilmEffects.MonochromeFilter, wavelength: Double) -> Double {
        func smoothstep(_ low: Double, _ high: Double) -> Double {
            let t = min(1, max(0, (wavelength - low) / (high - low)))
            return t * t * (3 - 2 * t)
        }
        switch filter {
        case .none: return 1
        case .yellow: return 0.04 + 0.96 * smoothstep(430, 520)
        case .orange: return 0.025 + 0.975 * smoothstep(490, 590)
        case .red: return 0.015 + 0.985 * smoothstep(540, 640)
        case .green: return 0.03 + 0.97 * gaussian(wavelength, 540, 42)
        }
    }

    /// Slow FP64 reference for tests and accuracy/benchmark tools. The renderer
    /// does NOT allocate per-pixel spectra or invoke this CPU path.
    func referenceRGB(_ input: SIMD3<Double>, effects: PhotoFilmEffects = .neutral, strength: Double = 1,
                      neighboringExposure: SIMD3<Double>? = nil, neighboringRelease: SIMD3<Double>? = nil) -> SIMD3<Double> {
        let effects = effects.clamped()
        if effects.scannerSource == .paper && effects.scannerProfile != .off && (!reversal || effects.printsTransparency(stock)) {
            var printing = effects
            printing.scannerProfile = .off
            let paper = referenceRGB(input, effects: printing, strength: strength, neighboringExposure: neighboringExposure, neighboringRelease: neighboringRelease)
            let flare = effects.flare
            return PhotoFilmScanner.grade((paper + flare) / (1 + flare), effects: effects, monochrome: false)
        }
        let localZones = effects.resolvedPrintExposure - SIMD3(repeating: effects.printExposure)
        let exposureEV = effects.printExposure + PhotoExposureProtection.exposureEV(input, zones: localZones)
        let exposed = PhotoExposureProtection.applyLuminance(input, gain: pow(2, exposureEV),
                                                            protectsHighlights: effects.highlightProtectionEnabled,
                                                            protectsPeak: effects.modernFilmExposureEnabled)
        var baseline = effects
        baseline.clearPrintExposure()
        // 修訂後的反差在相紙或掃描的曲線內完成；沒有相紙也不掃描的幻燈片仍在最後套用。
        let develops = effects.revised && (effects.scannerProfile != .off || !reversal || effects.printsTransparency(stock))
        if !develops { baseline.printContrast = 50 }
        let rgb = calibrated(effects.layerCalibration ?? 0).pushed(effects.pushProcessing ?? 0).exposed(effects).printed(on: effects).timed(effects).revised(effects).referenceBaselineRGB(exposed, effects: baseline, strength: strength, neighboringExposure: neighboringExposure, neighboringRelease: neighboringRelease)
        let contrast = develops ? 1 : pow(2, (effects.printContrast - 50) / 50)
        let contrasted = SIMD3<Double>((0..<3).map { 0.18 * pow(max(rgb[$0], 0) / 0.18, contrast) })
        // 單像素參考涵蓋紙白；紙基散射與乳劑 PSF 需用影像測試驗證。
        if effects.scannerProfile == .off && (!reversal || effects.printsTransparency(stock)) {
            let warm = effects.paperProfile == .warmFiber
            return contrasted * SIMD3<Double>(1, warm ? 0.975 : 1, warm ? 0.91 : 1) * (effects.paperWhite / 100)
        }
        return contrasted
    }

    private func referenceBaselineRGB(_ input: SIMD3<Double>, effects: PhotoFilmEffects, strength: Double, neighboringExposure: SIMD3<Double>?, neighboringRelease: SIMD3<Double>?) -> SIMD3<Double> {
        let effects = effects.clamped()
        let printLight = PhotoFilmIllumination.spectrum(effects.resolvedPrintLight(monochrome: monochrome), wavelengths: Self.wavelengths)
        let viewLight = PhotoFilmIllumination.spectrum(effects.viewIlluminant, wavelengths: Self.wavelengths)
        let rgb = SIMD3<Double>((0..<3).map { input[$0].isFinite ? min(65536, max(0, input[$0])) : 0 })
        let filterAmount = monochrome ? effects.filterAmount(strength: strength) : 0
        let radiance = PhotoFilmSpectralReconstruction.spectrum(rgb)
        let calibration = (effects.layerCalibration ?? 0) / 100
        var h = SIMD3<Double>.zero, norm = SIMD3<Double>.zero
        for i in Self.wavelengths.indices {
            let filter = effects.filterTransmission(Self.filterTransmission(effects.monochromeFilter, wavelength: Self.wavelengths[i]), amount: filterAmount)
            let sensor = (sensitivity[i] + (calibratedSensitivity[i] - sensitivity[i]) * calibration) * filter
            h += sensor * radiance[i]
            norm += sensor
        }
        h /= norm
        h.x = PhotoFilmSensitivityData.refineRed(h, lift: redLift * calibration, leaf: leafCut * calibration)
        if effects.refined {
            let skin = skinLift * calibration * PhotoFilmSensitivityData.skinGate(rgb)
            h.x *= 1 + skin.x
            h.z *= 1 + skin.y
        }
        h = layerMapping.apply(h, rgb: rgb)
        let curves = PhotoFilmMaterialProcessor.layerCurves(self, amount: effects.layerResponse, revised: effects.revised)
        let loss = PhotoFilmReciprocity.offset(self, effects: effects)
        let paper = PhotoFilmMaterialProcessor.paper(self, effects: effects), tail = PhotoFilmMaterialProcessor.paperTail(self, effects: effects)
        let weights = SIMD3<Double>(0.2126, 0.7152, 0.0722)
        let extraSilver = effects.extraSilver, anchored = effects.revised ? extraSilver : 0
        func layerDensity(_ ev: Double, _ curve: SIMD4<Double>) -> Double {
            func softplus(_ x: Double) -> Double { max(x, 0) + log1p(exp(-abs(x))) }
            return curve.w * (softplus(curve.z * (ev - curve.x)) - softplus(curve.z * (ev - curve.y))) / (curve.z * (curve.y - curve.x))
        }
        // stops 為增益前的曝光；shift 只由層間效應使用。
        func developed(_ stops: SIMD3<Double>, shift: SIMD3<Double> = .zero) -> SIMD3<Double> {
            SIMD3<Double>((0..<3).map { c in
                let ev = stops[c] * layerGain[c] + layerEV[c] - loss[c] + reversalShift + shift[c]
                return min(maxDensity, max(0, layerDensity(ev, curves[c]) + density(reversalShift) - layerDensity(reversalShift, curves[c])))
            })
        }
        let stops = SIMD3<Double>((0..<3).map { log2(max(h[$0], 1e-7) / 0.18) })
        var d = developed(stops)
        let interimage = PhotoFilmInterimage.strength(self, effects: effects)
        if interimage != .zero {
            // 省略鄰域釋放量時代表均勻色塊。
            let shift = PhotoFilmInterimage.shift(neutral: (0..<3).map { developed(.init(repeating: stops[$0])) / maxDensity },
                                                  arrived: neighboringRelease ?? d / maxDensity, strength: interimage)
            d = developed(stops, shift: shift)
        }
        if effects.couplerAmount > 0 {
            // 傳入已曝光、模糊後的線性鄰域；省略時代表均勻色塊。
            let neighbor = simd_max(.zero, neighboringExposure ?? rgb)
            let activation = d * simd_clamp((neighbor + 0.02) / (rgb + 0.02), .init(repeating: 0.25), .init(repeating: 4))
            let inhibitor = activation / (1 + activation)
            let cross = SIMD3<Double>(simd_dot(inhibitor, .init(0.1, 0.55, 0.35)),
                                      simd_dot(inhibitor, .init(0.4, 0.1, 0.5)),
                                      simd_dot(inhibitor, .init(0.55, 0.35, 0.1)))
            d *= 1 - 0.35 * effects.couplerAmount / 100 * cross
        }
        if effects.scannerProfile != .off {
            return PhotoFilmScanner.reference(reversal ? .init(repeating:maxDensity) - d : d, profile:self, effects:effects)
        }
        let contrast = effects.revised ? 1 : pow(2, (effects.printContrast - 50) / 50)
        let fading = PhotoFilmFading.change(self, effects: effects, light: Self.wavelengths.map { _ in 1 })
        if reversal {
            let anchor = -log10(0.18)
            d = SIMD3<Double>((0..<3).map { max(0, anchor + (maxDensity - d[$0] - anchor) * contrast) })
            d = d * fading.remaining + extraSilver * simd_dot(d, weights)
            if printCurve != nil {
                // 正片的透光光譜直接曝光在相紙上。
                var projected = SIMD3<Double>.zero
                for i in Self.wavelengths.indices {
                    projected += printSensitivity[i] * printLight[i] * transmittance(i, density: d, dyes: enlargingDyes)
                }
                let reference = printExposure(silver: anchored)
                func printed(_ ev: Double) -> Double {
                    let first = 1 / (1 + exp(-(ev * paper.x + paper.z))), second = 1 / (1 + exp(-(ev * tail.x + tail.y)))
                    return paper.y * (first + tail.z * (second - first))
                }
                let ev = SIMD3<Double>((0..<3).map { log2(max(projected[$0] / reference[$0], 1e-12)) })
                d = .init(printed(ev.x), printed(ev.y), printed(ev.z))
                d.z = printed(ev.z + simd_dot(PhotoFilmPrintMaterial.ilfochromeMask * PhotoFilmPrintMaterial.renderedContrast, d) / paper.y)
            }
        } else {
            var printH = SIMD3<Double>.zero
            for i in Self.wavelengths.indices {
                let optical = baseDensity[i] + (monochrome ? d.x : simd_dot(negativeDyes[i], d)) + extraSilver * simd_dot(d, weights)
                printH += printSensitivity[i] * printLight[i] * pow(10, -optical)
            }
            let reference = printExposure(silver: anchored), black = printBlack(light: printLight, silver: anchored), gamma = printGamma
            for c in 0..<3 {
                var ev = log2(max(printH[c] / reference[c], 1e-12))
                if black[c] > 0 { ev = -gamma * log2(max((pow(2, -ev / gamma) - black[c]) / (1 - black[c]), 1e-4)) }
                if let layers = printLayers, c != 1 {
                    let blue = c == 2
                    ev *= (blue ? layers.z : layers.x) + (blue ? layers.w : layers.y) * tanh(ev * PhotoFilmMaterialProcessor.printScale(self))
                }
                // Output compensation has the opposite sign to physical paper exposure.
                ev -= effects.printExposure
                d[c] = paper.y / (1 + exp(-(ev * paper.x * contrast + paper.z)))
                if tail.z > 0 { d[c] += tail.z * (paper.y / (1 + exp(-(ev * tail.x * contrast + tail.y))) - d[c]) }
            }
            let silver = retainedSilver * simd_dot(d, .init(0.2126, 0.7152, 0.0722))
            d = fading.exposed(d) * fading.remaining + silver + fading.shift
        }
        if monochrome { return .init(repeating: pow(10, -d.x)) }
        let enlarged = reversal && printCurve != nil
        let dyes = reversal && !enlarged ? negativeDyes : printDyes
        var scan = SIMD3<Double>.zero
        for i in Self.wavelengths.indices {
            scan += Self.scanner[i] * viewLight[i] * (enlarged ? pow(10, -simd_dot(dyes[i], d)) : transmittance(i, density: d, dyes: dyes))
        }
        let projected = Self.scannerToRGB * scan * (reversal ? pow(2, effects.printExposure) : 1)
        // A virtual scanner can leave the RGB gamut. This model clips only
        // negative output channels, never ordinary scene HDR before development.
        return simd_max(.zero, projected)
    }
}
