import CoreImage

public enum PhotoMonochromeProfile: Sendable {
    case noir
    case desaturate
}

public enum PhotoImageEffectsProcessor {
    public static func colorControls(
        _ image: CIImage,
        saturation: Double = 1,
        brightness: Double = 0,
        contrast: Double = 1
    ) -> CIImage {
        // Exact identity: avoid a graph node, GPU pass and native-stage readback.
        guard saturation != 1 || brightness != 0 || contrast != 1 else { return image }
        return image.applyingFilter("CIColorControls", parameters: [
            kCIInputSaturationKey: saturation,
            kCIInputBrightnessKey: brightness,
            kCIInputContrastKey: contrast
        ])
    }

    // CIColorControls 在線性光以 0.5 為軸調整反差，暗部會整段變成負值。
    // 位移改為由零逐漸加入：中間調以上相同，黑位附近保留階調且單調。
    private static let toeContrastKernel = PhotoGPUColorKernel.make("toeContrast",
        parameters: "__sample source, float contrast, float offset, float toe", body: """
        if(source.a<=0.0) return vec4(0.0);
        vec3 rgb=source.rgb/source.a;
        vec3 above=contrast*rgb-offset*(vec3(1.0)-exp(-max(rgb,vec3(0.0))/toe));
        vec3 below=rgb*(contrast-offset/toe);
        return vec4(mix(below,above,step(vec3(0.0),rgb))*source.a,source.a);
        """)

    /// 線性光反差。toe 為暗部過渡的寬度，需大於 offset / contrast 才會單調。
    public static func toeContrast(_ image: CIImage, contrast: Double, brightness: Double, toe: Double) -> CIImage {
        let offset = 0.5 * (contrast - 1) - brightness
        guard offset > 0, toe > offset / contrast, let toeContrastKernel,
              let output = toeContrastKernel.apply(extent: image.extent, arguments: [image, contrast, offset, toe]) else {
            return colorControls(image, brightness: brightness, contrast: contrast)
        }
        return output
    }

    private static let toeCastKernel = PhotoGPUColorKernel.make("toeCast",
        parameters: "__sample source, vec3 bias, float toe", body: """
        if(source.a<=0.0) return vec4(0.0);
        vec3 rgb=source.rgb/source.a;
        return vec4((rgb+bias*(vec3(1.0)-exp(-max(rgb,vec3(0.0))/toe)))*source.a,source.a);
        """)

    /// 色偏由零漸入：黑維持黑，toe 需大於偏移量才會單調。
    public static func toeCast(_ image: CIImage, bias: CIVector, toe: Double) -> CIImage {
        toeCastKernel?.apply(extent: image.extent, arguments: [image, bias, toe]) ?? image
    }

    private static let luminanceKernel = PhotoGPUColorKernel.make("sharpenSource",
        parameters: "__sample source", body: """
        return vec4(vec3(dot(source.rgb,vec3(0.2126,0.7152,0.0722))),source.a);
        """)
    private static let sharpenKernel = PhotoGPUColorKernel.make("sharpenLuminance",
        parameters: "__sample source, __sample sharpened", body: """
        float y=dot(source.rgb,vec3(0.2126,0.7152,0.0722));
        return vec4(source.rgb*(1.0+clamp((sharpened.r-y)/max(y,0.0001),-0.5,0.5)),source.a);
        """)

    /// CISharpenLuminance 實際上逐通道銳化，飽和邊緣旁的灰色會染上互補色。
    /// 這裡只取亮度的變化，等比例套回三個通道；增減限制在一半以內，暗部緊鄰亮部時不會變成黑線。
    public static func sharpenLuminance(_ image: CIImage, sharpness: Double) -> CIImage {
        guard let luminance = luminanceKernel?.apply(extent: image.extent, arguments: [image]),
              let output = sharpenKernel?.apply(extent: image.extent, arguments: [image,
                luminance.applyingFilter("CISharpenLuminance", parameters: [kCIInputSharpnessKey: sharpness])]) else { return image }
        return output
    }

    public static func monochrome(_ image: CIImage, profile: PhotoMonochromeProfile) -> CIImage {
        switch profile {
        case .noir:
            return image.applyingFilter("CIPhotoEffectNoir")
        case .desaturate:
            return colorControls(image, saturation: 0)
        }
    }

    private static let mixKernel = PhotoGPUColorKernel.make("exactMix",
        parameters: "__sample original, __sample filtered, float amount", body: "return mix(original,filtered,amount);")

    /// CIDissolveTransition 在比例 0.01 以下直接給原圖、0.99 以上直接給目標圖，強度 1 因此等於 0、99 等於 100；
    /// exact 為 true 時這兩段改用自己的混合。
    public static func blend(_ filtered: CIImage, with original: CIImage, opacity: Double, exact: Bool = false) -> CIImage {
        let opacity = opacity.isFinite ? min(max(opacity, 0), 1) : 0
        if opacity <= 0 { return original }
        if opacity >= 1 { return filtered }
        if exact, opacity <= 0.01 || opacity >= 0.99,
           let mixed = mixKernel?.apply(extent: original.extent.union(filtered.extent), arguments: [original, filtered, opacity]) { return mixed }
        // 效果強度是兩個處理狀態的插值；圖層疊加會重複計入原片覆蓋率。
        return original.applyingFilter("CIDissolveTransition", parameters: [
            kCIInputTargetImageKey: filtered,
            kCIInputTimeKey: opacity
        ])
    }

    public static func fade(_ image: CIImage, amount: Double) -> CIImage {
        let amount = min(max(amount, 0), 1)
        guard amount > 0.005 else { return image }
        let lift = min(0.18, amount * 0.18)
        return image.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: 1 - lift * 0.25, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: 1 - lift * 0.20, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: 1 - lift * 0.18, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
            "inputBiasVector": CIVector(x: lift, y: lift, z: lift, w: 0)
        ])
    }

    public static func soften(_ image: CIImage, amount: Double) -> CIImage {
        let amount = min(max(amount, 0), 1)
        guard amount > 0.005 else { return image }
        let scale = min(max(max(image.extent.width, image.extent.height) / 1024, 0.5), 3)
        let radius = (0.75 + amount * 7) * scale
        let opacity = min(0.66, amount * 1.18)
        let softened = image.clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius])
            .cropped(to: image.extent)
        return blend(softened, with: image, opacity: opacity)
    }
}
