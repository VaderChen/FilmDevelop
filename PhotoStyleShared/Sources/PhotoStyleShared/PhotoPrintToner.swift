import CoreImage

/// 黑白相片的化學調色：影像銀轉成有色化合物，依相片密度計算。
///
/// 行為依原廠文件：Kodak G-23《Toning Black-and-White Materials》與 ILFORD《Toning》（2001）。
/// - 硫化、鐵藍先作用於亮部，未完成時暗部仍是黑色的銀。轉換量以 C = b(1 − e^(−D/b)) 表示，
///   b 為藥液能轉換的密度，隨程度增加；程度 100 時全部轉換。
/// - 硒、金依比例轉換。Kodak 的曲線顯示硒調色前後在密度約 1.9 以前相同，最大密度由約 2.12 升至 2.31。
/// - 硫化降低密度，鐵藍提高密度，金與硒的中間調密度不變。
/// 顏色由各色版的密度比例決定。原廠只有文字描述，沒有查到量測值；這些比例是依描述設定的近似。
enum PhotoPrintToner {
    /// 每單位影像銀轉換後，紅、綠、藍色版的密度；依比例轉換者的亮度在密度 1 時不變。
    static func densities(_ toner: PhotoFilmEffects.PrintToner) -> SIMD3<Double>? {
        switch toner {
        case .none: return nil
        case .sepia: return .init(0.767, 0.903, 1.083)
        case .selenium: return .init(0.918, 1.027, 1.007)
        case .gold: return .init(1.045, 0.995, 0.926)
        case .blue: return .init(1.384, 1.049, 0.839)
        }
    }
    static func highlightsFirst(_ toner: PhotoFilmEffects.PrintToner) -> Bool { toner == .sepia || toner == .blue }
    static let maximumDensityGain = 0.19

    /// 各色版密度的增量；reference 供測試核對三個後端。
    static func shift(density: Double, toner: PhotoFilmEffects.PrintToner, amount: Double) -> SIMD3<Double> {
        guard let k = densities(toner), amount > 0 else { return .zero }
        let a = min(1, amount), d = min(4, max(0, density))
        let b = a / max(1e-4, 1 - a), converted = highlightsFirst(toner) && a < 1 ? b * (1 - exp(-d / b)) : a * d
        let t = min(1, max(0, (d - 1.9) / 0.22)), gain = toner == .selenium ? maximumDensityGain * a * t * t * (3 - 2 * t) : 0
        return converted * (k - 1) + SIMD3(repeating: gain)
    }

    static func isActive(_ effects: PhotoFilmEffects) -> Bool {
        (effects.printToner ?? .none) != .none && (effects.tonerAmount ?? 100) > 0
    }

    // shape：x 為亮部優先時藥液能轉換的密度，0 表示依比例；y 為比例；z 為最大密度增量；w 為整體強度。
    private static let kernel = PhotoGPUColorKernel.make("printToner", parameters: "__sample s, vec3 tint, vec4 shape", body: """
        float y=s.a>0.0 ? s.r/s.a : 0.0;
        float d=clamp(-log2(max(y,0.0001))*0.30103,0.0,4.0);
        float converted=shape.x>0.0 ? shape.x*(1.0-exp(-d/shape.x)) : shape.y*d;
        float t=clamp((d-1.9)/0.22,0.0,1.0);
        vec3 shift=converted*tint+vec3(shape.z*t*t*(3.0-2.0*t));
        return vec4(s.rgb*mix(vec3(1.0),exp2(-3.321928*shift),shape.w),s.a);
        """)

    /// 輸入須為已去色的成品；未選用時傳回原圖。
    /// 風格強度的標準值是 0.5，此時即完整套用；低於標準值才逐漸淡出。
    static func apply(to image: CIImage, effects: PhotoFilmEffects, strength: Double) -> CIImage {
        let toner = effects.printToner ?? .none, a = min(1, max(0, (effects.tonerAmount ?? 100) / 100))
        guard a > 0, let k = densities(toner), let kernel else { return image }
        let edge = highlightsFirst(toner) && a < 1
        return kernel.apply(extent: image.extent, arguments: [image, CIVector(x: k.x - 1, y: k.y - 1, z: k.z - 1),
            CIVector(x: edge ? a / max(1e-4, 1 - a) : 0, y: a, z: toner == .selenium ? maximumDensityGain * a : 0,
                     w: strength.isFinite ? min(1, max(0, strength * 2)) : 0)]) ?? image
    }
}

public enum PhotoPrintTonerProcessor {
    public static func isActive(_ effects: PhotoFilmEffects) -> Bool { PhotoPrintToner.isActive(effects) }
    public static func apply(to image: CIImage, effects: PhotoFilmEffects, strength: Double) -> CIImage {
        PhotoPrintToner.apply(to: image, effects: effects, strength: strength)
    }
}
