import CoreImage
import Foundation
import simd

/// 紅外線黑白片真正收到的曝光：濾鏡放行的可見光加上濾鏡擋不住的近紅外光。
///
/// 照片沒有記錄近紅外光，只能由顏色推估。推估式以實測反射光譜擬合：NASA ECOSTRESS 的混凝土、磚、木、油漆、土壤、樹皮、
/// 葉片、雪與水共 78 筆，NIST 100 位受試者膚色的 4 組平均，以及植物與這些材質的混合色（葉緣與失焦的背景都是混合色，
/// 只用單一材質擬合會在花與葉的交界留下黑邊）。紅外光的誤差中位數，單一材質為 0.27 級、混合色為 0.26 級。
/// 綠色塗料會被誤認為葉片而過亮，藍色染料會過暗。
///
/// 在乳劑捕光之前換算，清晰度、紅暈與顆粒才會依底片看到的亮度計算；葉片因此會發光。
public enum PhotoFilmInfraredExposure {
    /// 紅外（712 nm 以上）與可見光的曝光比例，不加濾鏡：Kodak F-13 的感光光譜（密度 0.3 與 0.6 的平均）乘上 5500 K 日光。
    /// 由它算出的濾鏡倍率與同一份資料的建議感度，相差約 1.4～2 倍；那是實際景物的紅外反射高於可見光所致。
    static let infrared = 0.366
    /// 依原廠的建議感度拍攝：加 25 號紅濾鏡時為 EI 50，由感光光譜以中性灰推得 36，因此少曝光 0.47 級，替綠葉與膚色留下亮部層次。
    static let metering = 36.0 / 50
    /// 每種濾鏡放行的可見光（不加濾鏡為 1），以及以線性 RGB 計算這部分曝光的權重；與 13 波段的計算相差 0.02 級。
    static func visible(_ filter: PhotoFilmEffects.MonochromeFilter) -> (amount: Double, weights: SIMD3<Double>) {
        switch filter {
        case .none: return (1, .init(0.213, 0.066, 0.721))
        case .yellow: return (0.3712, .init(0.561, 0.159, 0.280))
        case .orange: return (0.2549, .init(0.798, 0.113, 0.089))
        case .red: return (0.1977, .init(0.895, 0.025, 0.080))
        case .green: return (0.1652, .init(0.232, 0.316, 0.452))
        }
    }
    /// 藍天與散射光依紅與藍的比例外推；散射隨波長 0.5～4 次方遞減時，指數都在 0.50～0.57。
    static let skyFalloff = 0.55
    /// 紅、褐色材質的紅外反射繼續升高，比例為紅色高出綠色的部分。
    static let warmGain = 0.35
    /// 葉綠素吸收藍光與紅光、放行紅外光：綠色高出藍色越多，紅外光越強。foliageLimit（中灰為 0.18）只壓住過曝的草地；
    /// 設得更低會把樹叢的明暗壓平，因為陰影裡的葉片與陽光下的葉片，紅外光同樣與照明成正比。
    static let foliageGain = 5.7, foliageLimit = 2.5
    /// 綠比藍高出的比例達到這個值時完全作用；膚色、磚與木頭的綠藍差距較小，只受少量影響。
    static let foliageBlue = 0.4
    /// 綠減紅的比例在這個範圍內逐漸作用；綠葉約 0.5、枯葉與混合色約為 0、紅花低於下限。
    static let foliageRed = (-0.9, 0.2)

    struct Response { let visible: SIMD3<Double>, infrared: Double }
    static func applies(to stock: PhotoFilmStock?) -> Bool { stock == .filmHighSpeedInfrared }
    static func response(_ effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> Response? {
        guard applies(to: stock), strength.isFinite, strength > 0 else { return nil }
        let amount = min(100, max(0, effects.monochromeFilterStrength)) / 100 * min(1, strength)
        let open = visible(.none), filtered = visible(effects.monochromeFilter)
        let light = open.weights * (1 - amount) + filtered.weights * (filtered.amount * amount)
        let total = (1 - amount + filtered.amount * amount + infrared) / metering
        return Response(visible: light / total, infrared: infrared / total)
    }
    /// 由線性場景色推估近紅外光；中性色的紅外光與可見光相同。
    static func estimate(_ rgb: SIMD3<Double>) -> Double {
        func smooth(_ low: Double, _ high: Double, _ x: Double) -> Double {
            let t = min(1, max(0, (x - low) / (high - low)))
            return t * t * (3 - 2 * t)
        }
        let c = simd_max(rgb, .zero)
        let base = c.x * pow(min(1, max(c.x, 1e-7) / max(c.z, 1e-7)), skyFalloff) + warmGain * max(0, c.x - c.y)
        let leaf = foliageGain * max(0, c.y - c.z) * smooth(0, foliageBlue, (c.y - c.z) / max(1e-7, c.y))
            * smooth(foliageRed.0, foliageRed.1, (c.y - c.x) / max(1e-7, max(c.x, c.y)))
        return base + max(0, foliageLimit - base) * leaf / (foliageLimit + leaf)
    }

    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static let kernel = PhotoGPUColorKernel.make("infraredExposure",
        parameters: "__sample src, vec3 visible, float infrared, vec4 estimate, vec3 foliage, float amount", body: """
        if(src.a<=0.0) return vec4(0.0);
        vec3 c=max(src.rgb/src.a,vec3(0.0));
        float base=c.r*pow(min(1.0,max(c.r,0.0000001)/max(c.b,0.0000001)),estimate.x)+estimate.y*max(0.0,c.r-c.g);
        float leaf=estimate.z*max(0.0,c.g-c.b)*smoothstep(0.0,foliage.x,(c.g-c.b)/max(0.0000001,c.g))
            *smoothstep(foliage.y,foliage.z,(c.g-c.r)/max(0.0000001,max(c.r,c.g)));
        float light=dot(c,visible)+infrared*(base+max(0.0,estimate.w-base)*leaf/(estimate.w+leaf));
        return vec4(mix(src.rgb,vec3(light*src.a),amount),src.a);
        """)
    public static func apply(to image: CIImage, effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> CIImage {
        guard let response = response(effects, strength: strength, stock: stock), let linear = image.matchedFromWorkingSpace(to: space),
              let result = kernel?.apply(extent: image.extent, arguments: [linear,
                CIVector(x: response.visible.x, y: response.visible.y, z: response.visible.z), response.infrared,
                CIVector(x: skyFalloff, y: warmGain, z: foliageGain, w: foliageLimit),
                CIVector(x: foliageBlue, y: foliageRed.0, z: foliageRed.1), min(1, strength)]) else { return image }
        return (result.matchedToWorkingSpace(from: space) ?? image).cropped(to: image.extent)
    }
}
