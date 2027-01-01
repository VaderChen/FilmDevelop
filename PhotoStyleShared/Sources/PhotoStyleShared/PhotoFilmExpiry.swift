import CoreImage
import Foundation
import simd

/// 未拍攝的底片存放多年後，被天然輻射累積出來的灰霧。
///
/// 輻射讓感光層在拍照之前就先受了一點光，因此以「特性曲線之前多加的一份固定曝光」計算：暗部被抬高、趾部反差下降、
/// 感度降低、暗部顆粒變粗，亮部幾乎不變。以 Slater 1996 的對照曲線加上一份固定曝光，可以重現同一款底片
/// 在和平號太空站受約 8 rad 後的三層曲線（Gold 200、Vericolor III、Vericolor 400），密度的均方根誤差 0.02～0.05。
///
/// 霧化曝光與中灰曝光的比值，由兩份 NASA 報告的十款底片一起求得（典型誤差 1.27 倍）：
/// - Slater，NASA TM-104817，1996：四款，約 8 rad。
/// - Holly，NASA CR-188427，1995：六款，約 0.31～0.36 rad。
/// - 感度的影響併入 Kodak 公布的比例：EI 500 的變化約為 EI 125 的三倍。
///
/// 天然背景取每年 0.1 rad：室內地表輻射約 84 nGy/h，宇宙射線約 34 nGy/h。冷藏擋不住輻射。
/// 高溫與潮濕造成的變質沒有可用的數據，未計入；即影即有主要是藥劑變質，歷史製程由使用者自行塗布，都不適用。
public enum PhotoFilmExpiry {
    public static let range = 0.0...60
    /// 每年的劑量（rad），與量測中最低的劑量；更低時改為正比，避免冪次在剛出廠時上升過快。
    static let annualDose = 0.1, lowestDose = 0.34
    static let doseExponent = 0.61, speedExponent = 0.44
    /// ISO 400、1 rad 時，霧化曝光與中灰曝光的比值。
    static let negative = 0.26, slide = 0.10, silver = 0.084
    /// 彩色負片紅、綠、藍感光層的比例，取三款的幾何平均；幻燈片沒有分層資料。
    static let layers = SIMD3(1.08, 1.23, 0.75)

    /// 標示感度；不適用的片種為 nil。CineStill 800T 是 500T 的乳劑，漂白略過同樣取 500T；反裝底片與 LomoChrome 取 ISO 400。
    static func speed(_ stock: PhotoFilmStock) -> Double? {
        switch stock {
        case .filmKodachrome1940: return 10
        case .filmAgfacolor: return 16 // 負片約 13° DIN（Meyer，1961）
        case .filmTechnicalPan, .filmKodalith: return 25 // Kodalith 為 D-11 顯影的感度
        case .filmKonicaInfrared750: return 32
        case .filmVision50D, .filmVelvia50, .filmUltra50, .filmCommercial: return 50
        case .filmKodachrome64, .filmEktachrome64T: return 64
        case .filmOrtho80, .filmHighSpeedInfrared: return 80 // HIE 為日光下不加濾鏡的建議感度
        case .filmEktar100, .filmEktachrome100, .filmProvia100F, .filmAstia100F, .filmVelvia100, .filmAcros100,
             .filmReala100, .filmTMax100, .filmUltra100, .filmCrossProcess, .filmEastman5248,
             .filmEktachrome100VS: return 100
        case .filmFP4, .filmEastman5247, .filmPrint1970, .filmEastmanPrint, .filmSwitchAzure, .filmSolarization: return 125
        case .filmPortra160, .filmPortraitXPS160, .filmEternaVivid160, .filmEktachrome7239: return 160
        case .filmVision200T, .filmSFX200, .filmGold200, .filmPhoenix200, .filmVerita200D, .filmScala200, .filmVista200: return 200
        case .filmVision250D, .filmDoubleX: return 250
        case .filmPortra400, .filmHP5, .filmInfrared400, .filmPro400H, .filmSuperia400, .filmTriX400, .filmTMax400,
             .filmLomoPurple, .filmLomoTurquoise, .filmLomoMetropolis, .filmRedscale, .filmAerochrome, .filmPortra400BW: return 400
        case .filmVision500T, .filmCineStill800T, .filmBleachBypass: return 500
        case .filmPortra800: return 800
        case .filmSuperia1600, .filmEktachromeP1600, .filmNeopan1600: return 1600
        case .filmDelta3200, .filmTMaxP3200, .filmRecording2475: return 3200
        case .filmPolaroidSX70, .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid667, .filmPolaroid55, .filmPolaroid600, .filmTechnicolor, .filmTechnicolorTwoColor,
             .filmCollodion, .filmAutochrome, .filmDufaycolor, .filmPaget, .filmCyanotype, .filmAlbumen, .filmPalladium: return nil
        }
    }
    static func applies(to stock: PhotoFilmStock) -> Bool { speed(stock) != nil }

    /// 1 rad 的霧化曝光，以中灰曝光為 1；依紅、綠、藍感光層。交叉沖洗用的是幻燈片的乳劑。
    static func sensitivity(_ stock: PhotoFilmStock) -> SIMD3<Double>? {
        guard let speed = speed(stock) else { return nil }
        let scale = pow(speed / 400, speedExponent)
        // 染料成像的黑白片與彩色負片用同類乳劑，三層合成一條曲線，取平均。
        if stock.isChromogenic { return .init(repeating: negative * scale * (layers.x + layers.y + layers.z) / 3) }
        if stock.isMonochrome { return .init(repeating: silver * scale) }
        if (stock.isReversal && !stock.isPrintedNegative) || stock == .filmCrossProcess { return .init(repeating: slide * scale) }
        return negative * scale * layers
    }

    /// 掃描負片時扣掉的灰霧比例（設計值）。以過期底片自己的片基校正會完全還原黑位，只留下變粗的顆粒；
    /// 沿用新片的片基則完全不修正。沖印店的做法介於兩者之間，取一半。光學印相無從扣除。
    static let scanCorrection = 0.5

    /// 霧化曝光隨劑量（rad）的增加，1 rad 為 1。
    static func growth(dose: Double) -> Double {
        dose < lowestDose ? pow(lowestDose, doseExponent) * dose / lowestDose : pow(dose, doseExponent)
    }

    struct Fog {
        /// 乳劑捕光之前加上的曝光；之後乘上 gain 再加 offset，重新平衡中灰並扣掉部分灰霧。
        var light: SIMD3<Double>, gain = SIMD3<Double>.one, offset = SIMD3<Double>.zero
    }
    /// 灰霧與預先曝光都是拍攝之外多受的光，合併成一次計算。補光是刻意的，因此只把中灰的亮度調回來，不扣除，也不校正顏色。
    static func fog(effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> Fog? {
        let aged = agedFog(effects: effects, strength: strength, stock: stock), amount = strength.isFinite ? min(1, max(0, strength)) : 0
        guard amount > 0, let stock, let flash = PhotoFilmPreflash.light(effects, monochrome: stock.isMonochrome) else { return aged }
        var fog = aged ?? Fog(light: .zero)
        let lifted = flash * amount * fog.gain
        fog.light += flash * amount
        if stock.isViewedDirectly { return fog }
        let gain = 0.18 / (0.18 + (lifted * PhotoFilmPreflash.luminance).sum())
        fog.gain *= gain; fog.offset *= gain
        return fog
    }
    private static func agedFog(effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> Fog? {
        let years = min(range.upperBound, effects.expiredYears ?? 0), amount = strength.isFinite ? min(1, max(0, strength)) : 0
        guard years > 0, amount > 0, let stock, let sensitivity = sensitivity(stock) else { return nil }
        let light = sensitivity * (0.18 * amount * growth(dose: years * annualDose))
        // 幻燈片直接觀看，灰霧無從修正。負片由沖印店或掃描重新平衡中灰，暗部剩下的偏色仍會留下。
        if stock.isReversal, !stock.isPrintedNegative { return Fog(light: light) }
        let removed = light * (effects.scannerSource == .paper || stock.isPrintedNegative ? 0 : scanCorrection), gain = 0.18 / (0.18 + light - removed)
        return Fog(light: light, gain: gain, offset: -removed * gain)
    }

    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static let kernel = CIColorKernel(source: """
    kernel vec4 storageFog(__sample src, vec3 gain, vec3 light) { return vec4(src.rgb*gain+light*src.a,src.a); }
    """)
    private static func apply(_ image: CIImage, gain: SIMD3<Double>, light: SIMD3<Double>) -> CIImage {
        guard let linear = image.matchedFromWorkingSpace(to: space),
              let result = kernel?.apply(extent: image.extent, arguments: [linear, CIVector(x: gain.x, y: gain.y, z: gain.z), CIVector(x: light.x, y: light.y, z: light.z)])
        else { return image }
        return (result.matchedToWorkingSpace(from: space) ?? image).cropped(to: image.extent)
    }
    /// 在乳劑捕光之前加入灰霧，顆粒因此也包含它；中灰的平衡留到乳劑之後，紅暈仍依拍攝的光量計算。
    public static func expose(_ image: CIImage, effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> CIImage {
        guard let fog = fog(effects: effects, strength: strength, stock: stock) else { return image }
        return apply(image, gain: .one, light: fog.light)
    }
    public static func balance(_ image: CIImage, effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> CIImage {
        guard let fog = fog(effects: effects, strength: strength, stock: stock), fog.gain != .one else { return image }
        return apply(image, gain: fog.gain, light: fog.offset)
    }
}
