import Foundation

/// 效果計算的修訂，由選用欄位 `effects_revision` 控制；新選用風格時帶入目前的版本，已儲存的照片沒有這個欄位，
/// 一律沿用原本的計算，成品逐位元相同。所有換算集中在此，GPU 核心只在必要處多一條分支。
///
/// 修訂的內容：
/// - 裁切：顆粒、清晰度、紅暈、柔光、抑制劑與顯影劑的擴散依「裁切後剩下的底片」換算，裁切等於放大，
///   與暗房放大局部相同；原本以裁切後的長邊計算，裁得越小顆粒反而越細。
/// - 銀鹽密度：加入或減少的銀以中灰為錨點，相當於沖印時補回曝光，只改變反差與彩度。
/// - 印相反差：改為相紙的號數（曲線斜率），紙白與紙黑保留；掃描則以平滑的肩部收到白點。
/// - 黑白片的印相光源：多重反差相紙在暖光下反差低、冷光下反差高；亮度由曝光時間補回。
/// - 作用過弱的參數：聚集、色層感光差異、顯影效果與顯影頁各項、掃描雜散光、紙黑偏移、大片幅的解析力衰減與紅暈範圍。
/// - 強度與濾鏡濃度在 1 以下與 99 以上原本會被當成 0 與 100，改為精確混合。
///   片種預設值都在低段，換算刻意讓低段接近原本的數值，只有拉高時才明顯。
extension PhotoFilmEffects {
    public static let currentRevision = 4.0
    public var revised: Bool { (effectsRevision ?? 0) >= 1 }
    /// 第二版更換數位修圖的算法：曝光、分區曝光、亮度、對比、HDR、飽和度與鮮豔度（PhotoTonalCurveProcessor）、
    /// 磨皮（PhotoSkinRetouchProcessor.soften），並依實測光譜校正底片的膚色（PhotoFilmSensitivityData.skinLift）。
    public var refined: Bool { (effectsRevision ?? 0) >= 2 }
    /// 第三版讓兩項滑桿從頭到尾都有作用：分區顆粒（PhotoToneZoneProcessor.resolvedGrainAmounts）與高光補償（evenCompensation）。
    /// 片種預設值的成品與第二版相同。
    public var graduated: Bool { (effectsRevision ?? 0) >= 3 }
    /// 第四版的三層顯影差異（developer_chemistry 的紅、綠、藍）只作用在底片。之前連同強度混合用的原片一起染色，
    /// 強度低於 100 的白色因此偏色，Gold 200 偏藍最明顯；強度 100 的成品與第三版幾乎相同。
    public var developsLayers: Bool { (effectsRevision ?? 0) >= 4 }

    // MARK: 裁切
    /// 裁切後的長邊占原圖長邊的比例；算圖時由呼叫端填入，不屬於配方。
    public var frame: Double { revised ? min(1, max(0.01, frameFraction ?? 1)) : 1 }
    /// 畫面長邊對應的底片長度。
    var visibleWidthMM: Double { filmWidthMM * frame }
    /// 「乳劑解析力衰減」與「紅暈範圍」換算用的底片長度。兩者的寬度原本以 35 mm 底片上的距離計算，玻璃版、藍曬與即影即有的片幅大
    /// 2～3 倍，拉到底也看不出來，也與介面說明的「長邊百分比」不符；修訂後以片種原本的片幅為準，在畫面上的大小與 35 mm 相同，
    /// 另外選更大的片幅仍會變小。紅暈光環由片基厚度決定，維持實際距離。
    func relativeWidthMM(_ stock: PhotoFilmStock?) -> Double {
        guard revised, let native = stock?.defaultEffects.filmWidthMM, native > 36 else { return visibleWidthMM }
        return visibleWidthMM * 36 / native
    }
    /// 以原圖長邊百分比表示的半徑，換成裁切後長邊的倍率。
    var frameScale: Double { 1 / frame }

    // MARK: 底片
    /// 晶體群的密度起伏：每群的平均數為 1.2 ± 0.3 × clumping。1 時約 ±25%，3.2 時約 ±80%，平均不變。
    var clumping: Double {
        let v = grainClumping / 100
        return revised ? v * (1 + 2.2 * v) : v
    }
    /// 三個感光層的顆粒彼此獨立的程度。原本分層顆粒開啟後「彩色比例」就失去作用；修訂後 0 是三層同步的單色顆粒，100 是完全獨立。
    var layerIndependence: Double { revised ? min(1, max(0, grainChroma / 100)) : 1 }
    /// 濾鏡是使用者裝在鏡頭前的，修訂後不隨風格強度變淡。
    public func filterAmount(strength: Double) -> Double {
        let strength = strength.isFinite ? min(1, max(0, strength)) : 0
        return monochromeFilterStrength / 100 * (revised ? (strength > 0 ? 1 : 0) : strength)
    }
    /// 濾色片的濃度等於厚度：穿透率為 T 的次方。原本直接內插，深色濾片要到最後一段才有作用。
    func filterTransmission(_ transmission: Double, amount: Double) -> Double {
        revised ? pow(transmission, amount) : 1 + amount * (transmission - 1)
    }
    /// 負值減半：-100 仍留下一半的反差，不會只剩一片灰。
    var extraSilver: Double {
        let v = silverRetention / 100
        return revised && v < 0 ? v / 2 : v
    }

    // MARK: 印相與掃描
    /// 印相反差的倍率；黑白片再加上光源對多重反差相紙的影響（2856 K 約低一號、10000 K 約高半號）。
    func printGrade(monochrome: Bool) -> Double {
        let grade = pow(2, (printContrast - 50) / 50)
        guard revised, monochrome, let temperature = printIlluminant.temperature else { return grade }
        return grade * pow(2, (1e6 / 5500 - 1e6 / temperature) / 400)
    }
    /// 黑白片的光源只影響反差，不再當成彩色光源計算。
    func resolvedPrintLight(monochrome: Bool) -> Illuminant { revised && monochrome ? .reference : printIlluminant }
    /// 修訂後最高 2%，相當於沒有遮光的平台式掃描器。
    var flare: Double { pow(scanFlare / 100, 2) * (revised ? 0.02 : 0.005) }

    /// 反差提高後，白色會超過 1；中灰以上改用平滑的肩部把它收回白點，中灰的斜率不變。
    /// 反差降低時同一條曲線把白色推回白點，不會變成灰色。x 為套用次方後的數值，power 為次方。
    static let shoulder = """
    vec3 contrastShoulder(vec3 x, float power) {
        float white=0.18*pow(5.555555555556,power), rise=1.0/0.82-1.0/(white-0.18), top=0.82/(white-0.18);
        vec3 above=max(min(x,vec3(white))-vec3(0.18),vec3(0.0));
        vec3 bent=vec3(0.18)+above/(vec3(1.0)+rise*above)+max(x-vec3(white),vec3(0.0))*min(1.0,top*top);
        return mix(x,bent,step(vec3(0.18),x));
    }

    """
    static func shouldered(_ x: Double, power: Double) -> Double {
        guard x > 0.18, power != 1 else { return x }
        let white = 0.18 * pow(1 / 0.18, power), rise = 1 / 0.82 - 1 / (white - 0.18), above = min(x, white) - 0.18
        return 0.18 + above / (1 + rise * above) + max(0, x - white) * min(1, pow(0.82 / (white - 0.18), 2))
    }

    // MARK: 顯影
    /// 顯影效果的強度；修訂後高段的局部濃淡與邊緣才看得出來。
    var developmentStrength: Double {
        let amount = Self.effectAmount(developmentAmount)
        return revised ? amount * (1 + 2.5 * developmentAmount / 100) : amount
    }
    /// 顯影的總量（活性時間）；時間 50、20°C、活性 100、攪拌 50 時為 1.7。
    /// Ilford 的資料建議連續攪拌時縮短 15%，因此攪拌 100 相當於多顯影 1/0.85 倍；完全不攪拌以 0.6 倍計，為推估值。
    static func developmentExtent(time: Double, temperature: Double, activity: Double, agitation: Double) -> Double {
        let x = (agitation - 50) / 50
        return min(6, (0.4 + 2.6 * time / 100) * activity / 100 * pow(2, (temperature - 20) / 10 + 0.4857 * x - 0.2512 * x * x))
    }
    /// 高光補償的強度是 2k + 3k³，作用集中在最後一段：從預設的 30 拉到 50 幾乎看不出來，90 到 100 卻突然很重。
    /// 第三版在片種預設值以下維持原樣，由預設值到 100 改為平均增加；傳回強度相同的第二版數值。
    static func evenCompensation(_ value: Double, from start: Double) -> Double {
        guard value > start, start < 100 else { return value }
        let k = start / 100, base = 2 * k + 3 * k * k * k, target = base + (5 - base) * (value - start) / (100 - start)
        return 100 * 2 * sqrt(2.0 / 9) * sinh(asinh(0.75 * target * sqrt(4.5)) / 3) // 3k³ + 2k = target 的實根
    }
    /// 顯影越久、越熱、藥水越強或攪拌越勤，反差越高並逐漸趨近上限：γ = γ∞ (1 − e^(−t/τ))。以標準條件為 1，依顯影效果的強度套用。
    /// 片種有原廠溫度資料時，溫度已在底片曲線計算，此處不重複。
    public func developer(stock: PhotoFilmStock?) -> PhotoDeveloperSettings {
        var result = developerChemistry.clamped()
        // 感光層的差異改由底片成像套用，不再染到混合用的原片。
        if stock != nil, developsLayers { (result.red, result.green, result.blue) = (0, 0, 0) }
        if graduated {
            result.compensation = Self.evenCompensation(result.compensation, from: stock?.defaultEffects.developerChemistry.compensation ?? 0)
        }
        guard revised, developmentAmount > 0 else { return result }
        let measured = stock.map { PhotoFilmTemperature.response($0, celsius: developerTemperature) != nil } ?? false
        let extent = Self.developmentExtent(time: developmentTime, temperature: measured ? 20 : developerTemperature, activity: developerActivity, agitation: developmentAgitation)
        guard extent != 1.7 else { return result }
        let gamma = (1 - exp(-extent / 1.7)) / (1 - exp(-1))
        result.contrast = min(1.5, max(0.6, result.contrast * pow(gamma, 0.8 * Self.effectAmount(developmentAmount))))
        return result
    }
}

extension PhotoFilmEffects {
    /// 這張照片從固定格點的哪一格開始，用於顯影顆粒與彩色乾版的濾色粒；沒有照片編號時為 0。
    public var gridStart: SIMD2<Double> {
        let seed = frameSeed ?? 0
        return .init(Double(seed & 1023), Double(seed >> 10 & 1023))
    }
}

/// 顯影劑特性換成核心的參數；運算圖與 PhotoFilmMetalStage 共用。
struct PhotoDeveloperResponse {
    let curve, detail: SIMD3<Double>
    /// 顆粒座標；負值代表修訂後的顆粒，見 PhotoDeveloperChemistryProcessor。
    let coordinateScale: Double
    /// 顆粒座標的起點（像素）；每張照片從不同的格點開始，沒有照片編號時為 0。
    let origin: SIMD2<Double>
    /// 邊緣效應的鄰域半徑（像素）。
    let radius: Double

    init(_ s: PhotoDeveloperSettings, longEdge: Double, monochrome: Bool, revised: Bool = false, frame: Double = 1, gridStart: SIMD2<Double> = .zero) {
        let scale = 3000 / longEdge * frame, neutral = monochrome ? 1.0 : 0
        radius = max(0.5, 2 * longEdge / 3000 / frame)
        guard revised else {
            curve = .init(s.contrast, s.speedEV, s.compensation / 50)
            detail = .init(s.grain / 100 * 0.018, s.acutance / 100 * 0.24, neutral)
            coordinateScale = scale
            origin = .zero
            return
        }
        let grain = s.grain / 100, acutance = s.acutance / 100, compensation = s.compensation / 100
        // 高光補償：滿值時從中灰開始壓縮，白色約降 1.4 級；負值供核心辨識。
        curve = .init(s.contrast, s.speedEV, -2 * compensation * (1 + 1.5 * compensation * compensation))
        // 顆粒的格距為 1/3000 長邊；輸出像素大於格距時，起伏依平均的格數降低。
        detail = .init(0.009 * grain * (1 + 11 * grain) / max(1, scale), 0.24 * acutance * (1 + 8 * acutance), neutral)
        coordinateScale = -scale
        origin = -gridStart / scale
    }
}
