import Foundation

/// Film controls shared by saved adjustments, generated plans and both renderers.
/// Grain amount remains in the existing global/tonal grain controls. Size uses
/// pixels at a 3000-pixel full-frame long edge; glow radii are percentages of that
/// long edge (Gaussian sigma), so previews and exports describe the same effect.
public struct PhotoFilmEffects: Codable, Equatable, Sendable {
    /// 視覺強度控制：提高低、中段響應，0 仍關閉，100 保留原最大作用量。
    static func effectAmount(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return sqrt(min(100, max(0, value)) / 100)
    }

    /// UI 門檻以可見亮度百分比表示，轉換後才比較線性光能量。
    static func linearLightThreshold(_ value: Double) -> Double {
        let level = min(100, max(0, value.isFinite ? value : 75)) / 100
        return level <= 0.04045 ? level / 12.92 : pow((level + 0.055) / 1.055, 2.4)
    }

    public static let deepShadowAmountRange: ClosedRange<Double> = 0...100
    public static let printExposureRange: ClosedRange<Double> = -16...16

    public enum ScannerProfile: String, Codable, CaseIterable, Sendable {
        case off, neutral, warmCool, softPortrait, vivid, coolClean, fadedVintage
        case frontierSP500, noritsuHS1800, flextightX5, coolscan9000, epsonV850

        // Artistic scan renderings, not measured commercial scanner profiles.
        // x: saturation, y: luminance contrast, z: black lift, w: reserved.
        var rendering: SIMD4<Double> {
            switch self {
            // Workflow-inspired artistic presets; coefficients are not device measurements.
            case .frontierSP500: return .init(1.34, 1.30, 0, 0)
            case .noritsuHS1800: return .init(1.15, 0.78, 0, 0)
            case .flextightX5: return .init(1.02, 1.16, 0, 0)
            case .coolscan9000: return .init(1.18, 1.42, 0, 0)
            case .epsonV850: return .init(0.74, 0.65, 0, 0)
            case .softPortrait: return .init(0.80, 0.82, 0.006, 0)
            case .vivid: return .init(1.32, 1.25, 0, 0)
            case .coolClean: return .init(0.90, 1.12, 0, 0)
            case .fadedVintage: return .init(0.68, 0.78, 0.025, 0)
            default: return .init(1, 1, 0, 0)
            }
        }

        var warmth: SIMD2<Double> {
            switch self {
            case .frontierSP500: return .init(32, -22)
            case .noritsuHS1800: return .init(8, 0)
            case .warmCool: return .init(28, -28)
            case .softPortrait: return .init(20, 6)
            case .coolClean: return .init(-32, -16)
            case .fadedVintage: return .init(38, 16)
            default: return .zero
            }
        }
    }

    public enum GrainMode: String, Codable, CaseIterable, Sendable {
        // Old raw values remain readable for saved recipes and client compatibility.
        case legacy, structured, crystal, emulsion
        public static let allCases: [Self] = [.emulsion]
    }

    public enum Illuminant: String, Codable, CaseIterable, Sendable {
        case reference, tungsten2856, blackbody3200, blackbody4000, blackbody5000
        case blackbody5500, blackbody6500, blackbody7500, blackbody10000

        public var temperature: Double? {
            switch self {
            case .reference: nil
            case .tungsten2856: 2856
            case .blackbody3200: 3200
            case .blackbody4000: 4000
            case .blackbody5000: 5000
            case .blackbody5500: 5500
            case .blackbody6500: 6500
            case .blackbody7500: 7500
            case .blackbody10000: 10000
            }
        }

        public var title: String {
            temperature.map { "黑體 \(Int($0)) K" } ?? "原始參考"
        }
    }

    public enum ColorModel: String, Codable, CaseIterable, Sendable {
        case analytic, spectral
        public static let allCases: [Self] = [.spectral]
    }

    public enum MonochromeFilter: String, Codable, CaseIterable, Sendable {
        case none, yellow, orange, red, green
    }

    /// 黑白相片的化學調色：硫化、硒、金、鐵藍。
    public enum PrintToner: String, Codable, CaseIterable, Sendable {
        case none, sepia, selenium, gold, blue
    }

    /// 預先染色的電影正片，見 PhotoBaseTint。
    public enum BaseTint: String, Codable, CaseIterable, Sendable {
        case none, roseDoree, peachblow, afterglow, firelight, candleflame, sunshine, verdante, aquagreen, turquoise, azure
        case nocturne, purplehaze, fleurDeLis, amaranth, caprice, inferno
    }

    public var grainMode: GrainMode
    public var grainSize: Double
    public var grainClumping: Double
    public var grainChroma: Double
    public var bloomAmount: Double
    public var bloomRadius: Double
    public var bloomThreshold: Double
    public var halationAmount: Double
    public var halationRadius: Double
    public var halationThreshold: Double
    public var monochromeFilter: MonochromeFilter
    public var monochromeFilterStrength: Double
    public var colorModel: ColorModel
    /// Output exposure compensation in EV: positive brightens every stock.
    /// Negative-film printing internally uses the opposite paper-exposure sign.
    // Runtime preference; excluded from saved film recipes.
    public var highlightProtectionEnabled = true
    public var modernFilmExposureEnabled = false
    public var printExposure: Double
    public var printExposureHighlights: Double?
    public var printExposureMidtones: Double?
    /// Deep-shadow local exposure blend, 0...100 percent. Missing recipes use zero.
    public var deepShadowAmount: Double
    public var printExposureShadows: Double?
    public var resolvedPrintExposure: SIMD3<Double> {
        .init(printExposureHighlights ?? printExposure, printExposureMidtones ?? printExposure, printExposureShadows ?? printExposure)
    }
    /// Shift all three EV values by the same amount, preserving their offsets.
    /// Stop the whole group at the first limit instead of clipping zones apart.
    public mutating func setLinkedPrintExposure(_ value: Double) {
        guard value.isFinite else { return }
        let zones = resolvedPrintExposure
        let lower = Self.printExposureRange.lowerBound
        let upper = Self.printExposureRange.upperBound
        let minimum = min(printExposure, min(zones.x, min(zones.y, zones.z)))
        let maximum = max(printExposure, max(zones.x, max(zones.y, zones.z)))
        let delta = min(upper-maximum, max(lower-minimum, value-printExposure))
        printExposure += delta
        printExposureHighlights = zones.x + delta
        printExposureMidtones = zones.y + delta
        printExposureShadows = zones.z + delta
    }

    public mutating func clearPrintExposure() {
        printExposure = 0
        printExposureHighlights = nil
        printExposureMidtones = nil
        printExposureShadows = nil
        deepShadowAmount = 0
    }

    public var printContrast: Double
    public var printIlluminant: Illuminant
    public var viewIlluminant: Illuminant
    public var developmentAmount: Double
    public var developmentTime: Double
    public var developmentDiffusion: Double
    public var developmentAgitation: Double

    public enum ScannerSource: String, Codable, CaseIterable, Sendable { case film, paper }
    public var scannerSource: ScannerSource
    public var scannerProfile: ScannerProfile
    public var scannerIlluminant: Illuminant
    public var scanExposure: Double
    public var scanContrast: Double
    public var scanSaturation: Double
    public var scanDensityCorrection: Double
    public var scanFlare: Double
    public var scanMidtoneWarmth: Double
    public var scanHighlightWarmth: Double

    /// professional、ilfochrome 與三種電影拷貝片（cinema 為 2383、cinemaPremier 為 2393、cinemaEterna 為 3513DI）依原廠資料表的曲線、感光層與染料印相，見 PhotoFilmPrintMaterial；其餘為藝術設定。
    /// ilfochrome 直接由幻燈片放大，只用於彩色幻燈片；其餘材料只用於負片。
    public enum PaperProfile: String, Codable, CaseIterable, Sendable { case reference, glossy, matte, warmFiber, professional, cinema, ilfochrome, cinemaPremier, cinemaEterna }
    public var paperProfile: PaperProfile
    /// 幻燈片以 Ilfochrome 印成相片；其他情況下反轉片直接觀看，不經印相。
    public func printsTransparency(_ stock: PhotoFilmStock?) -> Bool { paperProfile == .ilfochrome && stock?.isTransparency == true }
    public var layerResponse: Double
    public var couplerAmount: Double
    public var couplerRadius: Double
    public var filmWidthMM: Double
    public var grainDistribution: Double
    /// 快、中、慢三個感光子層的粒徑與感度差；nil 與 0 為三層相同，未使用時不寫入配方。
    public var grainLayering: Double?
    /// 色層之間的顯影抑制，灰階不變；nil 與 0 為關閉，未使用時不寫入配方。
    public var interimageAmount: Double?
    /// 感光層校正，見 PhotoFilmSensitivityData；nil 與 0 為校正前的色彩，未使用時不寫入配方。
    public var layerCalibration: Double?
    /// 已發行底片的彩度與偏色修訂，見 PhotoFilmColorRevision；nil 與 0 為修訂前的樣貌，未使用時不寫入配方。
    public var colorRevision: Double?
    /// 效果計算的修訂，見 PhotoFilmEffectsRevision；nil 與 0 為修訂前的計算，未使用時不寫入配方。
    public var effectsRevision: Double?
    /// 裁切後的長邊占原圖的比例，算圖時才填入；儲存的配方沒有這個值。
    public var frameFraction: Double?
    /// 原廠 MTF 曲線的清晰度，見 PhotoFilmSharpness；nil 與 0 為關閉，未使用時不寫入配方。
    public var filmSharpness: Double?
    /// 彩色底片三層獨立、黑白底片隨銀密度增加的顆粒，見 PhotoFilmGrain；nil 與 0 為原本的顆粒，未使用時不寫入配方。
    public var filmGrain: Double?
    /// 增感（正）或減感（負）沖洗的級數，見 PhotoFilmPush；nil 與 0 為正常沖洗，未使用時不寫入配方。
    public var pushProcessing: Double?
    /// 拍攝時多曝（正）或少曝（負）的級數，沖印時補回中灰，見 PhotoFilmShootingExposure。nil 或 0 為正常曝光。
    public var shootingExposure: Double?
    public var emulsionMTF: Double
    public var paperScatter: Double
    public var paperWhite: Double
    public var paperDensityOffset: Double
    public var reciprocityAmount: Double
    public var exposureSeconds: Double
    /// 各底片原廠補償表的比例，見 PhotoFilmReciprocity；nil 與 0 為共用的估計公式，未使用時不寫入配方。
    public var reciprocityData: Double?
    /// 染料褪色的等效年數，見 PhotoFilmFading。nil 或 0 為新片。
    public var dyeFading: Double?
    /// 相片褪色時的保存濕度，見 PhotoFilmFading。nil 為 100（潮濕）。
    public var fadingHumidity: Double?
    /// 相片展示時的照度（lux），見 PhotoFilmFading。nil 或 0 為收在暗處。
    public var displayLight: Double?
    /// 沖印店掃描的自動加減光與自動灰平衡，見 PhotoFilmLabScan。nil 或 0 為關閉。
    public var scanDodging: Double?
    public var scanBalance: Double?
    /// 沖印店掃描的銳化與顆粒抑制，見 PhotoFilmScanSharpness。nil 或 0 為關閉。
    public var scanSharpness: Double?
    /// 1 表示每張照片的顆粒與灰塵各自不同；nil 或 0 沿用所有照片共用的排列。
    public var frameVariation: Double?
    /// 這張照片的編號，由宿主依檔案內容提供，只在計算時使用，不存入配方。nil 為共用的排列。
    public var frameSeed: UInt32?
    /// 底片表面的灰塵與毛屑、片基的刮痕，以及痕跡的排列編號（1～100），見 PhotoFilmDust。nil 或 0 為沒有痕跡。
    public var filmDust: Double?
    public var filmScratches: Double?
    public var dustPattern: Double?
    /// 底片過期的年數，見 PhotoFilmExpiry。nil 或 0 為新片。
    public var expiredYears: Double?
    /// 預先曝光占中灰曝光的百分比與補光的色溫，見 PhotoFilmPreflash。nil 或 0 為不補光。
    public var flashExposure: Double?
    public var flashColor: Double?
    /// 拍攝光線與底片設定的差距，見 PhotoFilmTakingLight。nil 或 0 為相符。
    public var takingLight: Double?
    /// 漏光的強度、位置（由上方中央順時針，度）與範圍，見 PhotoFilmLightLeak。nil 或 0 為沒有漏光。
    public var lightLeak: Double?
    public var lightLeakPosition: Double?
    public var lightLeakSpread: Double?
    public var halationBase: Double
    /// 片基全反射光環的比例；nil 與 0 為一般柔和紅暈，未使用時不寫入配方。
    public var halationRing: Double?
    public var tonerAmount: Double?
    public var printToner: PrintToner?
    public var baseTint: BaseTint?
    /// 染色的濃度；nil 為 100。
    public var baseTintAmount: Double?
    public var silverRetention: Double
    public var developerTemperature: Double
    public var developerActivity: Double
    public var developerChemistry: PhotoDeveloperSettings

    public static let neutral = PhotoFilmEffects()

    /// 未列入 AI 契約的選用欄位；模型輸出不含它們，套用建議時沿用原值。
    public mutating func keepOptionalEffects(from other: PhotoFilmEffects) {
        grainLayering = other.grainLayering
        interimageAmount = other.interimageAmount
        layerCalibration = other.layerCalibration
        colorRevision = other.colorRevision
        effectsRevision = other.effectsRevision
        filmSharpness = other.filmSharpness
        filmGrain = other.filmGrain
        pushProcessing = other.pushProcessing
        shootingExposure = other.shootingExposure
        reciprocityData = other.reciprocityData
        dyeFading = other.dyeFading
        fadingHumidity = other.fadingHumidity
        displayLight = other.displayLight
        scanDodging = other.scanDodging
        scanBalance = other.scanBalance
        scanSharpness = other.scanSharpness
        frameVariation = other.frameVariation
        frameSeed = other.frameSeed
        filmDust = other.filmDust
        filmScratches = other.filmScratches
        dustPattern = other.dustPattern
        expiredYears = other.expiredYears
        flashExposure = other.flashExposure
        flashColor = other.flashColor
        takingLight = other.takingLight
        lightLeak = other.lightLeak
        lightLeakPosition = other.lightLeakPosition
        lightLeakSpread = other.lightLeakSpread
        halationRing = other.halationRing
        tonerAmount = other.tonerAmount
        printToner = other.printToner
        baseTint = other.baseTint
        baseTintAmount = other.baseTintAmount
    }

    public var withoutOptionalEffects: PhotoFilmEffects {
        var result = self
        result.keepOptionalEffects(from: .neutral)
        return result
    }

    public init(
        scannerSource: ScannerSource = .film,
        paperProfile: PaperProfile = .reference,
        layerResponse: Double = 0,
        couplerAmount: Double = 0,
        couplerRadius: Double = 0.1,
        filmWidthMM: Double = 36,
        grainDistribution: Double = 0,
        grainLayering: Double? = nil,
        interimageAmount: Double? = nil,
        layerCalibration: Double? = nil,
        colorRevision: Double? = nil,
        effectsRevision: Double? = nil,
        frameFraction: Double? = nil,
        filmSharpness: Double? = nil,
        filmGrain: Double? = nil,
        pushProcessing: Double? = nil,
        shootingExposure: Double? = nil,
        emulsionMTF: Double = 0,
        paperScatter: Double = 0,
        paperWhite: Double = 100,
        paperDensityOffset: Double = 0,
        reciprocityAmount: Double = 0,
        exposureSeconds: Double = 1,
        reciprocityData: Double? = nil,
        dyeFading: Double? = nil,
        fadingHumidity: Double? = nil,
        displayLight: Double? = nil,
        scanDodging: Double? = nil,
        scanBalance: Double? = nil,
        scanSharpness: Double? = nil,
        frameVariation: Double? = nil,
        frameSeed: UInt32? = nil,
        filmDust: Double? = nil,
        filmScratches: Double? = nil,
        dustPattern: Double? = nil,
        expiredYears: Double? = nil,
        flashExposure: Double? = nil,
        flashColor: Double? = nil,
        takingLight: Double? = nil,
        lightLeak: Double? = nil,
        lightLeakPosition: Double? = nil,
        lightLeakSpread: Double? = nil,
        halationBase: Double = 50,
        halationRing: Double? = nil,
        tonerAmount: Double? = nil,
        printToner: PrintToner? = nil,
        baseTint: BaseTint? = nil,
        baseTintAmount: Double? = nil,
        silverRetention: Double = 0,
        developerTemperature: Double = 20,
        developerActivity: Double = 100,
        developerChemistry: PhotoDeveloperSettings = .neutral,
        highlightProtectionEnabled: Bool = true,
        modernFilmExposureEnabled: Bool = false,
        grainMode: GrainMode = .emulsion,
        grainSize: Double = 1,
        grainClumping: Double = 0,
        grainChroma: Double = 0,
        bloomAmount: Double = 0,
        bloomRadius: Double = 0.4,
        bloomThreshold: Double = 75,
        halationAmount: Double = 0,
        halationRadius: Double = 0.1,
        halationThreshold: Double = 75,
        monochromeFilter: MonochromeFilter = .none,
        monochromeFilterStrength: Double = 100,
        colorModel: ColorModel = .spectral,
        printExposure: Double = 0,
        printExposureHighlights: Double? = nil,
        printExposureMidtones: Double? = nil,
        printExposureShadows: Double? = nil,
        deepShadowAmount: Double = 0,

        printContrast: Double = 50,
        printIlluminant: Illuminant = .reference,
        viewIlluminant: Illuminant = .reference,
        developmentAmount: Double = 0,
        developmentTime: Double = 50,
        developmentDiffusion: Double = 0.15,
        developmentAgitation: Double = 50,
        scannerProfile: ScannerProfile = .off,
        scannerIlluminant: Illuminant = .reference,
        scanExposure: Double = 0,
        scanContrast: Double = 50,
        scanSaturation: Double = 50,
        scanDensityCorrection: Double = 100,
        scanFlare: Double = 0,
        scanMidtoneWarmth: Double = 0,
        scanHighlightWarmth: Double = 0
    ) {
        self.scannerSource = scannerSource
        self.paperProfile = paperProfile
        self.layerResponse = layerResponse
        self.couplerAmount = couplerAmount
        self.couplerRadius = couplerRadius
        self.filmWidthMM = filmWidthMM
        self.grainDistribution = grainDistribution
        self.grainLayering = grainLayering
        self.interimageAmount = interimageAmount
        self.layerCalibration = layerCalibration
        self.colorRevision = colorRevision
        self.effectsRevision = effectsRevision
        self.frameFraction = frameFraction
        self.filmSharpness = filmSharpness
        self.filmGrain = filmGrain
        self.pushProcessing = pushProcessing
        self.shootingExposure = shootingExposure
        self.emulsionMTF = emulsionMTF
        self.paperScatter = paperScatter
        self.paperWhite = paperWhite
        self.paperDensityOffset = paperDensityOffset
        self.reciprocityAmount = reciprocityAmount
        self.exposureSeconds = exposureSeconds
        self.reciprocityData = reciprocityData
        self.dyeFading = dyeFading
        self.fadingHumidity = fadingHumidity
        self.displayLight = displayLight
        self.scanDodging = scanDodging
        self.scanBalance = scanBalance
        self.scanSharpness = scanSharpness
        self.frameVariation = frameVariation
        self.frameSeed = frameSeed
        self.filmDust = filmDust
        self.filmScratches = filmScratches
        self.dustPattern = dustPattern
        self.expiredYears = expiredYears
        self.flashExposure = flashExposure
        self.flashColor = flashColor
        self.takingLight = takingLight
        self.lightLeak = lightLeak
        self.lightLeakPosition = lightLeakPosition
        self.lightLeakSpread = lightLeakSpread
        self.halationBase = halationBase
        self.halationRing = halationRing
        self.tonerAmount = tonerAmount
        self.printToner = printToner
        self.baseTint = baseTint
        self.baseTintAmount = baseTintAmount
        self.silverRetention = silverRetention
        self.developerTemperature = developerTemperature
        self.developerActivity = developerActivity
        self.developerChemistry = developerChemistry
        // Retired engine identifiers are accepted on input but canonicalized.
        self.highlightProtectionEnabled = highlightProtectionEnabled
        self.modernFilmExposureEnabled = modernFilmExposureEnabled
        self.grainMode = .emulsion
        self.grainSize = grainSize
        self.grainClumping = grainClumping
        self.grainChroma = grainChroma
        self.bloomAmount = bloomAmount
        self.bloomRadius = bloomRadius
        self.bloomThreshold = bloomThreshold
        self.halationAmount = halationAmount
        self.halationRadius = halationRadius
        self.halationThreshold = halationThreshold
        self.monochromeFilter = monochromeFilter
        self.monochromeFilterStrength = monochromeFilterStrength
        self.colorModel = .spectral
        self.printExposure = printExposure
        self.printExposureHighlights = printExposureHighlights
        self.printExposureMidtones = printExposureMidtones
        self.printExposureShadows = printExposureShadows
        self.deepShadowAmount = deepShadowAmount

        self.printContrast = printContrast
        self.printIlluminant = printIlluminant
        self.viewIlluminant = viewIlluminant
        self.developmentAmount = developmentAmount
        self.developmentTime = developmentTime
        self.developmentDiffusion = developmentDiffusion
        self.developmentAgitation = developmentAgitation
        self.scannerProfile = scannerProfile
        self.scannerIlluminant = scannerIlluminant
        self.scanExposure = scanExposure
        self.scanContrast = scanContrast
        self.scanSaturation = scanSaturation
        self.scanDensityCorrection = scanDensityCorrection
        self.scanFlare = scanFlare
        self.scanMidtoneWarmth = scanMidtoneWarmth
        self.scanHighlightWarmth = scanHighlightWarmth
    }

    public func clamped() -> PhotoFilmEffects {
        func bound(_ value: Double, _ range: ClosedRange<Double>, _ fallback: Double = 0) -> Double {
            value.isFinite ? min(range.upperBound, max(range.lowerBound, value)) : fallback
        }
        return PhotoFilmEffects(
            scannerSource: scannerSource,
            paperProfile: paperProfile,
            layerResponse: bound(layerResponse, 0...100, 0),
            couplerAmount: bound(couplerAmount, 0...100, 0),
            couplerRadius: bound(couplerRadius, 0...1, 0.1),
            filmWidthMM: bound(filmWidthMM, 8...120, 36),
            grainDistribution: bound(grainDistribution, 0...100, 0),
            grainLayering: grainLayering.map { bound($0, 0...100, 0) },
            interimageAmount: interimageAmount.map { bound($0, 0...100, 0) },
            layerCalibration: layerCalibration.map { bound($0, 0...100, 0) },
            colorRevision: colorRevision.map { bound($0, 0...100, 0) },
            effectsRevision: effectsRevision.map { bound($0, 0...PhotoFilmEffects.currentRevision, 0) },
            frameFraction: frameFraction.map { bound($0, 0.01...1, 1) },
            filmSharpness: filmSharpness.map { bound($0, 0...100, 0) },
            filmGrain: filmGrain.map { bound($0, 0...100, 0) },
            pushProcessing: pushProcessing.map { bound($0, PhotoFilmPush.range, 0) },
            shootingExposure: shootingExposure.map { bound($0, PhotoFilmShootingExposure.range, 0) },
            emulsionMTF: bound(emulsionMTF, 0...100, 0),
            paperScatter: bound(paperScatter, 0...100, 0),
            paperWhite: bound(paperWhite, 80...100, 100),
            paperDensityOffset: bound(paperDensityOffset, -1...1, 0),
            reciprocityAmount: bound(reciprocityAmount, 0...100, 0),
            exposureSeconds: bound(exposureSeconds, 0.0001...3600, 1),
            reciprocityData: reciprocityData.map { bound($0, 0...100, 0) },
            dyeFading: dyeFading.map { bound($0, PhotoFilmFading.range, 0) },
            fadingHumidity: fadingHumidity.map { bound($0, PhotoFilmFading.humidityRange, 100) },
            displayLight: displayLight.map { bound($0, PhotoFilmFading.displayRange, 0) },
            scanDodging: scanDodging.map { bound($0, 0...100, 0) },
            scanBalance: scanBalance.map { bound($0, 0...100, 0) },
            scanSharpness: scanSharpness.map { bound($0, 0...100, 0) },
            frameVariation: frameVariation.map { bound($0, 0...1, 0) },
            frameSeed: frameSeed,
            filmDust: filmDust.map { bound($0, 0...100, 0) },
            filmScratches: filmScratches.map { bound($0, 0...100, 0) },
            dustPattern: dustPattern.map { bound($0, 1...100, 1) },
            expiredYears: expiredYears.map { bound($0, PhotoFilmExpiry.range, 0) },
            flashExposure: flashExposure.map { bound($0, 0...100, 0) },
            flashColor: flashColor.map { bound($0, -100...100, 0) },
            takingLight: takingLight.map { bound($0, -100...100, 0) },
            lightLeak: lightLeak.map { bound($0, 0...100, 0) },
            lightLeakPosition: lightLeakPosition.map { bound($0, 0...360, PhotoFilmLightLeak.defaultPosition) },
            lightLeakSpread: lightLeakSpread.map { bound($0, 0...100, PhotoFilmLightLeak.defaultSpread) },
            halationBase: bound(halationBase, 0...100, 50),
            halationRing: halationRing.map { bound($0, 0...100, 0) },
            tonerAmount: tonerAmount.map { bound($0, 0...100, 100) },
            printToner: printToner,
            baseTint: baseTint,
            baseTintAmount: baseTintAmount.map { bound($0, 0...100, 100) },
            silverRetention: bound(silverRetention, -100...100, 0),
            developerTemperature: bound(developerTemperature, 10...40, 20),
            developerActivity: bound(developerActivity, 20...200, 100),
            developerChemistry: developerChemistry.clamped(),
            highlightProtectionEnabled: highlightProtectionEnabled,
            modernFilmExposureEnabled: modernFilmExposureEnabled,
            grainMode: grainMode,
            grainSize: bound(grainSize, 0.5...4, 1),
            grainClumping: bound(grainClumping, 0...100),
            grainChroma: bound(grainChroma, 0...100),
            bloomAmount: bound(bloomAmount, 0...100),
            bloomRadius: bound(bloomRadius, 0.05...2, 0.4),
            bloomThreshold: bound(bloomThreshold, 0...100, 75),
            halationAmount: bound(halationAmount, 0...100),
            halationRadius: bound(halationRadius, 0.01...0.3, 0.1),
            halationThreshold: bound(halationThreshold, 0...100, 75),
            monochromeFilter: monochromeFilter,
            monochromeFilterStrength: bound(monochromeFilterStrength, 0...100, 100),
            colorModel: colorModel,
            printExposure: bound(printExposure, Self.printExposureRange),
            printExposureHighlights: printExposureHighlights.map { bound($0, Self.printExposureRange) },
            printExposureMidtones: printExposureMidtones.map { bound($0, Self.printExposureRange) },
            printExposureShadows: printExposureShadows.map { bound($0, Self.printExposureRange) },
            // Disabled: retain the Codable field for legacy recipes, but never activate it.
            deepShadowAmount: 0,

            printContrast: bound(printContrast, 0...100, 50),
            printIlluminant: printIlluminant, viewIlluminant: viewIlluminant,
            developmentAmount: bound(developmentAmount, 0...100),
            developmentTime: bound(developmentTime, 0...100, 50),
            developmentDiffusion: bound(developmentDiffusion, 0.02...1, 0.15),
            developmentAgitation: bound(developmentAgitation, 0...100, 50),
            scannerProfile: scannerProfile,
            scannerIlluminant: scannerIlluminant,
            scanExposure: bound(scanExposure, -4...4, 0),
            scanContrast: bound(scanContrast, 0...100, 50),
            scanSaturation: bound(scanSaturation, 0...100, 50),
            scanDensityCorrection: bound(scanDensityCorrection, 0...100, 100),
            scanFlare: bound(scanFlare, 0...100, 0),
            scanMidtoneWarmth: bound(scanMidtoneWarmth, -100...100, 0),
            scanHighlightWarmth: bound(scanHighlightWarmth, -100...100, 0)
        )
    }

    enum CodingKeys: String, CodingKey {
        case scannerSource = "scanner_source"
        case paperProfile = "paper_profile"
        case layerResponse = "layer_response"
        case couplerAmount = "coupler_amount"
        case couplerRadius = "coupler_radius"
        case filmWidthMM = "film_width_mm"
        case grainDistribution = "grain_distribution"
        case grainLayering = "grain_layering"
        case interimageAmount = "interimage_amount"
        case layerCalibration = "layer_calibration"
        case colorRevision = "color_revision"
        case effectsRevision = "effects_revision"
        case frameFraction = "frame_fraction"
        case filmSharpness = "film_sharpness"
        case filmGrain = "film_grain"
        case pushProcessing = "push_processing"
        case shootingExposure = "shooting_exposure"
        case emulsionMTF = "emulsion_mtf"
        case paperScatter = "paper_scatter"
        case paperWhite = "paper_white"
        case paperDensityOffset = "paper_density_offset"
        case reciprocityAmount = "reciprocity_amount"
        case exposureSeconds = "exposure_seconds"
        case reciprocityData = "reciprocity_data"
        case dyeFading = "dye_fading"
        case fadingHumidity = "fading_humidity"
        case displayLight = "display_light"
        case scanDodging = "scan_dodging"
        case scanBalance = "scan_balance"
        case scanSharpness = "scan_sharpness"
        case frameVariation = "frame_variation"
        case frameSeed = "frame_seed"
        case filmDust = "film_dust"
        case filmScratches = "film_scratches"
        case dustPattern = "dust_pattern"
        case expiredYears = "expired_years"
        case flashExposure = "flash_exposure"
        case flashColor = "flash_color"
        case takingLight = "taking_light"
        case lightLeak = "light_leak"
        case lightLeakPosition = "light_leak_position"
        case lightLeakSpread = "light_leak_spread"
        case halationBase = "halation_base"
        case halationRing = "halation_ring"
        case tonerAmount = "toner_amount"
        case printToner = "print_toner"
        case baseTint = "base_tint"
        case baseTintAmount = "base_tint_amount"
        case silverRetention = "silver_retention"
        case developerTemperature = "developer_temperature"
        case developerActivity = "developer_activity"
        case developerChemistry = "developer_chemistry"

        case grainMode = "grain_mode"
        case grainSize = "grain_size"
        case grainClumping = "grain_clumping"
        case grainChroma = "grain_chroma"
        case bloomAmount = "bloom_amount"
        case bloomRadius = "bloom_radius"
        case bloomThreshold = "bloom_threshold"
        case halationAmount = "halation_amount"
        case halationRadius = "halation_radius"
        case halationThreshold = "halation_threshold"
        case monochromeFilter = "monochrome_filter"
        case monochromeFilterStrength = "monochrome_filter_strength"
        case colorModel = "color_model"
        case printExposure = "print_exposure"
        case printExposureHighlights = "print_exposure_highlights"
        case printExposureMidtones = "print_exposure_midtones"
        case printExposureShadows = "print_exposure_shadows"
        case deepShadowAmount = "deep_shadow_amount"

        case printContrast = "print_contrast"
        case printIlluminant = "print_illuminant"
        case viewIlluminant = "view_illuminant"
        case developmentAmount = "development_amount"
        case developmentTime = "development_time"
        case developmentDiffusion = "development_diffusion"
        case developmentAgitation = "development_agitation"
        case scannerProfile = "scanner_profile"
        case scannerIlluminant = "scanner_illuminant"
        case scanExposure = "scan_exposure"
        case scanContrast = "scan_contrast"
        case scanSaturation = "scan_saturation"
        case scanDensityCorrection = "scan_density_correction"
        case scanFlare = "scan_flare"
        case scanMidtoneWarmth = "scan_midtone_warmth"
        case scanHighlightWarmth = "scan_highlight_warmth"
    }

    public init(from decoder: Decoder) throws {
        try self.init(from: decoder, developerDefaults: .neutral)
    }

    /// A recipe/store with a known stock can fill only the missing chemistry fields.
    public init(from decoder: Decoder, developerDefaults: PhotoDeveloperSettings) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let chemistry: PhotoDeveloperSettings
        if values.contains(.developerChemistry), !(try values.decodeNil(forKey: .developerChemistry)) {
            chemistry = try PhotoDeveloperSettings(from: values.superDecoder(forKey: .developerChemistry), defaults: developerDefaults)
        } else { chemistry = developerDefaults }
        self.init(
            scannerSource: try values.decodeIfPresent(ScannerSource.self, forKey: .scannerSource) ?? .film,
            paperProfile: try values.decodeIfPresent(PaperProfile.self, forKey: .paperProfile) ?? .reference,
            layerResponse: try values.decodeIfPresent(Double.self, forKey: .layerResponse) ?? 0,
            couplerAmount: try values.decodeIfPresent(Double.self, forKey: .couplerAmount) ?? 0,
            couplerRadius: try values.decodeIfPresent(Double.self, forKey: .couplerRadius) ?? 0.1,
            filmWidthMM: try values.decodeIfPresent(Double.self, forKey: .filmWidthMM) ?? 36,
            grainDistribution: try values.decodeIfPresent(Double.self, forKey: .grainDistribution) ?? 0,
            grainLayering: try values.decodeIfPresent(Double.self, forKey: .grainLayering),
            interimageAmount: try values.decodeIfPresent(Double.self, forKey: .interimageAmount),
            layerCalibration: try values.decodeIfPresent(Double.self, forKey: .layerCalibration),
            colorRevision: try values.decodeIfPresent(Double.self, forKey: .colorRevision),
            effectsRevision: try values.decodeIfPresent(Double.self, forKey: .effectsRevision),
            frameFraction: try values.decodeIfPresent(Double.self, forKey: .frameFraction),
            filmSharpness: try values.decodeIfPresent(Double.self, forKey: .filmSharpness),
            filmGrain: try values.decodeIfPresent(Double.self, forKey: .filmGrain),
            pushProcessing: try values.decodeIfPresent(Double.self, forKey: .pushProcessing),
            shootingExposure: try values.decodeIfPresent(Double.self, forKey: .shootingExposure),
            emulsionMTF: try values.decodeIfPresent(Double.self, forKey: .emulsionMTF) ?? 0,
            paperScatter: try values.decodeIfPresent(Double.self, forKey: .paperScatter) ?? 0,
            paperWhite: try values.decodeIfPresent(Double.self, forKey: .paperWhite) ?? 100,
            paperDensityOffset: try values.decodeIfPresent(Double.self, forKey: .paperDensityOffset) ?? 0,
            reciprocityAmount: try values.decodeIfPresent(Double.self, forKey: .reciprocityAmount) ?? 0,
            exposureSeconds: try values.decodeIfPresent(Double.self, forKey: .exposureSeconds) ?? 1,
            reciprocityData: try values.decodeIfPresent(Double.self, forKey: .reciprocityData),
            dyeFading: try values.decodeIfPresent(Double.self, forKey: .dyeFading),
            fadingHumidity: try values.decodeIfPresent(Double.self, forKey: .fadingHumidity),
            displayLight: try values.decodeIfPresent(Double.self, forKey: .displayLight),
            scanDodging: try values.decodeIfPresent(Double.self, forKey: .scanDodging),
            scanBalance: try values.decodeIfPresent(Double.self, forKey: .scanBalance),
            scanSharpness: try values.decodeIfPresent(Double.self, forKey: .scanSharpness),
            frameVariation: try values.decodeIfPresent(Double.self, forKey: .frameVariation),
            frameSeed: try values.decodeIfPresent(UInt32.self, forKey: .frameSeed),
            filmDust: try values.decodeIfPresent(Double.self, forKey: .filmDust),
            filmScratches: try values.decodeIfPresent(Double.self, forKey: .filmScratches),
            dustPattern: try values.decodeIfPresent(Double.self, forKey: .dustPattern),
            expiredYears: try values.decodeIfPresent(Double.self, forKey: .expiredYears),
            flashExposure: try values.decodeIfPresent(Double.self, forKey: .flashExposure),
            flashColor: try values.decodeIfPresent(Double.self, forKey: .flashColor),
            takingLight: try values.decodeIfPresent(Double.self, forKey: .takingLight),
            lightLeak: try values.decodeIfPresent(Double.self, forKey: .lightLeak),
            lightLeakPosition: try values.decodeIfPresent(Double.self, forKey: .lightLeakPosition),
            lightLeakSpread: try values.decodeIfPresent(Double.self, forKey: .lightLeakSpread),
            halationBase: try values.decodeIfPresent(Double.self, forKey: .halationBase) ?? 50,
            halationRing: try values.decodeIfPresent(Double.self, forKey: .halationRing),
            tonerAmount: try values.decodeIfPresent(Double.self, forKey: .tonerAmount),
            printToner: try values.decodeIfPresent(PrintToner.self, forKey: .printToner),
            baseTint: try values.decodeIfPresent(BaseTint.self, forKey: .baseTint),
            baseTintAmount: try values.decodeIfPresent(Double.self, forKey: .baseTintAmount),
            silverRetention: try values.decodeIfPresent(Double.self, forKey: .silverRetention) ?? 0,
            developerTemperature: try values.decodeIfPresent(Double.self, forKey: .developerTemperature) ?? 20,
            developerActivity: try values.decodeIfPresent(Double.self, forKey: .developerActivity) ?? 100,
            developerChemistry: chemistry,
            grainMode: try values.decodeIfPresent(GrainMode.self, forKey: .grainMode) ?? .legacy,
            grainSize: try values.decodeIfPresent(Double.self, forKey: .grainSize) ?? 1,
            grainClumping: try values.decodeIfPresent(Double.self, forKey: .grainClumping) ?? 0,
            grainChroma: try values.decodeIfPresent(Double.self, forKey: .grainChroma) ?? 0,
            bloomAmount: try values.decodeIfPresent(Double.self, forKey: .bloomAmount) ?? 0,
            bloomRadius: try values.decodeIfPresent(Double.self, forKey: .bloomRadius) ?? 0.4,
            bloomThreshold: try values.decodeIfPresent(Double.self, forKey: .bloomThreshold) ?? 75,
            halationAmount: try values.decodeIfPresent(Double.self, forKey: .halationAmount) ?? 0,
            halationRadius: try values.decodeIfPresent(Double.self, forKey: .halationRadius) ?? 0.1,
            halationThreshold: try values.decodeIfPresent(Double.self, forKey: .halationThreshold) ?? 75,
            monochromeFilter: try values.decodeIfPresent(MonochromeFilter.self, forKey: .monochromeFilter) ?? .none,
            monochromeFilterStrength: try values.decodeIfPresent(Double.self, forKey: .monochromeFilterStrength) ?? 100,
            colorModel: try values.decodeIfPresent(ColorModel.self, forKey: .colorModel) ?? .analytic,
            printExposure: try values.decodeIfPresent(Double.self, forKey: .printExposure) ?? 0,
            printExposureHighlights: try values.decodeIfPresent(Double.self, forKey: .printExposureHighlights),
            printExposureMidtones: try values.decodeIfPresent(Double.self, forKey: .printExposureMidtones),
            printExposureShadows: try values.decodeIfPresent(Double.self, forKey: .printExposureShadows),
            deepShadowAmount: try values.decodeIfPresent(Double.self, forKey: .deepShadowAmount) ?? 0,

            printContrast: try values.decodeIfPresent(Double.self, forKey: .printContrast) ?? 50,
            printIlluminant: try values.decodeIfPresent(Illuminant.self, forKey: .printIlluminant) ?? .reference,
            viewIlluminant: try values.decodeIfPresent(Illuminant.self, forKey: .viewIlluminant) ?? .reference,
            developmentAmount: try values.decodeIfPresent(Double.self, forKey: .developmentAmount) ?? 0,
            developmentTime: try values.decodeIfPresent(Double.self, forKey: .developmentTime) ?? 50,
            developmentDiffusion: try values.decodeIfPresent(Double.self, forKey: .developmentDiffusion) ?? 0.15,
            developmentAgitation: try values.decodeIfPresent(Double.self, forKey: .developmentAgitation) ?? 50,
            scannerProfile: try values.decodeIfPresent(ScannerProfile.self, forKey: .scannerProfile) ?? .off,
            scannerIlluminant: try values.decodeIfPresent(Illuminant.self, forKey: .scannerIlluminant) ?? .reference,
            scanExposure: try values.decodeIfPresent(Double.self, forKey: .scanExposure) ?? 0,
            scanContrast: try values.decodeIfPresent(Double.self, forKey: .scanContrast) ?? 50,
            scanSaturation: try values.decodeIfPresent(Double.self, forKey: .scanSaturation) ?? 50,
            scanDensityCorrection: try values.decodeIfPresent(Double.self, forKey: .scanDensityCorrection) ?? 100,
            scanFlare: try values.decodeIfPresent(Double.self, forKey: .scanFlare) ?? 0,
            scanMidtoneWarmth: try values.decodeIfPresent(Double.self, forKey: .scanMidtoneWarmth) ?? 0,
            scanHighlightWarmth: try values.decodeIfPresent(Double.self, forKey: .scanHighlightWarmth) ?? 0
        )
    }
}

/// 印相配方只改紙材並將掃描來源設為相片；保留底掃開關與風格；結果以既有欄位儲存，沒有額外配方版本依賴。
public enum PhotoPrintRecipe: String, CaseIterable, Sendable {
    case reference, glossy, matte, warmFiber

    public var title: String {
        switch self {
        case .reference: return "底片預設"
        case .glossy: return "亮面印相"
        case .matte: return "霧面柔階"
        case .warmFiber: return "暖調纖維"
        }
    }

    public var paperProfile: PhotoFilmEffects.PaperProfile {
        switch self {
        case .reference: return .reference
        case .glossy: return .glossy
        case .matte: return .matte
        case .warmFiber: return .warmFiber
        }
    }
    public var scatter: Double {
        switch self { case .reference: return 0; case .glossy: return 4; case .matte: return 22; case .warmFiber: return 14 }
    }
    public var white: Double {
        switch self { case .reference, .glossy: return 100; case .matte: return 96; case .warmFiber: return 94 }
    }
    public var densityOffset: Double { 0 }

    public static func supports(_ stock: PhotoFilmStock?) -> Bool {
        guard let stock else { return false }
        return !stock.isReversal
    }

    public func applying(to effects: PhotoFilmEffects, stock: PhotoFilmStock?) -> PhotoFilmEffects {
        guard Self.supports(stock) else { return effects }
        var result = effects
        result.scannerSource = .paper
        result.paperScatter = scatter
        result.paperWhite = white
        result.paperDensityOffset = densityOffset
        return result
    }
}
