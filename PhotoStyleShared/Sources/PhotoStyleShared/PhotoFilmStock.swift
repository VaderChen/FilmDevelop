import Foundation

/// Independently designed film-inspired profiles, not manufacturer-calibrated
/// measurements or licensed reproductions. IDs remain stable in saved styles.
public enum PhotoFilmStock: String, CaseIterable, Codable, Sendable {
    case filmPortra160, filmPortra400, filmPortra800, filmEktar100
    case filmVision50D, filmVision250D, filmVision200T, filmVision500T
    case filmEktachrome100, filmVelvia50, filmProvia100F
    case filmHP5, filmFP4, filmOrtho80, filmSFX200, filmInfrared400
    case filmBleachBypass, filmCrossProcess
    case filmGold200, filmCineStill800T, filmPolaroidSX70, filmDelta3200, filmLomoPurple
    case filmKodachrome64, filmPro400H, filmSuperia400, filmTriX400, filmAcros100, filmPhoenix200, filmAerochrome
    case filmAstia100F, filmTechnicolor, filmTechnicolorTwoColor, filmRedscale, filmCollodion
    case filmReala100, filmDoubleX, filmTMax400
    case filmVelvia100, filmEternaVivid160, filmSuperia1600, filmTMax100
    case filmVerita200D, filmEktachrome7239, filmUltra100, filmScala200
    case filmVista200, filmAutochrome, filmDufaycolor
    case filmPolaroidSpectra, filmInstax, filmPolaroid669
    case filmTechnicalPan, filmCyanotype, filmAlbumen, filmAgfacolor
    case filmHighSpeedInfrared
    case filmEktachrome64T
    case filmEastman5247, filmEastman5248
    case filmEktachrome100VS, filmPortra400BW, filmTMaxP3200
    case filmEktachromeP1600, filmPolaroid667, filmPolaroid55
    case filmRecording2475, filmKonicaInfrared750
    case filmPolaroid600
    case filmPortraitXPS160, filmUltra50, filmNeopan1600
    case filmKodalith, filmCommercial, filmLomoTurquoise, filmLomoMetropolis
    case filmSwitchAzure
    case filmPalladium
    case filmPaget
    case filmSolarization
    case filmKodachrome1940
    case filmPrint1970
    case filmEastmanPrint

    public var title: String { descriptor.title }
    public var subtitle: String { descriptor.subtitle }
    public var family: String {
        switch self {
        case .filmPortra160, .filmPortra400, .filmPortra800, .filmEktar100, .filmGold200,
             .filmPro400H, .filmSuperia400, .filmPhoenix200, .filmReala100, .filmSuperia1600,
             .filmUltra100, .filmVista200, .filmPortraitXPS160, .filmUltra50: return "negative"
        case .filmVision50D, .filmVision250D, .filmVision200T, .filmVision500T, .filmCineStill800T,
             .filmEternaVivid160, .filmVerita200D, .filmEastman5247, .filmEastman5248: return "cinema"
        case .filmEktachrome100, .filmVelvia50, .filmVelvia100, .filmProvia100F, .filmKodachrome64, .filmKodachrome1940, .filmAerochrome,
             .filmAstia100F, .filmEktachrome7239, .filmEktachrome64T, .filmEktachrome100VS, .filmEktachromeP1600: return "reversal"
        case .filmHP5, .filmFP4, .filmOrtho80, .filmSFX200, .filmInfrared400, .filmDelta3200,
             .filmTriX400, .filmAcros100, .filmCollodion, .filmDoubleX, .filmTMax400, .filmTMax100,
             .filmScala200, .filmTechnicalPan, .filmHighSpeedInfrared, .filmPortra400BW, .filmTMaxP3200,
             .filmRecording2475, .filmKonicaInfrared750, .filmNeopan1600, .filmKodalith, .filmCommercial, .filmSolarization: return "monochrome"
        case .filmBleachBypass, .filmCrossProcess, .filmLomoPurple, .filmLomoTurquoise, .filmLomoMetropolis, .filmSwitchAzure,
             .filmTechnicolor, .filmTechnicolorTwoColor, .filmRedscale, .filmAutochrome, .filmDufaycolor, .filmPaget, .filmCyanotype, .filmAlbumen, .filmPalladium, .filmAgfacolor, .filmPrint1970, .filmEastmanPrint: return "creative"
        case .filmPolaroidSX70, .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid667, .filmPolaroid55, .filmPolaroid600: return "instant"
        }
    }
    public var familyTitle: String {
        switch family {
        case "negative": return "彩色負片"
        case "cinema": return "電影負片"
        case "reversal": return "彩色反轉片"
        case "monochrome": return "黑白底片"
        case "instant": return "即影即有"
        default: return "特殊底片／製程"
        }
    }
    /// 黑白撕拉片在介面上歸在「即影即有」，影像仍是單色的銀。
    public var isMonochrome: Bool { family == "monochrome" || self == .filmPolaroid667 || self == .filmPolaroid55 }
    /// 直接沖成正片的黑白底片：銀留在暗部，與負片相反。黑白撕拉片的銀由負片轉印到相紙上，同樣集中在暗部。
    var isMonochromeReversal: Bool { self == .filmScala200 || self == .filmPolaroid667 || self == .filmPolaroid55 }
    /// 以彩色負片的 C-41 藥水沖洗的黑白片：銀在漂白定影時洗掉，影像由染料組成，沖洗反應、灰霧與顆粒都屬於彩色負片。
    var isChromogenic: Bool { self == .filmPortra400BW }
    /// 「專業相紙」指的是彩色相紙。一般黑白片用 Multigrade；Kodak F-4012 說明 Portra 400BW 是為印在彩色相紙上設計的。
    public var printsOnColorPaper: Bool { !isMonochrome || isChromogenic }
    /// 掃描的亮部以彩色相紙為準（見 PhotoFilmScanner.Highlight）：以 C-41 沖洗、設計來印在 RA-4 相紙上的底片。
    /// 電影負片印在拷貝片上本來就較暗，黑白片的掃描已與黑白相紙一致；LomoChrome 與 Switch Azure 直接對照實拍求解。
    var scansLikeColorPaper: Bool { family == "negative" || isChromogenic || self == .filmCineStill800T }
    /// 加色法：單一黑白乳劑隔著彩色濾色片網屏拍攝，沖成正片後再隔著同一片網屏觀看。
    var isAdditive: Bool { self == .filmAutochrome || self == .filmDufaycolor || self == .filmPaget }
    /// 成品就是正片：不經印相，也沒有負片片基可反解。
    public var isReversal: Bool { family == "reversal" || isMonochromeReversal || isAdditive || (family == "instant" && self != .filmPolaroidSX70) || isContactPrint || isPrintedNegative }
    /// 彩色負片與電影正片合成一條曲線：成品是正片，拍攝與保存的仍是負片，印片時會重新平衡中灰。
    var isPrintedNegative: Bool { self == .filmAgfacolor }
    /// 黑白負片接觸印在自製相紙上；顏色來自色料本身，三層沒有感色的分別。
    var isContactPrint: Bool { self == .filmCyanotype || self == .filmAlbumen || self == .filmPalladium }
    /// 拍在玻璃板上的製程；蛋白相紙由濕版底版接觸印製。
    var isGlassPlate: Bool { self == .filmCollodion || self == .filmAlbumen || self == .filmAutochrome || self == .filmPaget }
    /// 成品就是拍攝的那張底片，沒有印片或掃描可以重新平衡中灰。SX-70 沿用負片的算圖方式，但實際上是直接觀看的相片。
    var isViewedDirectly: Bool { self == .filmPolaroidSX70 || (isReversal && !isPrintedNegative && !isContactPrint) }
    /// 漏光由片基照進來時會帶顏色：感紅層最靠近片基，感藍層在黃色濾層之後。
    /// 其他構造得到中性的光：加色乾版的乳劑外側沒有濾色片，即影即有只能由正面感光，特藝彩色拍在黑白底片上，
    /// 紅外假色片的三層都感藍光且沒有黃色濾層；反裝底片已經由片基感光，換算見 PhotoFilmLayerMapping.redscale。
    var isRedNearestBase: Bool {
        !isMonochrome && !isAdditive && !isContactPrint && family != "instant"
            && ![.filmTechnicolor, .filmTechnicolorTwoColor, .filmAerochrome, .filmRedscale].contains(self)
    }
    /// 灰塵擋住光線時成品變黑的正片；負片、由負片印製的相片與即影即有則變白。
    var showsDustDark: Bool { isReversal && !isContactPrint && !isPrintedNegative && family != "instant" }
    /// 能放進放大機的彩色幻燈片。即影即有與接觸印相本身就是相片；黑白幻燈片沒有對應的彩色相紙。
    public var isTransparency: Bool { isReversal && !isMonochrome && family != "instant" && !isContactPrint }
    /// 有沒有自己或同級底片的清晰度與長時間曝光資料；沒有時對應的調整不起作用，介面依此停用。
    public var supportsFilmSharpness: Bool { PhotoFilmSharpness.measured(self) != nil }
    public var supportsReciprocityData: Bool { PhotoFilmReciprocity.nodes(self) != nil }
    /// 能否模擬拍攝光線與底片設定不符的偏色。
    public var supportsTakingLight: Bool { PhotoFilmTakingLight.applies(to: self) }
    public var supportsDyeFading: Bool { PhotoFilmFading.applies(to: self) }
    public var supportsExpiry: Bool { PhotoFilmExpiry.applies(to: self) }
    /// 感光層校正：紅外線意象片的感色是刻意設計的，沒有可校正的資料；接觸印相的三層是同一張負片，沒有層間差異。
    public var supportsLayerCalibration: Bool { self != .filmInfrared400 && !isContactPrint }
    /// 有修訂過的彩度與灰階偏色；其餘片種沒有新舊之分。
    public var supportsColorRevision: Bool { PhotoFilmColorRevision.applies(to: self) }
    /// 成品顏色直接隨沖洗溫度改變，不需要另外開啟顯影效果。
    public var respondsToTemperature: Bool { PhotoFilmTemperature.response(self, celsius: 20) != nil }
    /// 黑白幻燈片、染料成像的黑白片與接觸印相沿用原本的顆粒分配，「底片顆粒特性」不起作用；Autochrome 由它控制澱粉粒的色斑。
    public var supportsFilmGrain: Bool { PhotoFilmGrain.layers(self) != nil || self == .filmAutochrome || (isMonochrome && !isMonochromeReversal && !isChromogenic) }
    /// 能否以增感或減感沖洗。即影即有、濕版、特藝彩色、反裝底片、接觸印相與 Agfacolor 沒有對應的沖洗方式；
    /// Kodalith 的影調範圍只有約兩級，少曝光一級就全黑，沒有增感的餘地；HARMAN 不建議 Switch Azure 增減感；早期 Kodachrome 只由柯達以固定流程沖洗；中途曝光的顯影時間是固定的。
    public var supportsShootingExposure: Bool { PhotoFilmShootingExposure.applies(to: self) }
    public var supportsPushProcessing: Bool {
        switch self {
        case .filmPolaroidSX70, .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid667, .filmPolaroid55, .filmPolaroid600, .filmCollodion, .filmTechnicolor, .filmTechnicolorTwoColor, .filmRedscale,
             .filmAutochrome, .filmDufaycolor, .filmPaget, .filmCyanotype, .filmAlbumen, .filmPalladium, .filmAgfacolor, .filmKodalith, .filmSwitchAzure, .filmSolarization, .filmKodachrome1940: return false
        default: return true
        }
    }
    public var palette: [String] { descriptor.palette.map { "#" + $0 } }
    public var defaultGrain: Double { descriptor.grain }
    /// 新選用時的風格強度。假色、歷史製程與原片各半會兩者皆非，因此以完整底片為起點；其餘沿用 50（底片與原片各半）。
    public var defaultStrength: Double {
        switch self {
        case .filmHighSpeedInfrared, .filmKonicaInfrared750, .filmKodalith, .filmLomoPurple, .filmLomoTurquoise, .filmLomoMetropolis,
             .filmSwitchAzure, .filmSolarization, .filmKodachrome1940, .filmPrint1970, .filmEastmanPrint: return 100
        default: return strengthAnchor
        }
    }
    /// 算圖時由「原片混入底片」改為「底片本身淡化」的強度。它決定已儲存照片的結果，片種發行後不可更改；要換起點只改 defaultStrength。
    /// 黑白片取 50：50 以上維持黑白、只淡化影調，低於 50 才會帶回原片的顏色。
    public var strengthAnchor: Double {
        switch self {
        case .filmAerochrome, .filmTechnicolor, .filmTechnicolorTwoColor, .filmRedscale, .filmCollodion,
             .filmAutochrome, .filmDufaycolor, .filmPaget, .filmCyanotype, .filmAlbumen, .filmPalladium, .filmAgfacolor: return 100
        default: return 50
        }
    }
    public var defaultEffects: PhotoFilmEffects {
        var effects = PhotoFilmEffects(
            grainMode: .emulsion, grainSize: descriptor.size,
            grainClumping: descriptor.clumping, grainChroma: isMonochrome || self == .filmAutochrome || isContactPrint ? 0 : 22, // 只有一層黑白乳劑的彩色片也是中性銀粒
            bloomAmount: 0, halationAmount: 0, colorModel: .spectral,
            developmentAmount: family == "cinema" ? 16 : (isMonochrome ? 12 : 8)
        )
        switch self {
        case .filmCineStill800T:
            // 降低抗暈並同步回收強度，避免返照能量無意間加倍。
            effects.halationBase = 35
            effects.halationAmount = 28; effects.halationRadius = 0.14
            effects.bloomAmount = 6
        case .filmPolaroidSX70:
            effects.bloomAmount = 12; effects.bloomRadius = 0.55
            effects.developmentAmount = 4
            effects.filmWidthMM = 79 // Time-Zero 的畫面為 7.9 × 7.9 公分
        case .filmDelta3200:
            effects.developmentAmount = 20
        case .filmPhoenix200:
            // 原廠資料：片基只有有限的抗暈層，亮部周圍會出現明顯紅暈。
            effects.halationBase = 40
            effects.halationAmount = 24; effects.halationRadius = 0.14; effects.halationRing = 30
            effects.interimageAmount = 15
        case .filmSwitchAzure:
            // 設計值：公開實拍的強光邊緣有柔和的光暈，程度比 Phoenix 輕。
            effects.halationBase = 60
            effects.halationAmount = 12; effects.halationRadius = 0.14
        case .filmHighSpeedInfrared:
            // Kodak F-13：日光攝影建議加 25 號紅濾鏡。這款底片沒有抗暈層，MTF 在低頻只剩 75%，
            // 代表約四分之一的光散到影像之外；以下的強度讓亮部的返照正好占這個比例。
            effects.monochromeFilter = .red; effects.monochromeFilterStrength = 100
            effects.halationBase = 0; effects.halationThreshold = 40
            effects.halationAmount = 26; effects.halationRing = 100
        // 原廠的標準拍攝條件是加紅濾鏡（Kenko R-1）；這款底片有抗暈層，沒有 HIE 的光暈。
        case .filmKonicaInfrared750: effects.monochromeFilter = .red; effects.monochromeFilterStrength = 100
        case .filmPro400H: effects.interimageAmount = 35
        case .filmReala100: effects.interimageAmount = 35
        // 富士自述比一般電影負片更鮮豔：印在 2383 上的平均彩度須高於 VISION3。
        case .filmEternaVivid160: effects.interimageAmount = 75
        // E-6 反轉片：原廠曲線與染料單獨算出的彩度已接近或高於 US5576158 量測 18 款市售片的平均（紅 0.83、膚 0.85），
        // Astia、E100、Velvia 100 與 64T（紅 0.91、膚 0.87）不再加；7239 取 25，落在平均與上限（1.02、1.08）之間。
        case .filmEktachrome7239: effects.interimageAmount = 25
        // Tim Parkin 以同一場景拍攝並用校色的滾筒掃描比較各款底片：由其中幾款的掃描反推場景，再預測另一款，
        // Velvia 100、Astia、E100 以 0 最接近，Velvia 50 在 50～70 之間誤差幾乎相同，Provia 約 60～75 最接近；25 時偏光藍天只有實拍的 0.75 倍。
        case .filmVelvia50: effects.interimageAmount = 50
        case .filmProvia100F: effects.interimageAmount = 65
        // K-14 沖洗沒有可用的量測；估計值，讓平均彩度落在 Provia 100F 與 Velvia 50 之間。
        case .filmKodachrome64, .filmKodachrome1940: effects.interimageAmount = 60
        // 柯達自述飽和度高於 VISION3：印在 2383 上須高於同為日光片的 250D。
        case .filmVerita200D: effects.interimageAmount = 90
        // 設計值：以量測的 VISION2、VISION3 印在 2383 上的彩度比對，柯達電影負片的層間效應約需 75；5247 早了一個世代，取 60。
        case .filmEastman5247: effects.interimageAmount = 60
        case .filmPrint1970:
            // 成品是放了約五十年的相片，不是負片。相紙與褪色依原廠量測；層間效應、片幅（126 傻瓜相機）與紙面散射沒有資料，為設計值。
            effects.interimageAmount = 30
            effects.filmWidthMM = 28
            effects.scannerSource = .paper; effects.paperProfile = .professional; effects.paperScatter = 10
            effects.dyeFading = 50; effects.fadingHumidity = 25 // 實物掃描的白點多半只有微黃
        case .filmEastmanPrint:
            // 成品是放了約三十年的電影拷貝；負片沿用 5247。拷貝片的染料光譜與曲線取後來的 2383，褪色速率才是 1982 年以前的量測。
            effects.interimageAmount = 60
            effects.scannerSource = .paper; effects.paperProfile = .cinema
            effects.dyeFading = 30; effects.fadingHumidity = 0
        case .filmEastman5248, .filmVision50D, .filmVision250D, .filmVision200T, .filmVision500T: effects.interimageAmount = 75
        // 染料、感光光譜與灰階曲線都和 E100 幾乎相同，原廠自述「最鮮豔」的彩度只能來自層間效應。
        // 上述同場景掃描以 50～60 最接近；90 時藍、綠比實拍濃約 15%。
        case .filmEktachrome100VS: effects.interimageAmount = 55
        case .filmUltra100: effects.interimageAmount = 50
        // 原廠把 Ultra 50 列為「極高彩度」、Portrait XPS 160 列為「低彩度」；沒有層間效應的數值，兩者為設計值。
        case .filmUltra50: effects.interimageAmount = 90
        case .filmPortraitXPS160: effects.interimageAmount = 15
        case .filmVista200: effects.interimageAmount = 40
        // 9×12 公分玻璃版與 6×9 公分片幅；單一乳劑沒有層間效應。
        case .filmAutochrome: effects.filmWidthMM = 120
        case .filmDufaycolor: effects.filmWidthMM = 84
        case .filmPaget: effects.filmWidthMM = 108 // 3¼×4¼ 英吋的四分之一版
        // 相片就是底片：影像長邊依各款相紙，清晰度由 MTF 決定，不再加柔光。
        case .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid667, .filmPolaroid55, .filmPolaroid600:
            switch self {
            case .filmPolaroidSpectra: effects.filmWidthMM = 92
            case .filmInstax: effects.filmWidthMM = 99
            case .filmPolaroid55: effects.filmWidthMM = 114
            case .filmPolaroid600: effects.filmWidthMM = 79
            default: effects.filmWidthMM = 95
            }
            effects.developmentAmount = 0
        // 大尺寸底片接觸印相，沒有放大；影像直接曬出，沒有銀鹽顯影。
        case .filmCyanotype, .filmAlbumen, .filmPalladium:
            effects.filmWidthMM = 120
            effects.developmentAmount = 0
        // 富士自述以 Superia 為本的 Classic Neg.「飽和度低於標準的 PROVIA」；公開的實拍照片也介於 Portra 與 Ektar 之間。
        // 取 30 左右：24 色卡的平均彩度略低於 Ektar 100，與兩者仍一眼分得出來。
        case .filmSuperia400: effects.interimageAmount = 34
        case .filmSuperia1600: effects.interimageAmount = 30
        case .filmRedscale: effects.interimageAmount = 20
        case .filmCollodion:
            // 大尺寸玻璃版幾乎沒有顆粒；影像銀呈暖褐色。
            effects.filmWidthMM = 120
            effects.printToner = .sepia; effects.tonerAmount = 35
        default: break
        }
        if isGlassPlate {
            // 紅暈預設關閉；開啟時依玻璃板的厚度形成光環。Autochrome 裝片時背後墊黑卡紙，保留抗暈。
            effects.halationRing = 100
            if self != .filmAutochrome { effects.halationBase = 0 }
        }
        let material = materialDefaults
        effects.grainDistribution = material.distribution
        // 有原廠或同級資料的片種直接重現資料表的清晰度，不再疊加藝術柔化。
        if PhotoFilmSharpness.measured(self) == nil { effects.emulsionMTF = material.mtf } else { effects.filmSharpness = 100 }
        // 漂白略過留在片上的銀是中性顆粒，與三層染料各半。紫色與紅外的感色轉換會把三層的差異放大，
        // 分色顆粒因此變成強烈的雜色（中灰的紅色顆粒達 2～4 倍），這兩款預設維持中性顆粒。
        switch self {
        case .filmBleachBypass: effects.filmGrain = 50
        case .filmLomoPurple, .filmAerochrome: effects.filmGrain = 0
        default: effects.filmGrain = 100
        }
        // 有分層顆粒資料的片種，三層原本就完全獨立；修訂後由「彩色比例」控制，100 即為這個狀態。
        if PhotoFilmGrain.layers(self) != nil, effects.filmGrain != 0 { effects.grainChroma = 100 }
        effects.layerResponse = material.layers
        effects.couplerAmount = material.coupler
        if supportsLayerCalibration { effects.layerCalibration = 100 }
        if supportsColorRevision { effects.colorRevision = 100 }
        effects.effectsRevision = PhotoFilmEffects.currentRevision
        effects.frameVariation = 1
        // 互易律失效預設關閉；提高後直接採用這款底片的補償表。
        effects.reciprocityData = 100
        // 這是新增選用時的藝術預設；舊配方解碼不補套片種預設。
        // 保留銀 0 表示不額外疊加，Bleach Bypass 自帶的印片銀密度仍保留。
        // 紙材 reference 保留 SX-70 的低密度；拍攝／沖洗條件沿用中性基準。
        effects.scannerProfile = .neutral
        // 柯達電影負片的層間效應是為了抵銷染料互染而設計；掃描時完全分色再加上層間效應會重複校正，綠葉變成螢光綠。
        // 與量測的「負片印在 2383 上」比較，六款都以 25～50 最接近。
        switch self {
        case .filmVision50D, .filmVision250D, .filmVision200T, .filmVision500T, .filmEastman5247, .filmPrint1970, .filmEastmanPrint, .filmEastman5248: effects.scanDensityCorrection = 35
        // 其餘染料重疊明顯、綠葉過濃的負片取 60：掃描與同一張負片的印片在色度上的平均差距降 1～5（24 色卡），膚色偏黃仍在可接受範圍。
        case .filmSuperia400, .filmSuperia1600, .filmUltra100, .filmUltra50, .filmPortraitXPS160, .filmEktar100, .filmReala100, .filmEternaVivid160, .filmVerita200D:
            effects.scanDensityCorrection = 60
        case .filmVista200: effects.scanDensityCorrection = 70 // 再低會與 VISION3 50D 太接近。
        default: break
        }
        effects.developerChemistry = developerDefaults
        // 完整的原廠曲線已含沖洗反差，不再另外加重。
        if hasMeasuredCurve { effects.developerChemistry.contrast = 1 }
        // Gold 200：原廠曲線只擬合綠感層，紅、藍兩層的反差原是設計值，方向相反，亮部的 b* 達 18。改以公開實拍的近中性色為準
        // （扣除數位相機照片的同一統計）：暗部與中間調偏暖 10～11、亮部 7、接近白色時約 2。
        // 強度 50 時白色仍須保持中性，所以亮部只收到略暖於實拍的程度。只放在新選用的配方；
        // developerDefaults 會補進缺少欄位的舊照片，不能更動。
        if self == .filmGold200 {
            effects.developerChemistry.red = -12; effects.developerChemistry.blue = 16
            effects.scanHighlightWarmth = -10
        }
        return effects
    }
    /// 特性曲線由原廠圖表擬合的反轉片。
    var hasMeasuredCurve: Bool {
        switch self {
        case .filmVelvia50, .filmVelvia100, .filmProvia100F, .filmEktachrome100, .filmKodachrome64, .filmKodachrome1940, .filmAstia100F,
             .filmEktachrome7239, .filmEktachrome64T, .filmEktachrome100VS, .filmScala200, .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmCyanotype, .filmAlbumen, .filmPalladium, .filmAgfacolor,
             .filmEktachromeP1600, .filmPolaroid667, .filmPolaroid55,
             .filmRecording2475, .filmKonicaInfrared750, .filmPolaroid600: return true
        default: return false
        }
    }
    /// 保守的藝術起點，非原廠量測。順序：粒徑分布、解析衰減、色層差異、色層抑制。
    private var materialDefaults: (distribution: Double, mtf: Double, layers: Double, coupler: Double) {
        switch self {
        case .filmPortra160: return (12, 3, 6, 3)
        case .filmPortra400: return (22, 5, 8, 5)
        case .filmPortra800: return (32, 8, 8, 4)
        case .filmEktar100: return (8, 1, 3, 4)
        case .filmVision50D: return (10, 2, 4, 8)
        case .filmVision250D: return (20, 4, 5, 8)
        case .filmVision200T: return (18, 4, 4, 7)
        case .filmVision500T: return (30, 7, 5, 7)
        case .filmEktachrome100: return (12, 2, 3, 0)
        case .filmVelvia50: return (8, 1, 0, 0)
        case .filmProvia100F: return (10, 2, 2, 0)
        case .filmHP5: return (38, 6, 0, 0)
        case .filmFP4: return (16, 3, 0, 0)
        case .filmSolarization: return (10, 2, 0, 0)
        case .filmOrtho80, .filmCommercial: return (12, 2, 0, 0)
        case .filmSFX200: return (26, 5, 0, 0)
        case .filmInfrared400: return (30, 5, 0, 0)
        case .filmBleachBypass: return (32, 5, 0, 0)
        case .filmCrossProcess: return (24, 4, 12, 2)
        case .filmGold200: return (28, 6, 6, 3)
        case .filmCineStill800T: return (36, 8, 4, 5)
        case .filmPolaroidSX70: return (18, 12, 0, 0)
        case .filmDelta3200: return (48, 8, 0, 0)
        case .filmLomoPurple, .filmLomoTurquoise, .filmLomoMetropolis: return (24, 4, 0, 0)
        case .filmKodachrome64: return (10, 1, 2, 0)
        case .filmKodachrome1940: return (14, 4, 2, 0)
        case .filmPro400H: return (20, 4, 5, 0)
        case .filmSuperia400: return (24, 5, 5, 0)
        case .filmTriX400: return (40, 6, 0, 0)
        case .filmAcros100: return (10, 1, 0, 0)
        case .filmPhoenix200: return (38, 8, 6, 0)
        case .filmAerochrome: return (26, 6, 2, 0)
        case .filmAstia100F: return (8, 2, 1, 0)
        case .filmTechnicolor: return (14, 8, 0, 0)
        case .filmTechnicolorTwoColor: return (22, 12, 0, 0)
        case .filmRedscale: return (30, 8, 4, 0)
        case .filmCollodion: return (4, 2, 0, 0)
        case .filmReala100: return (10, 2, 4, 0)
        case .filmSwitchAzure: return (14, 3, 0, 0)
        case .filmDoubleX: return (34, 6, 0, 0)
        case .filmTMax400: return (18, 2, 0, 0)
        case .filmVelvia100: return (8, 1, 0, 0)
        case .filmEternaVivid160: return (14, 3, 4, 0)
        case .filmSuperia1600: return (40, 9, 6, 0)
        case .filmTMax100: return (10, 1, 0, 0)
        case .filmVerita200D: return (20, 4, 4, 8)
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint: return (18, 5, 4, 7)
        case .filmEastman5248: return (16, 4, 4, 7)
        case .filmEktachrome100VS: return (14, 2, 2, 0)
        case .filmPortra400BW: return (18, 3, 0, 0)
        case .filmTMaxP3200, .filmNeopan1600: return (40, 5, 0, 0)
        case .filmRecording2475: return (54, 8, 0, 0)
        case .filmKonicaInfrared750: return (10, 2, 0, 0)
        case .filmEktachrome7239: return (26, 5, 2, 0)
        case .filmEktachrome64T: return (16, 3, 2, 0)
        case .filmUltra100, .filmPortraitXPS160, .filmUltra50: return (12, 2, 4, 0)
        case .filmScala200: return (24, 4, 0, 0)
        case .filmVista200: return (16, 3, 5, 2)
        case .filmAutochrome: return (20, 14, 0, 0)
        case .filmDufaycolor: return (16, 10, 0, 0)
        case .filmPaget: return (14, 14, 0, 0)
        case .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid667, .filmPolaroid55, .filmPolaroid600: return (8, 12, 0, 0)
        case .filmEktachromeP1600: return (34, 6, 2, 0)
        case .filmTechnicalPan, .filmKodalith: return (4, 1, 0, 0)
        case .filmHighSpeedInfrared: return (40, 6, 0, 0)
        case .filmCyanotype: return (4, 10, 0, 0)
        // 影像同樣在紙纖維裡，但鈀金的微粒散布得較細，解析較高（Ware 1986，4.4 與 5.1 節）。
        case .filmPalladium: return (4, 7, 0, 0)
        // 影像在光滑的蛋白層裡，不受紙纖維影響。
        case .filmAlbumen: return (4, 2, 0, 0)
        case .filmAgfacolor: return (22, 8, 3, 0)
        }
    }

    public var algorithmDescription: String {
        switch self {
        case .filmGold200: return "暖黃感色層偏移、較鮮明的中調，搭配日常負片顆粒；與 Portra 的柔和膚色方向區隔。"
        case .filmCineStill800T: return "以已白平衡影像為基準保留鎢絲片階調，預設開啟亮部紅暈；色溫可依光源調整。"
        case .filmPolaroidSX70: return "即影即有的暖色、較低印相密度與柔光。"
        case .filmDelta3200: return "高感度黑白靈感的大尺寸顆粒、柔展階調與顯影局部反差；與 HP5 的中等顆粒區隔。"
        case .filmLomoPurple: return "保留紅色並重新配置感色層響應，讓綠色轉紫、黃色轉粉、藍色轉綠。"
        case .filmKodachrome1940: return "依美國國會圖書館掃描的 1939～1945 年 Kodachrome 原片重建：與後期的 Kodachrome 相比，暗部偏暖褐、綠葉偏橄欖、天空較淡，紅色仍然醒目。沒有公布的感光資料；差異以感光層重疊與各層反差計算，由 170 張原片的統計求得。"
        case .filmKodachrome64: return "依原廠光譜感度圖重建三層感光，搭配反轉片深黑與較陡的階調，紅與黃飽滿、綠色沉穩。"
        case .filmPro400H: return "依原廠光譜感度圖重建三層感光，並以第四感色層抑制紅感層，讓青綠更乾淨；低反差、寬容層次。"
        case .filmSuperia400: return "依原廠光譜感度圖重建三層感光與第四感色層，並提高層間效應，呈現鮮明的日常色彩與偏綠暗部。"
        case .filmTriX400: return "依原廠光譜感度圖決定各色明暗，對藍光較敏感，再經長直線銀鹽曲線與粗顆粒。"
        case .filmAcros100: return "依原廠光譜圖決定各色明暗，640 nm 以上的深紅幾乎不感光，紅色沉穩、顆粒極細。"
        case .filmPhoenix200: return "三層感光取自原廠光譜圖的峰值與肩部；反差高、寬容度窄，抗暈層有限而帶有紅暈。"
        case .filmAerochrome: return "紅外、紅、綠三層依序成為紅、綠、藍，葉片轉為洋紅。相片沒有紅外資訊，由綠葉的顏色推估。"
        case .filmAstia100F: return "依原廠光譜感度圖與特性曲線重建的柔調反轉片，亮部過渡較緩、膚色自然、顆粒極細。"
        case .filmTechnicolor: return "三條黑白分色負片分別記錄紅、綠、藍，再把三種純淨染料依序轉印；色彩濃郁、紅色鮮明，並帶有淡淡的黑白輪廓影像。"
        case .filmTechnicolorTwoColor: return "只有紅、綠兩條記錄，染成橘紅與藍綠兩色；膚色溫潤，天空轉為青綠，純藍、黃與紫無法呈現。"
        case .filmRedscale: return "底片反裝，光線先穿過片基與紅感層，黃色濾層再擋下藍光；暗部深紅、亮部轉為橘黃，曝光越多越偏黃。"
        case .filmCollodion: return "濕版火棉膠只對藍光與紫外線感光，藍天偏白，紅、黃與膚色偏暗，影像帶暖褐色。"
        case .filmReala100: return "依原廠光譜感度圖與特性曲線重建，以第四感色層抑制紅感層；色彩忠實、膚色自然，暗部過渡柔和、顆粒極細。"
        case .filmDoubleX: return "依原廠資料重建的黑白電影底片；對藍光特別敏感，天空偏亮、暗部直接，中間調扎實並帶明顯顆粒。"
        case .filmTMax400: return "依原廠資料重建的平板顆粒黑白片；對藍光較不敏感，各色明暗接近人眼，層次長而顆粒細。"
        case .filmVelvia100: return "依原廠光譜感度圖與特性曲線重建的高彩度反轉片；紅感層延伸更遠，紅與洋紅濃烈，暗部深、亮部收得快。"
        case .filmEternaVivid160: return "依原廠光譜感度圖與特性曲線重建的鎢光電影負片；反差高、色彩濃而透明，黑色扎實、膚色仍然平穩。"
        case .filmSuperia1600: return "依原廠資料重建的高感光日用負片；反差較強、顆粒明顯，色彩鮮明，暗部很快沉下去。"
        case .filmTMax100: return "依原廠資料重建的低速平板顆粒黑白片；顆粒極細、線條銳利，藍色偏亮、紅色略暗，中間調平順。"
        case .filmVerita200D: return "依原廠資料重建的 2026 年日光電影負片；寬容度比 VISION3 短，黑色扎實、色彩較濃，膚色溫暖。"
        case .filmEktachrome7239: return "依原廠資料重建的電視新聞用反轉片；三層感光重疊較多，色彩樸素而略帶舊時代氣息，亮部收得緩、顆粒明顯。"
        case .filmEktachrome64T: return "依原廠資料重建的攝影棚燈光幻燈片；反差柔和、亮部過渡慢，紅綠藍分得清楚，長時間曝光也很穩定。以白平衡正確的照片為準；把「拍攝光線」調成負值，就是在日光下不加濾鏡的偏藍效果。"
        case .filmPrint1970: return "放在相簿裡約五十年的彩色相片：青染料先褪，黑色變成紅棕，白底泛黃，反差變淡。相紙的褪色依 Kodak Ektacolor 37 的原廠量測計算；底片以同年代的 Eastman 5247 代替，不是當年消費型底片的資料。"
        case .filmEastmanPrint: return "1950 到 1980 年代初的電影拷貝，在片庫放了約三十年：青染料剩不到三成、黃染料約剩一半，洋紅幾乎不變，整個畫面變成粉紅與暗紅，黑色不再深。青染料的褪色依 Kodak 公布的拷貝片數據，黃與洋紅沒有公布值，依實際拷貝的影格估計；負片以 Eastman 5247 為準。"
        case .filmEastman5247: return "依原廠資料重建的鎢光電影負片，1970 到 80 年代電影的主力；橙黃偏金、藍天略帶紫、青色轉藍，綠葉濃，反差紮實。"
        case .filmEastman5248: return "依原廠資料重建的 1990 年代鎢光電影負片 5248；顆粒細、邊緣銳利，各色均衡、膚色偏暖，亮部比 VISION3 早收。"
        case .filmEktachrome100VS: return "依原廠資料重建的高彩度幻燈片；階調接近 E100，紅、綠、藍卻濃得多，綠葉尤其鮮翠，灰階仍維持中性。"
        case .filmPortra400BW: return "依原廠資料重建的黑白片，以彩色負片的 C-41 藥水沖洗，影像是染料而不是銀粒；亮部細滑、層次平順，紅色與膚色比一般黑白片亮，藍天較沉。"
        case .filmTMaxP3200: return "依原廠資料重建的高感度平板顆粒黑白片，以感光度 3200、T-MAX 顯影 12 分鐘為準；顆粒粗而分明，中間調反差高，暗部較早沉入黑色，適合夜景與室內。"
        case .filmEktachromeP1600: return "依原廠資料重建的高感度幻燈片，以感光度 1600、增感兩級沖洗為準；顆粒粗大分明，反差強、寬容度窄，亮部較快變白，染料與 E100 相同，適合舞台、夜景與復古的粗粒彩色。"
        case .filmPolaroid667: return "依原廠曲線重建的 ISO 3000 黑白撕拉片，沖出來就是正片；影調短而明快，亮部很快變白，黑色停在深灰，線條柔和。拍攝時的氣溫會改變明暗。"
        case .filmPolaroid55: return "依原廠曲線重建的 ISO 50 大型黑白撕拉片，取它的相片（正片）；影調綿長、過渡柔順，暗部留有層次，紅色偏暗，顆粒幾乎看不見。"
        case .filmRecording2475: return "依原廠曲線與濾鏡倍數重建的高感度紀錄用黑白片，以感光度 3200、DK-50 沖洗 8 分鐘為準；顆粒粗獷、反差強、線條柔，對紅色特別敏感，燈光與膚色偏亮、藍色偏暗，帶有監視與新聞照片的氣氛。"
        case .filmKonicaInfrared750: return "依原廠資料重建的 750 nm 紅外線黑白片，加紅濾鏡拍攝；綠葉雪白、藍天與水面沉黑，反差強，顆粒細、輪廓俐落，沒有 HIE 那樣的光暈。"
        case .filmPolaroid600: return "依原廠分層曲線與實測染料重建的 600 系列即影即有；反差強，暗部偏藍、亮部偏黃綠，黑色比 Spectra 深，亮部很快全白，細節柔軟。"
        case .filmPortraitXPS160: return "依原廠資料重建的專業人像負片；原廠定位為低彩度、低反差，用來壓低過濃的顏色與過強的光比，顆粒極細。"
        case .filmUltra50: return "依原廠資料重建的低感度負片；原廠定位為「極高彩度」，連薄霧裡的淡色也會變濃，紅、綠、藍都比 Ultra 100 強烈。"
        case .filmNeopan1600: return "依原廠資料重建的高感度黑白片，以感光度 1600、D-76 沖洗 7½ 分鐘為準；中間調反差強、暗部濃黑，亮部轉緩而保留層次，適合舞台、夜間與新聞題材。"
        case .filmKodalith: return "依原廠資料重建的製版用正色片，以 D-11 顯影為準；中間調只剩約兩級，亮的全白、暗的全黑，紅色與膚色偏暗。適合剪影、線條、建築與版畫般的畫面，黑白的分界由曝光決定。"
        case .filmCommercial: return "依原廠資料重建的盲色片，只對藍光與紫外線感光；藍天與陰影偏亮，紅、黃、綠與膚色偏暗，層次像早期的黑白照片，但影調中性、細節清楚。"
        case .filmLomoTurquoise: return "紅色與藍色互換的變色負片：天空轉為金橙，紅、橙與膚色轉為藍綠，綠葉成為祖母綠，灰色只帶一點黃綠。原廠沒有公布感光資料，依官方描述與公開實拍校準。"
        case .filmLomoMetropolis: return "刻意降低彩度的負片：天空、水面與綠葉偏灰，只有紅色與橙色保留下來，反差強、暗部深沉。原廠沒有公布感光資料，依官方描述與公開實拍校準。"
        case .filmSwitchAzure: return "紅光與藍光互換的變色負片：藍天轉為粉橙，紅色與膚色轉為藍色與青色，黃色轉青，綠葉偏藍綠；亮部帶粉紅、暗部帶青。感色依 HARMAN 公布的光譜圖重建，影調依公開實拍校準。"
        case .filmUltra100: return "依原廠資料重建的高彩度日用負片；三層感光分得很開，紅與綠鮮豔飽滿，中頻清晰度高、顆粒極細。"
        case .filmScala200: return "依原廠資料重建的黑白幻燈片；直接沖成正片，黑色深、反差強，紅色偏暗，銀粒在暗部較明顯。"
        case .filmVista200: return "依原廠資料重建的 Agfa 日用負片；反差扎實，紅色偏暖、綠色濃，帶有明亮假日快照的感覺。"
        case .filmAutochrome: return "依實測光譜重建的 1907 年彩色乾版；光穿過橘紅、綠、藍紫三色澱粉粒後相加成色，黃色偏淡、紅色帶玫瑰味，整體柔和。沒有公布特性曲線，反差為設計值。"
        case .filmDufaycolor: return "依實測光譜重建的 1935 年加色彩色片；紅、綠、藍細網屏讓光相加成色，黃色收斂、紅色鮮而偏橘，暗部厚實。不畫出規則網格，反差為設計值。"
        case .filmSolarization: return "依中途曝光（Sabattier 效應，曼・雷常用的暗房技法）的文獻曲線計算：顯影到一半再照一次光，亮部維持正常，最暗處反轉成灰，明暗交界留下一道黑線。底片沿用 FP4 PLUS 的原廠資料並配硬調相紙；調整曝光可以改變反轉的範圍。反轉後的灰階與黑線寬度為設計值。"
        case .filmPaget: return "依存世原作的色調重建的 1913 年彩色乾版；拍攝與觀看各用一片濾色網屏，觀看的那片染得很淡，成品彩度很低、整體偏藍灰，黑色不沉。濾色片沒有公布光譜，拍攝時的感色取同時代做法相近的 Dufaycolor；不畫出網格。"
        case .filmPolaroidSpectra: return "依原廠曲線與實測染料重建的即影即有；反差強、寬容度窄，亮部很快全白，黑色偏淺並微微偏紫，細節柔軟。"
        case .filmInstax: return "依原廠曲線與染料光譜重建的即影即有；色彩乾淨、黑色較深並微微偏紫，亮部很快全白，細節柔軟。"
        case .filmPolaroid669: return "依原廠曲線與實測染料重建的撕拉片；反差柔和，亮部偏奶油黃、暗部偏紫，黑色偏淺，沖洗溫度影響明顯。"
        case .filmHighSpeedInfrared: return "依原廠資料重建的高感度紅外線黑白片；綠葉明亮發光、藍天沉黑、膚色光滑白皙，亮部帶有沒有抗暈層的光暈與粗顆粒。紅外光由顏色推估，綠色物品會偏亮。"
        case .filmTechnicalPan: return "依原廠資料重建的超微粒黑白片；顆粒幾乎看不見、線條極銳利，紅色與膚色偏亮、藍色偏沉，層次平順。"
        case .filmCyanotype: return "依實測光譜與公布曲線重建的藍曬；黑白底片接觸印相，暗部是飽滿的普魯士藍，中間調偏淺，亮部回到紙白。"
        case .filmAlbumen: return "依存世原作的實測顏色與公布曲線重建的十九世紀蛋白相紙；濕版感藍，藍天偏白、紅色偏暗，亮部奶油黃、暗部紅褐，層次綿長。"
        case .filmPalladium: return "依存世原作的影像色與公布的相紙參數重建的鈀金印相；黑白底片接觸印相，暗部是柔和的深棕、亮部暖黃，層次綿長，沒有純黑與純白。"
        case .filmAgfacolor: return "依當年的論文重建的 Agfacolor 負片與電影正片；天空偏鋼藍、綠葉轉橄欖、紅色帶磚色，膚色溫暖，整體色彩收斂。"
        case .filmOrtho80: return "藍綠感光、抑制紅色響應，再經銀鹽與印相雙曲線。"
        case .filmSFX200: return "加重紅色感光的黑白雙曲線，讓紅色物體呈現較亮階調。"
        case .filmInfrared400: return "提亮綠葉、壓暗藍天，強調明暗分離。"
        case .filmBleachBypass: return "印片端加入保留銀密度，產生深黑與更強反差。"
        case .filmCrossProcess: return "正片改用負片藥水沖洗：反差與彩度高於正常沖洗，三個感色層曝光不同，暗部與中間調偏綠、亮部偏黃。"
        default:
            if isMonochrome { return "先計算全色感光，再經銀鹽負片與印相雙曲線。" }
            if family == "reversal" { return "反轉片下降密度曲線、染料重疊與指數透射。" }
            return "對數曝光、底片密度與印相雙曲線，使用 LHTSS 光譜重建、多波段染料透射與獨立印片。"
        }
    }
    public var promptDescription: String {
        let method: String
        switch self {
        case .filmGold200: method = "warm golden color negative with vivid everyday color"
        case .filmCineStill800T: method = "white-balanced tungsten color negative; highlight-dependent red halation is enabled in the baseline"
        case .filmPolaroidSX70: method = "instant-film-inspired warm soft tones and reduced maximum print density, not a calibrated instant chemistry model"
        case .filmDelta3200: method = "high-speed monochrome with large grain and softer tonal progression"
        case .filmLomoPurple: method = "color-shifting negative with remapped layer sensitivities: red preserved, green to purple, yellow to pink, blue to green"
        case .filmKodachrome1940: method = "1939-1945 Kodachrome rebuilt from statistics of surviving transparencies scanned by the Library of Congress; compared with later Kodachrome: warm brown shadows, muted olive greens, paler skies, reds still prominent, deep blacks"
        case .filmKodachrome64: method = "reversal film with layer sensitivities read from published charts; rich reds and yellows, restrained greens, deep blacks"
        case .filmPro400H: method = "low-contrast color negative with published layer sensitivities and a cyan-sensitive fourth layer; clean pastel greens and soft skin"
        case .filmSuperia400: method = "consumer color negative with published layer sensitivities, a cyan-sensitive fourth layer and strong interlayer effects; vivid color, greenish shadows"
        case .filmTriX400: method = "panchromatic monochrome with the published blue-rich sensitivity, long straight curve and coarse grain"
        case .filmAcros100: method = "orthopanchromatic monochrome with the published sensitivity; deep reds beyond 640 nm render dark"
        case .filmPhoenix200: method = "high-contrast, narrow-latitude color negative with visible grain; highlight halation is enabled in the baseline"
        case .filmAerochrome: method = "false-color infrared reversal film: foliage becomes magenta-red, reds become yellow-green. Infrared is estimated from leaf color, not recovered"
        case .filmAstia100F: method = "soft-gradation reversal film with published layer sensitivities and characteristic curve; smooth highlights, natural skin"
        case .filmTechnicolor: method = "three-strip dye-transfer print: separate red, green and blue records printed with pure dyes; rich saturated color with a faint silver key image"
        case .filmTechnicolorTwoColor: method = "two-color process with only red and green records printed in orange-red and blue-green; pure blue, yellow and purple cannot be reproduced"
        case .filmRedscale: method = "color negative exposed through its base: deep red shadows, orange to yellow highlights, no blue"
        case .filmCollodion: method = "blue-sensitive wet-plate collodion monochrome: pale skies, dark reds, yellows and skin, warm brown image tone"
        case .filmReala100: method = "natural-color daylight negative with published layer sensitivities, curve and a cyan-sensitive fourth layer; faithful hues, natural skin, very fine grain"
        case .filmDoubleX: method = "classic motion-picture monochrome negative with published sensitivity and curve; blue-rich response, pale skies, firm midtones and visible grain"
        case .filmTMax400: method = "tabular-grain panchromatic monochrome with published sensitivity and curve; eye-like tonal rendering, long scale and fine grain"
        case .filmVelvia100: method = "very high saturation reversal film with published layer sensitivities and curve; extended red layer, intense reds and magentas, deep shadows"
        case .filmEternaVivid160: method = "tungsten-balanced motion-picture negative with published layer sensitivities and curve; high contrast, dense translucent color, firm blacks, steady skin"
        case .filmSuperia1600: method = "very high-speed consumer negative with published sensitivities, curve and a cyan-sensitive fourth layer; firm contrast, vivid color, open shadows lost early and visible grain"
        case .filmTMax100: method = "slow tabular-grain panchromatic monochrome with published sensitivity and curve; extremely fine grain, crisp edges, bright blues, slightly dark reds and smooth midtones"
        case .filmVerita200D: method = "daylight motion-picture negative with published layer sensitivities and curve; shorter latitude than VISION3, firm blacks, fuller color and warm skin"
        case .filmEktachrome7239: method = "television-news reversal film with published layer sensitivities and curve; broad overlapping layers give plain, slightly dated color, gradual highlights and visible grain"
        case .filmEktachrome64T: method = "tungsten-balanced studio slide film rebuilt from published layer sensitivities, curve, sharpness and dye spectra; gentle contrast, gradual highlights, clean well separated color and fine grain"
        case .filmPrint1970: method = "color snapshot printed on 1970s chromogenic paper and kept in an album for about fifty years; cyan dye faded first, blacks turned reddish brown, whites yellowed, contrast softened"
        case .filmEastmanPrint: method = "1950s to early 1980s color release print after about thirty years of storage; the cyan dye is almost gone and much of the yellow has faded, leaving a pink to magenta image with weak, reddish blacks"
        case .filmEastman5247: method = "1970s and 80s tungsten-balanced motion-picture negative with published layer sensitivities, curve and sharpness; golden oranges and yellows, blue skies leaning slightly violet, cyans shifted toward blue, dense foliage and firm contrast"
        case .filmEastman5248: method = "1990s tungsten-balanced motion-picture negative with published layer sensitivities, curve, grain and sharpness; fine grain, crisp edges, balanced color with slightly warm skin, and highlights that roll off earlier than VISION3"
        case .filmEktachrome100VS: method = "very high saturation slide film rebuilt from published layer sensitivities, curve, sharpness and dye spectra; tones close to E100 with much denser reds, greens and blues, especially vivid foliage and neutral grays"
        case .filmPortra400BW: method = "chromogenic black-and-white film processed in color-negative chemistry, with published sensitivity and curve; the image is dye rather than silver, giving smooth highlights, even gradation, fine grain, luminous reds and skin and deeper blue skies"
        case .filmTMaxP3200: method = "high-speed tabular-grain monochrome exposed at EI 3200, with published sensitivity, curve and sharpness; distinct coarse grain, firm midtone contrast and early-falling shadows"
        case .filmEktachromeP1600: method = "high-speed slide film exposed at EI 1600 with a two-stop push, rebuilt from published layer sensitivities, curve, sharpness and dye spectra; very coarse color grain, strong contrast, narrow latitude and highlights that clear early"
        case .filmPolaroid667: method = "ISO 3000 black-and-white peel-apart instant print with published curve, sensitivity and sharpness; short bright tonal range, early whites, blacks that stop at dark gray and soft detail"
        case .filmPolaroid55: method = "ISO 50 large-format black-and-white peel-apart instant print with published curve, sensitivity and sharpness; long smooth tonal scale, open shadows, darker reds and nearly grainless"
        case .filmRecording2475: method = "very high-speed black-and-white recording film with extended red sensitivity, rebuilt from published curves and filter factors at EI 3200; raw coarse grain, strong contrast, soft detail, light lamps and skin, darker blue"
        case .filmKonicaInfrared750: method = "Konica Infrared 750 black-and-white film shot through a red filter, rebuilt from published sensitivity and curve; snow-white foliage, black skies and water, strong contrast, fine grain and crisp edges without halation glow"
        case .filmPolaroid600: method = "integral 600-series instant print with published layer curves and measured dye spectra; strong contrast with a narrow exposure range, blue shadows, yellow-green highlights, fairly deep blacks, highlights that reach white quickly and soft detail"
        case .filmPortraitXPS160: method = "professional portrait negative with published layer sensitivities and curve; restrained saturation, gentle contrast, neutral soft skin and very fine grain"
        case .filmUltra50: method = "slow, extremely saturated negative with published layer sensitivities and curve; intense reds, greens and blues that enrich even pale colors, firm contrast and fine grain"
        case .filmNeopan1600: method = "fast press monochrome exposed at EI 1600 with published sensitivity and curve; hard midtone contrast, deep blacks, highlights that ease off and keep detail, visible grain"
        case .filmKodalith: method = "graphic-arts lith orthochromatic film with published curve; extreme contrast, only pure black and clear white with about two stops of midtone, dark reds and skin"
        case .filmCommercial: method = "blue-sensitive continuous-tone copy film with published curve; pale skies and shade, dark reds, yellows, greens and skin, neutral image tone and fine detail"
        case .filmLomoTurquoise: method = "color-shifting negative with red and blue layers swapped: skies golden orange, reds, oranges and skin teal, foliage emerald, greys nearly neutral with a slight green-yellow tint"
        case .filmLomoMetropolis: method = "deliberately desaturated negative: greyish skies, water and foliage while reds and oranges remain, strong contrast and deep shadows"
        case .filmSwitchAzure: method = "color-shifting negative that records blue light as red and red light as blue: blue skies peach-orange, reds and skin blue to cyan, yellow cyan, foliage teal, pinkish highlights and teal shadows"
        case .filmUltra100: method = "very saturated consumer negative with published layer sensitivities and curve; well separated layers, bold reds and greens, crisp mid-frequency detail and very fine grain"
        case .filmScala200: method = "black-and-white slide film with published sensitivity and curve; processed directly to a positive, deep blacks, strong contrast, darker reds and grain that shows most in the shadows"
        case .filmVista200: method = "everyday consumer negative with published layer sensitivities and curve; firm contrast, warm reds, dense greens and a bright holiday-snapshot look"
        case .filmAutochrome: method = "1907 additive color plate rebuilt from measured filter spectra; dyed starch grains add their light, giving pale yellows, rosy reds, muted greens and visible color speckle"
        case .filmDufaycolor: method = "1935 additive color film rebuilt from measured filter spectra; a fine red, green and blue screen adds its light, giving restrained yellows, vivid orange-leaning reds and deep shadows"
        case .filmSolarization: method = "Sabattier effect (Man Ray style solarization): the negative is re-exposed halfway through development, so highlights stay normal, the deepest shadows reverse to mid grey and dark outlines appear along tonal edges; exposure decides how much of the image reverses"
        case .filmPaget: method = "1913 additive color plate rebuilt from the tone of surviving plates; separate taking and viewing screens, the viewing one only lightly dyed, giving very muted color, an overall cool blue-gray cast and open blacks"
        case .filmPolaroidSpectra: method = "integral instant print with published layer sensitivities, curves and sharpness and measured dye spectra; strong contrast with a narrow exposure range, highlights that reach white quickly, shallow blacks with a faint violet tint and soft detail"
        case .filmInstax: method = "integral instant print rebuilt from the published layer sensitivities, curves and dye spectra; clean color, fairly deep blacks with a faint violet tint, highlights that reach white quickly and soft detail"
        case .filmPolaroid669: method = "peel-apart instant print rebuilt from published layer curves and measured dye spectra; gentle contrast, creamy yellow highlights, violet shadows and shallow blacks, strongly affected by processing temperature"
        case .filmHighSpeedInfrared: method = "Kodak High Speed Infrared black-and-white film shot through a red filter, rebuilt from published sensitivity, curve and sharpness; infrared is estimated from color, giving luminous glowing foliage, near-black blue skies, pale smooth skin, strong halation around highlights and visible grain"
        case .filmTechnicalPan: method = "ultra-fine-grain extended-red panchromatic monochrome with published sensitivity, curve and sharpness; almost no grain, very crisp edges, luminous reds and skin, deeper blues and smooth tones"
        case .filmCyanotype: method = "Prussian-blue contact print rebuilt from published cyanotype curves and measured pigment reflectance; saturated deep blue shadows, light midtones and clean paper-white highlights"
        case .filmAlbumen: method = "nineteenth-century albumen print from a blue-sensitive wet-plate negative, rebuilt from colorimetry of surviving prints and a published characteristic curve; creamy yellow highlights, reddish-brown shadows, pale skies, dark reds and a long, gentle tonal scale"
        case .filmPalladium: method = "palladium contact print from a panchromatic black-and-white negative, rebuilt from the image tone of surviving prints and published sensitizer parameters; soft matte dark-brown shadows, warm yellow-brown midtones, creamy highlights and a long, low-contrast tonal scale"
        case .filmAgfacolor: method = "1940s Agfacolor negative printed on Agfacolor positive film, rebuilt from period papers; steel-blue skies, olive foliage, brick reds, warm skin and restrained color"
        case .filmOrtho80: method = "orthochromatic monochrome, blue/green sensitive, dark red objects"
        case .filmSFX200: method = "extended-red monochrome RGB approximation"
        case .filmInfrared400: method = "creative infrared-like monochrome RGB approximation; no recovered infrared data"
        case .filmBleachBypass: method = "print-stage retained-silver density, deeper shadows and contrast"
        case .filmCrossProcess: method = "cross-processing-inspired channel-specific density curves and tonal color crossover"
        default: method = isMonochrome ? "panchromatic monochrome negative and paper density curves" : (family == "reversal" ? "reversal density and dye transmission" : "color negative and print density curves")
        }
        return "\(title): \(method). This independently designed, uncalibrated stock density profile is already rendered before your adjustments. Do not recreate its film curve, color cast or monochrome conversion. Grain, development and print/viewing controls are separate from the stock profile; follow the supplied baseline and the user's explicit requests."
    }

    private struct Descriptor {
        let title: String
        let subtitle: String
        let palette: [String]
        let grain: Double
        let size: Double
        let clumping: Double
        init(_ title: String, _ subtitle: String, _ palette: [String], _ grain: Double, _ size: Double, _ clumping: Double) {
            self.title = title; self.subtitle = subtitle; self.palette = palette
            self.grain = grain; self.size = size; self.clumping = clumping
        }
    }
    /// 顆粒量依原廠顆粒度換算：本引擎的顆粒標準差與顆粒量成正比，因此可直接求出與 RMS 顆粒度相符的數值。
    /// 反轉片取密度 1.0，負片取淨密度 1.0（約中灰以上 1.2 級），以負片斜率 0.6 折算；彩色片以三層合成的亮度計算。
    /// RMS：Velvia 50 為 9、Provia 100F 為 8、E100 為 8、Astia 100F 為 7、Kodachrome 64 為 10、EIR 為 17、Velvia 100 為 8、Ektachrome 7239 為 14、E100VS 為 11、Ektachrome P1600 為 34；
    /// Tri-X 為 17、Double-X 為 14、T-MAX 400 為 10、T-MAX 100 為 8、ACROS 為 7、Scala 200x 為 11、Portra 400BW 為 9、T-MAX P3200 為 18；
    /// Agfa Portrait XPS 160 為 3.5、Ultra 50 為 4.3；Neopan 1600 沒有公布，取成品顆粒與 Tri-X、T-MAX P3200 相當的設計值；
    /// PRO 400H、Superia 400 與 Reala 為 4、ETERNA Vivid 160 為 3.5、Superia 1600 為 7、Agfa Ultra 100 為 3.8。
    /// VISION3 四款、VERITA 與 5248 取自分層 RMS 曲線在中灰的數值（5248 為 4.9）；5247 只標示「小於 5」，取相同的量；CineStill 800T 是同一種乳劑，沿用 500T 並維持原本的比例。
    /// Portra、Ektar、Gold 只有 Kodak Print Grain Index。Ilford 未公布 RMS，HP5、FP4、ORTHO 為比照同級底片的推估；
    /// Phoenix、Delta 3200 與特殊製程沒有可用數值，維持原設定。
    private var descriptor: Descriptor {
        switch self {
        case .filmPortra160: return .init("Portra 160", "柔和膚色・細緻日光負片", ["D7BA9D", "A78E75", "637D72"], 14, 0.65, 8)
        case .filmPortra400: return .init("Portra 400", "自然人像・均衡階調", ["D8AD8A", "A58C6B", "677D76"], 16, 0.9, 14)
        case .filmPortra800: return .init("Portra 800", "低光氛圍・柔暖顆粒", ["D19F77", "88745F", "546B71"], 17, 1.2, 20)
        case .filmEktar100: return .init("Ektar 100", "鮮明色彩・細緻風景", ["C66545", "D5B861", "437A84"], 12, 0.55, 6)
        case .filmVision50D: return .init("VISION3 50D", "日光電影・細膩高光", ["D2B995", "9A9C71", "60807C"], 23, 0.55, 7)
        case .filmVision250D: return .init("VISION3 250D", "日光電影・寬容層次", ["C6AA87", "7D8C77", "526B75"], 22, 0.8, 12)
        case .filmVision200T: return .init("VISION3 200T", "鎢光電影・冷暖分離", ["BCAD96", "758785", "456880"], 25, 0.75, 10)
        case .filmVision500T: return .init("VISION3 500T", "鎢光夜景・豐富暗部", ["BB9573", "65777C", "355C76"], 20, 1.15, 18)
        case .filmEktachrome100: return .init("Ektachrome E100", "中性反轉・清透層次", ["D9C497", "5C8F89", "376789"], 15, 0.65, 8)
        case .filmVelvia50: return .init("Velvia 50", "濃郁反轉・深邃風景", ["BB554E", "76944F", "405B88"], 15, 0.6, 8)
        case .filmProvia100F: return .init("Provia 100F", "自然反轉・平衡色階", ["BFA080", "6B8B75", "517C98"], 15, 0.6, 6)
        case .filmHP5: return .init("HP5 PLUS 400", "全色黑白・紀實顆粒", ["D4D0C8", "85837E", "30312F"], 45, 1.25, 24)
        case .filmFP4: return .init("FP4 PLUS 125", "全色黑白・精細層次", ["E1DDD5", "96938B", "46443F"], 34, 0.8, 10)
        case .filmOrtho80: return .init("ORTHO PLUS 80", "正色黑白・紅色深沉", ["CEC9BE", "787F78", "2F3434"], 30, 0.7, 9)
        case .filmSFX200: return .init("SFX 200", "延伸紅感・明亮紅色", ["DEDCD3", "848B80", "344345"], 21, 1.0, 17)
        case .filmInfrared400: return .init("Infrared 400", "紅外線意象・亮葉深空", ["E7E7D9", "A3AB98", "263A42"], 24, 1.1, 18)
        case .filmBleachBypass: return .init("Bleach Bypass", "保留銀・深黑強反差", ["B8B3A7", "787C78", "303B42"], 26, 1.1, 23)
        case .filmCrossProcess: return .init("Cross Process", "交叉沖洗・色彩交錯", ["D3B353", "799B75", "55577F"], 18, 0.9, 14)
        case .filmGold200: return .init("Kodak Gold 200", "暖金日常・鮮明懷舊", ["D9AD58", "BD754D", "708A64"], 17, 1.0, 16)
        case .filmCineStill800T: return .init("CineStill 800T", "鎢光夜景・亮部紅暈", ["D06449", "607E92", "274E65"], 24, 1.3, 22)
        case .filmPolaroidSX70: return .init("Polaroid SX-70", "即影即有・暖色柔階", ["DBD0B5", "B8937E", "81938C"], 9, 0.7, 12)
        case .filmDelta3200: return .init("ILFORD Delta 3200", "高感黑白・粗顆粒柔階", ["D2CFC9", "8B8985", "454645"], 52, 1.9, 36)
        case .filmLomoPurple: return .init("LomoChrome Purple", "綠轉紫・超現實變色", ["AF70BE", "D29ABB", "54988B"], 18, 0.95, 14)
        case .filmKodachrome1940: return .init("Kodachrome 1940s", "暖褐暗部・橄欖綠・淡藍天", ["A6452F", "7C7746", "A9BDC9"], 18, 0.7, 12)
        case .filmKodachrome64: return .init("Kodachrome 64", "飽滿紅黃・沉穩綠色", ["B8402E", "D8A03F", "3F5F6E"], 16, 0.65, 10)
        case .filmPro400H: return .init("PRO 400H", "清透粉彩・柔和膚色", ["E3C4B1", "A9C2AE", "8FB4BA"], 17, 0.85, 12)
        case .filmSuperia400: return .init("Superia X-TRA 400", "鮮明日常・偏綠暗部", ["C96A50", "7F9E5B", "3F7A72"], 15, 0.95, 15)
        case .filmTriX400: return .init("Tri-X 400", "經典紀實・粗顆粒", ["D8D5CF", "7C7A76", "262625"], 49, 1.25, 24)
        case .filmAcros100: return .init("Neopan ACROS 100", "極細黑白・紅色沉穩", ["DFDEDA", "878785", "2C2D2E"], 39, 0.6, 6)
        case .filmPhoenix200: return .init("HARMAN Phoenix 200", "高反差・亮部紅暈", ["D9672F", "C9A23E", "2E6A6B"], 30, 1.25, 24)
        case .filmAerochrome: return .init("Aerochrome", "紅外假色・洋紅綠葉", ["D13A5E", "D9B35A", "3E6E9A"], 20, 1.0, 18)
        case .filmAstia100F: return .init("Astia 100F", "柔調反轉・自然膚色", ["DDBFA6", "9DAF95", "6E93A8"], 16, 0.55, 6)
        case .filmTechnicolor: return .init("Technicolor", "三色染印・濃郁電影", ["C2202B", "E0A93B", "1F6F7A"], 10, 0.8, 10)
        case .filmTechnicolorTwoColor: return .init("Technicolor 2-Color", "雙色染印・橘紅青綠", ["D4683F", "E3C3A0", "2F7F78"], 16, 1.0, 14)
        case .filmRedscale: return .init("Redscale", "反裝底片・深紅橘黃", ["7E1710", "D4541C", "F0B13A"], 18, 1.0, 16)
        case .filmCollodion: return .init("Wet Plate Collodion", "濕版感藍・暖褐影調", ["DDD0BD", "8A7663", "2B231D"], 3, 0.5, 6)
        case .filmReala100: return .init("Reala 100", "忠實自然・細緻負片", ["DDB79B", "86A673", "5C8CA8"], 21, 0.7, 8)
        case .filmDoubleX: return .init("Double-X 5222", "黑白電影・扎實對比", ["DAD8D2", "79787A", "1F1F22"], 46, 1.1, 20)
        case .filmTMax400: return .init("T-MAX 400", "平板顆粒・自然層次", ["E0DED9", "8E8D8B", "303133"], 46, 0.75, 8)
        case .filmVelvia100: return .init("Velvia 100", "極濃反轉・豔紅深影", ["C23A44", "5F8F3C", "33508F"], 12, 0.55, 6)
        case .filmEternaVivid160: return .init("ETERNA Vivid 160", "鎢光電影・濃郁通透", ["D4623C", "3F8F7A", "2B5C93"], 17, 0.7, 10)
        case .filmSuperia1600: return .init("Superia 1600", "高感日常・粗顆粒", ["C7674B", "7A8A55", "35606A"], 23, 1.2, 22)
        case .filmTMax100: return .init("T-MAX 100", "極細平板・銳利線條", ["E3E1DC", "929190", "2A2B2D"], 43, 0.62, 6)
        case .filmVerita200D: return .init("VERITA 200D", "日光電影・扎實暖膚", ["D59A6A", "7C8A5E", "4B6C86"], 22, 0.8, 11)
        case .filmEktachrome7239: return .init("Ektachrome VNF 7239", "電視新聞・樸素舊色", ["C2A27C", "7F8468", "4F7390"], 18, 1.15, 18)
        case .filmEktachrome64T: return .init("Ektachrome 64T", "燈光幻燈・柔階分色清楚", ["C9A184", "6C9A8C", "3C6EA6"], 17, 0.8, 10)
        case .filmPrint1970: return .init("1970s Color Print", "老相簿・泛黃偏紅・淡反差", ["C98F63", "8C6A4A", "E8D9B0"], 22, 1, 12)
        case .filmEastmanPrint: return .init("Faded Eastmancolor", "褪色老拷貝・只剩洋紅", ["E9A9A6", "B4606C", "5B2436"], 25, 0.9, 12)
        case .filmEastman5247: return .init("Eastman 5247", "七〇年代電影・金橙濃郁", ["C98A55", "8A8350", "46697A"], 25, 0.9, 12)
        case .filmEastman5248: return .init("Eastman EXR 100T", "九〇年代電影・乾淨均衡", ["CDA27E", "6E8A74", "3E668C"], 25, 0.75, 10)
        case .filmEktachrome100VS: return .init("Ektachrome E100VS", "極豔反轉・灰階中性", ["C2362F", "3F9A57", "2A5FB0"], 13, 0.8, 10)
        case .filmPortra400BW: return .init("Portra 400BW", "彩色沖洗黑白・柔順細緻", ["E2E0DC", "8F8D8A", "2E2E30"], 50, 0.8, 8)
        case .filmTMaxP3200: return .init("T-MAX P3200", "高感夜拍・粗粒硬朗", ["D6D3CD", "7F7D79", "1E1E1F"], 48, 1.5, 24)
        case .filmEktachromeP1600: return .init("Ektachrome P1600", "高感幻燈・粗粒強反差", ["C7743F", "7C7A5A", "39587A"], 25, 1.6, 26)
        case .filmPolaroid667: return .init("Polaroid 667", "黑白撕拉片・明快強反差", ["EFEDE8", "8A8885", "33322F"], 20, 0.9, 14)
        case .filmPolaroid55: return .init("Polaroid 55", "黑白撕拉片・綿長細膩影調", ["ECEAE4", "9A9793", "2A2927"], 4, 0.5, 6)
        case .filmRecording2475: return .init("Kodak 2475", "夜間紀錄・粗獷顆粒", ["CFCCC6", "76746F", "1B1B1C"], 56, 2.0, 32)
        case .filmKonicaInfrared750: return .init("Konica Infrared 750", "紅外線底片・細膩俐落的白葉黑天", ["F3F2EE", "9C9B96", "111112"], 18, 0.8, 10)
        case .filmPolaroid600: return .init("Polaroid 600", "即影即有・藍暗部黃綠亮部", ["EEEBCB", "B0664A", "2E3C58"], 6, 0.6, 8)
        case .filmPortraitXPS160: return .init("Agfa Portrait XPS 160", "低彩人像・柔和中性", ["D8B49C", "9CA596", "8497A8"], 24, 0.6, 8)
        case .filmUltra50: return .init("Agfa Ultra 50", "極高彩度負片・濃烈原色", ["D21F2B", "1F9A3C", "1F4FB4"], 20, 0.65, 8)
        case .filmNeopan1600: return .init("Neopan 1600", "新聞高感・濃黑硬調", ["DAD7D1", "6F6D6A", "131314"], 44, 1.3, 24)
        case .filmKodalith: return .init("Kodalith Ortho", "極高反差・只剩黑與白", ["F6F5F1", "7A7977", "050505"], 4, 0.5, 6)
        case .filmCommercial: return .init("Kodak Commercial Film", "只感藍光・老照片影調", ["E9E8E4", "85847F", "1D1D1E"], 46, 0.95, 10)
        case .filmLomoTurquoise: return .init("LomoChrome Turquoise", "紅藍互換・金橙天空", ["E09A5C", "2F8C88", "14424E"], 18, 0.95, 14)
        case .filmLomoMetropolis: return .init("LomoChrome Metropolis", "灰調都會・獨留紅色", ["B4543C", "8D958F", "2A3233"], 18, 0.95, 14)
        case .filmSwitchAzure: return .init("HARMAN Switch Azure 125", "藍紅互換・粉橙天空", ["E8A98A", "1E6FA5", "0E4A4C"], 16, 0.8, 12)
        case .filmUltra100: return .init("Agfa Ultra 100", "極豔負片・飽滿紅綠", ["D23B34", "3F9A4B", "2F62A8"], 20, 0.65, 8)
        case .filmScala200: return .init("Agfa Scala 200x", "黑白幻燈・深黑強反差", ["EDEBE6", "7F7D79", "141416"], 12, 0.9, 14)
        case .filmVista200: return .init("Agfa Vista 200", "假日負片・暖紅濃綠", ["CF6A3C", "6A8E4C", "3D6C95"], 18, 0.9, 12)
        case .filmAutochrome: return .init("Autochrome", "澱粉彩粒・淡黃玫紅", ["B9736B", "7F8A63", "4C5A86"], 12, 1.0, 10)
        case .filmDufaycolor: return .init("Dufaycolor", "網屏加色・三〇年代", ["C5673F", "6F9A5C", "3F5FA0"], 24, 1.4, 10)
        case .filmSolarization: return .init("Solarization", "中途曝光・黑線勾邊", ["DDDBD5", "2B2A29", "8F8D88"], 26, 0.8, 10)
        case .filmPaget: return .init("Paget Plate", "雙屏乾版・淡彩藍灰", ["C9A9A6", "8E9A94", "5E6E8E"], 14, 1.0, 10)
        case .filmPolaroidSpectra: return .init("Polaroid Spectra", "即影即有・強反差窄寬容", ["E7DCC6", "A9604A", "3F6A78"], 6, 0.6, 8)
        case .filmInstax: return .init("Fujifilm Instax", "即影即有・乾淨色彩微紫暗部", ["EFE9DD", "B5654F", "4A6C93"], 6, 0.6, 8)
        case .filmPolaroid669: return .init("Polaroid 669", "撕拉片・奶油亮部紫暗部", ["E9DDBE", "9C6A55", "5A5470"], 6, 0.6, 8)
        case .filmHighSpeedInfrared: return .init("Kodak HIE", "紅外線底片・發光綠葉黑天空", ["F1F0EA", "A9A8A2", "161617"], 50, 1.3, 26)
        case .filmTechnicalPan: return .init("Technical Pan", "超微粒・紅敏細膩", ["E4E2DD", "95938F", "2C2C2E"], 27, 0.5, 4)
        case .filmCyanotype: return .init("Cyanotype", "藍曬・普魯士藍單色", ["EEF1EF", "6F9DBB", "1F4A73"], 3, 0.5, 6)
        case .filmAlbumen: return .init("Albumen Print", "蛋白相紙・奶油亮部紅褐暗部", ["EFE6BD", "A68F79", "33211F"], 3, 0.5, 6)
        case .filmPalladium: return .init("Palladium Print", "鈀金相紙・暖棕柔和層次", ["FAEDD5", "A79271", "4C4235"], 3, 0.5, 6)
        case .filmAgfacolor: return .init("Agfacolor", "四〇年代歐洲電影・沉穩復古", ["8FA9B5", "7E7A55", "B4583C"], 22, 1.1, 10)
        }
    }
}
