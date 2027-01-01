import Foundation
import simd

/// 彩色染料在暗處存放多年後的褪色。
///
/// 褪色與原有染料量成正比（Wallace，Topics in Photographic Preservation 3，1989），因此以一階衰減計算，各層乘上同一個比例。
/// 速率依成品的材料而定，次序為青、洋紅、黃：
/// - 幻燈片：Wallace 以濃度計量測 1964 年拍攝、未冷藏的 Ektachrome，兩卷各在 1981 與 1988 年量一次。青染料損失 32～45%，
///   換成每年 0.021～0.027，前後一致；三層各取四次的平均。
/// - 相紙：Anderson 與 Ellison（JAIC 31，1992）圖 13，Kodak Ektacolor 37 RC 在 26°C、60% RH 自然存放 12 年的逐年平均，
///   以最小平方法求得；同一張圖的白底藍濃度每年增加 0.007，即相紙泛黃。
///   這是較潮濕的保存條件（humidity 100）。同一篇在 24°C、40% RH 以 44 次加速試驗求得青染料 8.49 年損失 10%，
///   其餘兩層與白底要幾十年才變化 0.10（此處取 40 年），為乾燥的保存條件（humidity 0）；兩者之間以速率內插。
///   乾燥時只有青染料明顯消失，相片偏紅；潮濕時三層都褪、紙基泛黃，相片偏黃褐。
/// - 相紙見光（displayLight，每天 12 小時的照度）：染料吸收多少光就分解多少，所以亮部損失的比例遠大於暗部
///   （Wilhelm，JAIC 21，1981），與暗處的等比例褪色不同。每層 dD/dt = −κ(1 − 10^−D)，解為 10^D' − 1 = (10^D − 1)·10^(−κE)。
///   洋紅最怕光（Weaver 與 Long，Topics in Photographic Preservation 13，2009），相片因此偏青綠：Ektacolor 74 RC 照 2600 klux·h，
///   密度 1.0 少 3%（Anderson 與 Larson，1987），換成 κ = 1.287e-5。青：Ektacolor 37 RC 在窗邊一年約 5000 klux·h，陰影少 0.05
///   （Wilhelm，1979），扣掉同一年的暗褪後約為洋紅的三分之一。黃沒有數據，取與青相同。以上三筆都轉引自 McElhone，同刊 5，1993；
///   文中也指出各張相片的差異很大。暗褪與見光褪色同時進行，先算見光再算暗褪。
/// - 電影拷貝（第三版計算；之前與相紙相同）：1982 年以前的 Eastman 彩色拷貝片。Kodak 公布 ECP 7381 在 18°C、50% RH，
///   密度 1.0 損失 0.1、0.2、0.4 各需 4、11、18 年（EBU Tech 3289 表 3.3），最小平方法得青染料每年 0.0262，三點的誤差在 ±0.05 以內。
///   同一份資料的溫度係數（24°C 為 1、19°C 為 1/2、30°C 為 2）與濕度係數（40% 為 1、60% 為 2）以對數內插，
///   換成乾燥（24°C、40% RH）每年 0.044、潮濕（26°C、60% RH）每年 0.112。另外兩層沒有公布，由實際拷貝求得，見 cinema。
///   拷貝印在透明片基上，沒有相紙的泛黃，也不展示，因此不計底色變化與見光褪色。
/// - 負片：同一篇對 Vericolor III 的預測，最不穩定的黃染料 34 年損失 10%；另外兩層只知道更穩定，取相同上限。
/// - Kodachrome：同一篇指出任一染料要一百年以上才損失 10%，取其上限。
/// - Agfacolor 電影正片：沒有數據，沿用幻燈片。Meyer（Bild und Ton 3/1953）記載青染料在暗處最先消失、拷貝轉紅，次序相同；
///   當年的拷貝半年就看得出變化，實際可能更快。
///
/// 較新的幻燈片與相紙穩定得多，年數應視為等效年數。幻燈片量到 24 年、相紙量到 12 年，更久為推算；上限 60 年，可涵蓋 1970 年前後的相片。
/// 幻燈片與負片的底色變化沒有數據，未計入。
public enum PhotoFilmFading {
    public static let range = 0.0...60
    /// 相紙的保存濕度：0 為 24°C、40% RH，100 為 26°C、60% RH。nil 為 100。
    public static let humidityRange = 0.0...100
    /// 相片展示時每天 12 小時的平均照度（lux）：0 為收在暗處，一般室內約 120，窗邊約 1300。nil 為 0。
    public static let displayRange = 0.0...1500
    static let display = SIMD3(4.3e-6, 1.287e-5, 4.3e-6)
    static let slide = SIMD3(0.0240, 0.0011, 0.0033), paper = SIMD3(0.0159, 0.0069, 0.0066)
    static let negative = SIMD3(repeating: 0.0031), kodachrome = SIMD3(repeating: 0.00105)
    static let stain = 0.007
    /// 濕度 0 與 100 時的青染料速率，乘上三層的比例。
    static let dryCinema = 0.0442, humidCinema = 0.1116, cinema = SIMD3(1, 0.05, 0.5)
    static let dryPaper = SIMD3(0.01241, 0.0026, 0.0026), dryStain = 0.0025

    /// remaining 為各層染料剩下的比例；shift 在掃描負片時為中灰的密度變化，在相紙上為泛黃增加的染料量。
    struct Change {
        var remaining = SIMD3<Double>.one, shift = SIMD3<Double>.zero
        /// 見光褪色的 10^(−κE)；1 為沒有見光。
        var displayed = SIMD3<Double>.one

        /// 見光褪色後的染料量。
        func exposed(_ density: SIMD3<Double>) -> SIMD3<Double> {
            displayed == .one ? density : .init((0..<3).map { log10(1 + (pow(10, density[$0]) - 1) * displayed[$0]) })
        }
    }

    /// 黑白、加色網屏與接觸印相沒有生色染料；特藝彩色與即影即有使用另一類染料，沒有數據。
    static func applies(to stock: PhotoFilmStock) -> Bool {
        if stock.isMonochrome || stock.isAdditive || stock.family == "instant" { return false }
        return ![.filmTechnicolor, .filmTechnicolorTwoColor, .filmCyanotype, .filmAlbumen, .filmPalladium].contains(stock)
    }

    /// 底片本身的染料每年損失的比例；相紙另用 paper。
    static func rates(_ profile: PhotoFilmSpectralProfile) -> SIMD3<Double> {
        profile.stock == .filmKodachrome64 || profile.stock == .filmKodachrome1940 ? kodachrome : (profile.reversal ? slide : negative)
    }

    /// light 為掃描光源。沖印店會重新平衡褪色負片的中灰，兩端的偏色與反差損失仍會留下；幻燈片與相紙直接觀看，不修正。
    static func change(_ profile: PhotoFilmSpectralProfile, effects e: PhotoFilmEffects, light: [Double]) -> Change {
        guard let years = e.dyeFading, years > 0, applies(to: profile.stock) else { return Change() }
        func left(_ rates: SIMD3<Double>) -> SIMD3<Double> { .init(exp(-rates.x * years), exp(-rates.y * years), exp(-rates.z * years)) }
        if profile.reversal { return Change(remaining: left(rates(profile))) }
        if e.scannerProfile == .off {
            let humidity = min(1, max(0, (e.fadingHumidity ?? 100) / 100))
            if e.graduated, PhotoFilmPrintMaterial.cinema(e.paperProfile) != nil {
                return Change(remaining: left(cinema * (dryCinema + (humidCinema - dryCinema) * humidity)))
            }
            var change = humidity == 1 ? Change(remaining: left(paper), shift: .init(0, 0, stain * years))
                : Change(remaining: left(dryPaper + (paper - dryPaper) * humidity), shift: .init(0, 0, (dryStain + (stain - dryStain) * humidity) * years))
            if let lux = e.displayLight, lux > 0 {
                let exposure = lux * 12 * 365.25 / 1000 * years
                change.displayed = .init((0..<3).map { pow(10, -display[$0] * exposure) })
            }
            return change
        }
        let remaining = left(rates(profile)), middle = SIMD3<Double>(repeating: profile.middleDensity)
        let fresh = PhotoFilmScanner.signal(middle, profile: profile, light: light)
        let faded = PhotoFilmScanner.signal(middle * remaining, profile: profile, light: light)
        return Change(remaining: remaining, shift: .init((0..<3).map { -log10(faded[$0] / fresh[$0]) }))
    }
}
