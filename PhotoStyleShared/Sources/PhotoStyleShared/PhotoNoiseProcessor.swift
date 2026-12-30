import CoreImage

public enum PhotoGrainProfile: Sendable {
    case overlay
    case softLight
}

public enum PhotoNoiseProcessor {
    public static func denoise(_ image: CIImage, amount: Double, revised: Bool = false, frame: Double = 1) -> CIImage {
        let amount = clamped(amount)
        guard amount > 0.005 else { return image }

        if revised {
            // 線性光的雜訊隨亮度增加，固定門檻會糊掉暗部卻留下亮部雜訊；先轉成近似等量雜訊的平方根編碼。
            // 再分成亮度與兩個色度，色度縮小後以同一個門檻過濾，等於用三倍的力道去除彩色雜點，細節則留在亮度裡。
            // 視窗與門檻依照片尺寸換算（長邊 4000 為準），縮小預覽與全尺寸匯出的效果相同。
            let setting = settings(amount: amount, longEdge: max(image.extent.width, image.extent.height) / frame)
            guard let encoded = encode?.apply(extent: image.extent, arguments: [image]) else { return image }
            let filtered = PhotoGuidedChannelFilter.apply(encoded, radius: Double(setting.radius), epsilon: setting.epsilon)
            return decode?.apply(extent: image.extent, arguments: [filtered]) ?? image
        }
        // 使用與 C++／Vulkan 相同的視窗與噪聲變異量，避免系統濾鏡的
        // 未公開強度曲線造成跨平台手感不同；不加銳化、不裁切 HDR。
        let noise = amount * 0.08
        return PhotoGuidedChannelFilter.apply(image, radius: 2, epsilon: noise * noise)
    }

    public static func addGrain(
        to image: CIImage,
        amount: Double,
        profile: PhotoGrainProfile,
        seed: UInt32 = 0
    ) -> CIImage {
        PhotoEmulsionExposureProcessor.apply(to: image, effects: .neutral,
            amounts: .init(highlights: amount, midtones: amount, shadows: amount), seed: seed)
    }

    /// 色度縮小的倍率；濾波的門檻相對變大。
    static let chroma = 0.35
    static func settings(amount: Double, longEdge: Double) -> (radius: Int, epsilon: Double) {
        let scale = longEdge / 4000, noise = 0.055 * pow(amount, 0.85) * min(1, scale.squareRoot())
        return (max(1, min(8, Int((2 * scale).rounded()))), noise * noise)
    }
    private static let encode = CIColorKernel(source: """
    kernel vec4 noiseEncode(__sample s) {
        if (s.a <= 0.0) return vec4(0.0);
        vec3 v = s.rgb / s.a;
        v = sign(v) * (sqrt(abs(v) + vec3(0.001)) - vec3(0.0316227766));
        float light = 0.25 * (v.r + v.b) + 0.5 * v.g;
        return vec4(vec3(light, \(chroma) * 0.5 * (v.r - v.b), \(chroma) * (v.g - light)) * s.a, s.a);
    }
    """)
    private static let decode = CIColorKernel(source: """
    kernel vec4 noiseDecode(__sample s) {
        if (s.a <= 0.0) return vec4(0.0);
        vec3 c = s.rgb / s.a; c.yz /= \(chroma);
        float rest = c.x - c.z;
        vec3 v = vec3(rest + c.y, c.x + c.z, rest - c.y), u = abs(v) + vec3(0.0316227766);
        return vec4(sign(v) * (u * u - vec3(0.001)) * s.a, s.a);
    }
    """)

    private static func clamped(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }
}
