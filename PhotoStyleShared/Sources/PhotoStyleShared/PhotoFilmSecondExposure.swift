import CoreImage
import Foundation

/// 中途曝光（Sabattier 效應，俗稱 solarization）：底片顯影到一半時再均勻照一次光，然後沖完。
///
/// 已經感光的部分對第二次曝光幾乎沒有反應：銀粒擋住光線，乳劑也失去感度；沒感光的暗部則被第二次曝光染黑。
/// 負片的總密度因此是「第一次曝光的負像＋第二次曝光的反轉像」，特性曲線成為中間下凹的谷形
/// （Stevens 與 Norrish，1937；Rainwater，1997；整理見 unblinkingeye.com 的 Print Solarization）。印成相片後，
/// 亮部維持正常，最暗處反轉成灰，兩者之間是密度最低、印出來最黑的一段。明暗交界必然經過這個谷，光線在乳劑裡
/// 擴散又使它向暗側加寬，便是輪廓上的黑線（Mackie line）。
///
/// 黑白底片的密度只由曝光量決定，所以改寫成等效的曝光量：E + light × exp(−(E／threshold)^power)。E 為第一次曝光，中灰為 0.18。
/// 曲線的形狀依文獻；反轉的位置、反轉後的灰階與黑線寬度隨沖洗條件而異，沒有單一的量測值，為設計值。
public enum PhotoFilmSecondExposure {
    struct Model: Sendable {
        /// 完全沒感光處得到的曝光、失去感度的曝光量與快慢。0.22 讓最黑處印成比中灰略亮；0.02 約在中灰以下 3.2 級。
        let light = 0.22, threshold = 0.02, power = 1.8
        /// 擴散到周圍的光所占的比例，以及在底片上的距離（mm）。比例低於 0.1 時，黑線只來自像素邊緣的混合，影像越大越細，全尺寸匯出會看不到。
        let scatter = 0.2, reach = 0.14
    }
    static func model(_ stock: PhotoFilmStock?) -> Model? { stock == .filmSolarization ? Model() : nil }
    static let luminance = SIMD3(0.2126729, 0.7151522, 0.0721750)

    /// 第二次曝光後的等效曝光量；level 為含擴散光的第一次曝光。
    static func added(_ level: Double, model m: Model) -> Double { m.light * exp(-pow(max(0, level) / m.threshold, m.power)) }

    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static let kernel = PhotoGPUColorKernel.make("secondExposure",
        parameters: "__sample src, __sample around, vec3 weights, vec4 model", body: """
        if(src.a<=0.0) return vec4(0.0);
        float own=dot(src.rgb,weights)/src.a, near=dot(around.rgb,weights)/max(around.a,0.0001);
        float level=max(mix(own,near,model.w),0.0);
        return vec4(src.rgb+vec3(model.x*exp(-pow(level/model.y,model.z))*src.a),src.a);
        """)

    public static func apply(to image: CIImage, effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> CIImage {
        guard let m = model(stock), strength.isFinite, strength > 0, let linear = image.matchedFromWorkingSpace(to: space) else { return image }
        let effects = effects.clamped(), extent = image.extent
        let sigma = max(extent.width, extent.height) * m.reach / effects.visibleWidthMM
        guard sigma.isFinite else { return image }
        let around = linear.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: sigma]).cropped(to: extent)
        guard let result = kernel?.apply(extent: extent, arguments: [linear, around, CIVector(x: luminance.x, y: luminance.y, z: luminance.z),
            CIVector(x: m.light * min(1, strength), y: m.threshold, z: m.power, w: m.scatter)]) else { return image }
        return (result.matchedToWorkingSpace(from: space) ?? image).cropped(to: extent)
    }
}
