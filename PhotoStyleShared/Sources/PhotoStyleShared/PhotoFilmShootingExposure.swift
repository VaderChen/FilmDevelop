import Foundation

/// 拍攝時多曝或少曝，沖印再把中灰調回原位。
///
/// 負片的寬容度大，攝影者常刻意多曝一至三級：場景在特性曲線上整體右移，暗部離開趾部而有層次，
/// 亮部較早進入肩部而變淡；少曝則讓暗部落在趾部，顯得灰濁。相紙與掃描器維持原本的反差設定，只補償中灰的明暗，
/// 因此差別來自曲線的形狀，不是整張變亮。幻燈片與即影即有沒有沖印補償這一步，不適用。
///
/// 染料雲的起伏隨曝光遞減，多曝的彩色底片顆粒變細；銀粒的起伏與密度的平方根成正比，多曝的黑白底片反而變粗。
public enum PhotoFilmShootingExposure {
    public static let range = -2.0...4.0
    /// 少曝時片基沒有被黑點扣除的比例。依 Portra 400 每級曝光、固定白平衡的 Noritsu HS-1800 掃描校正：
    /// 中間調對齊後，最暗處的 L* 由正常曝光的 1 左右，少曝一級升到 2～4、少曝兩級升到 12～14。
    static let residualBase = 0.4
    /// 90% 的白變暗多少級以內不另外提亮（設計值）。
    static let whiteTolerance = 0.2

    /// 只適用於有特性曲線、且經沖印或掃描補償的負片。
    static func applies(to stock: PhotoFilmStock) -> Bool { stock.supportsPushProcessing && !stock.isReversal }

    static func stops(_ stock: PhotoFilmStock, effects: PhotoFilmEffects) -> Double {
        guard let value = effects.shootingExposure, value.isFinite, applies(to: stock) else { return 0 }
        return min(range.upperBound, max(range.lowerBound, value))
    }

    /// 顆粒相對於正常曝光的倍率。
    public static func grain(_ stock: PhotoFilmStock?, effects: PhotoFilmEffects) -> Double {
        guard let stock, let profile = PhotoFilmSpectralProfile.all.first(where: { $0.stock == stock }) else { return 1 }
        let stops = stops(stock, effects: effects)
        guard stops != 0 else { return 1 }
        if stock.isMonochrome && !stock.isChromogenic {
            let developed = profile.calibrated(effects.layerCalibration ?? 0).pushed(effects.pushProcessing ?? 0)
            return (max(0.02, developed.density(stops)) / max(0.02, developed.density(0))).squareRoot()
        }
        // 與顆粒的影調分配相同：暗部 1、中灰 0.75、亮部 0.45，各相隔約三級。
        return min(1, max(0.45, 0.75 - 0.1 * stops)) / 0.75
    }
}

extension PhotoFilmSpectralProfile {
    /// 場景多曝的級數等於曲線往左移動同樣的級數。掃描器與相紙仍依正常曝光的中灰斜率設定。
    func exposed(_ effects: PhotoFilmEffects) -> Self {
        let stops = PhotoFilmShootingExposure.stops(stock, effects: effects)
        guard stops != 0 else { return self }
        var result = self
        result.toe -= stops; result.shoulder -= stops
        result.normalSlope = slope
        if stops < 0 {
            // 底片太薄時，提亮中灰也會把片基提亮；掃描器的黑點只跟上一部分，留下灰濁的暗部。
            let lifted = 1 - pow(2, (result.density(0) - density(0)) / slope)
            result.baseSubtraction *= 1 - PhotoFilmShootingExposure.residualBase * lifted
        } else {
            // 底片飽和後亮部不再變濃，只補中灰會讓白色發灰；沖印時改為提亮整張，成為偏亮、淡薄的畫面。
            let white = PhotoFilmScanner.Highlight.white, tolerance = PhotoFilmShootingExposure.whiteTolerance
            let loss = max(0, (density(white) - density(0)) - (result.density(white) - result.density(0))) / slope
            result.printLift = (loss - tolerance * (1 - exp(-loss / tolerance))) * slope
        }
        return result
    }
}
