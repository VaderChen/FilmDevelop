import CoreImage

/// 默片時代的染色正片：黑白影像印在預先染色的片基上。影像銀是中性的，因此成品等於黑白影像逐點乘上片基的顏色；
/// 亮部是染色，暗部仍是黑色。
///
/// 顏色取自 Kodak Sonochrome 的 16 種染色（Jones，Tinted Films for Sound Positives，Trans. SMPE 13(37)，1929）：
/// - 表 1：反射式碳弧燈下的主波長與視覺透光率；表 2：對鉀、銫光電管的密度。圖 5：Rose Dorée、Aquagreen、Nocturne 的密度光譜。
/// - 原文沒有列出飽和度。以圖 5 的染料形狀，每色用一或兩種染料同時符合主波長、透光率與鉀管密度，求出光譜；
///   Aquagreen 直接採用圖 5。主波長相差 4 nm 以內，透光率相差 6% 以內。
/// - Verdante 另有飽和得多的解；取與表格最相符、也與原文「較淡」的描述一致的一種。
/// 光源取 3800 K，透明片基視為白。最亮的色版固定為 1：實際放映時深色片會更暗，但整場戲都是同一色，眼睛會適應。
/// 超出 sRGB 的 Aquagreen、Turquoise、Azure 以相同亮度混入灰色，收進色域。
enum PhotoBaseTint {
    static func color(_ tint: PhotoFilmEffects.BaseTint) -> SIMD3<Double>? {
        switch tint {
        case .none: return nil
        case .roseDoree: return .init(1, 0.386, 0.438)
        case .peachblow: return .init(1, 0.447, 0.473)
        case .afterglow: return .init(1, 0.494, 0.438)
        case .firelight: return .init(1, 0.524, 0.405)
        case .candleflame: return .init(1, 0.724, 0.468)
        case .sunshine: return .init(1, 0.871, 0.476)
        case .verdante: return .init(0.592, 1, 0.771)
        case .aquagreen: return .init(0.023, 1, 0.781)
        case .turquoise: return .init(0.021, 0.678, 1)
        case .azure: return .init(0.022, 0.412, 1)
        case .nocturne: return .init(0.161, 0.326, 1)
        case .purplehaze: return .init(0.512, 0.476, 1)
        case .fleurDeLis: return .init(0.396, 0.365, 1)
        case .amaranth: return .init(0.963, 0.345, 1)
        case .caprice: return .init(1, 0.512, 0.855)
        case .inferno: return .init(1, 0.17, 0.49)
        }
    }

    /// 各色版的透光率。濃度依密度比例縮放；風格強度的標準值 0.5 即完整套用，低於標準值才淡出。
    static func transmission(_ effects: PhotoFilmEffects, strength: Double) -> SIMD3<Double>? {
        let amount = min(1, max(0, (effects.baseTintAmount ?? 100) / 100)), mix = strength.isFinite ? min(1, max(0, strength * 2)) : 0
        guard amount > 0, mix > 0, let color = color(effects.baseTint ?? .none) else { return nil }
        return SIMD3((0..<3).map { 1 + (pow(color[$0], amount) - 1) * mix })
    }

    private static let kernel = PhotoGPUColorKernel.make("baseTint", parameters: "__sample s, vec3 tint", body: "return vec4(s.rgb*tint,s.a);")
    static func apply(to image: CIImage, effects: PhotoFilmEffects, strength: Double) -> CIImage {
        guard let t = transmission(effects, strength: strength), let kernel else { return image }
        return kernel.apply(extent: image.extent, arguments: [image, CIVector(x: t.x, y: t.y, z: t.z)]) ?? image
    }
}

public enum PhotoBaseTintProcessor {
    public static func isActive(_ effects: PhotoFilmEffects) -> Bool { PhotoBaseTint.transmission(effects, strength: 1) != nil }
    public static func apply(to image: CIImage, effects: PhotoFilmEffects, strength: Double) -> CIImage {
        PhotoBaseTint.apply(to: image, effects: effects, strength: strength)
    }
}
