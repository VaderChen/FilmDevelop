import CoreImage

public enum PhotoToneRegion: Sendable {
    case shadows
    case midtones
    case highlights
}

public enum PhotoToneMaskProfile: Sendable {
    case layered
    case balanced
}

public struct PhotoToneMasks: Sendable {
    static let packedHelpers = """
    float toneGaussian(float stops, float negativeSigma, float positiveSigma) {
        float sigma = stops < 0.0 ? negativeSigma : positiveSigma;
        float normalized = stops / max(sigma, 0.0001);
        return exp2(-0.5 * normalized * normalized);
    }
    """
    static let packedParameters = """
        float middleGray,
        float shadowStart,
        float shadowEnd,
        float highlightStart,
        float highlightEnd,
        float negativeSigma,
        float positiveSigma
    """
    /// source 為預乘 alpha 的線性像素；傳回 RGB＝暗部、中間調與亮部的權重。
    static let packedBody = """
        // Coverage must not move the same scene color into a darker tone zone.
        // Fully transparent samples have no tone contribution; avoid 0/0.
        if (source.a <= 0.0) { return vec4(0.0, 0.0, 0.0, 1.0); }
        vec3 color = source.rgb / source.a;
        // Extended linear RGB can contain negative channels. Bound luminance
        // after weighting, rather than changing it by clipping channels first.
        float luminance = max(dot(color, vec3(0.2126, 0.7152, 0.0722)), 0.0);
        float stops = log2(max(luminance, 0.000001) / max(middleGray, 0.0001));
        float shadowWeight = 1.0 - smoothstep(shadowStart, shadowEnd, stops);
        float midtoneWeight = toneGaussian(stops, negativeSigma, positiveSigma);
        float highlightWeight = smoothstep(highlightStart, highlightEnd, stops);
        float totalWeight = max(
            shadowWeight + midtoneWeight + highlightWeight,
            0.0001
        );
        return vec4(
            shadowWeight / totalWeight,
            midtoneWeight / totalWeight,
            highlightWeight / totalWeight,
            1.0
        );
    """
    private static let packedMaskKernel = CIColorKernel(source: """
    \(packedHelpers)
    kernel vec4 logarithmicToneMasks(__sample source, \(packedParameters)) {
    \(packedBody)
    }
    """)

    let profile: PhotoToneMaskProfile
    let middleGray: Double

    /// 三張權重依序放在 RGB 通道。同時需要三者的核心直接讀這一張，不必讓同一張圖被展開三次。
    let packed: CIImage
    public let shadows: CIImage
    public let midtones: CIImage
    public let highlights: CIImage

    public init(
        input: CIImage,
        profile: PhotoToneMaskProfile,
        middleGray: Double = 0.18,
        renderContext: CIContext? = nil
    ) {
        self.profile = profile
        self.middleGray = middleGray
        var packed = Self.packedMasks(
            from: input,
            profile: profile,
            middleGray: middleGray
        )
        // 三張權重放在同一張影像的 RGB 通道一起細化，不重複讀取原尺寸來源三次。
        if profile == .layered {
            packed = PhotoFastGuidedFilter.smoothChannels(
                packed,
                maximumSampleShortEdge: 256,
                epsilon: 0.0008,
                renderContext: renderContext
            ).cropped(to: packed.extent)
        }
        self.packed = packed
        shadows = Self.channelMask(from: packed, region: .shadows)
        midtones = Self.channelMask(from: packed, region: .midtones)
        highlights = Self.channelMask(from: packed, region: .highlights)
    }

    public func mask(for region: PhotoToneRegion) -> CIImage {
        switch region {
        case .shadows: shadows
        case .midtones: midtones
        case .highlights: highlights
        }
    }

    public static func mask(
        from image: CIImage,
        region: PhotoToneRegion,
        profile: PhotoToneMaskProfile,
        middleGray: Double = 0.18
    ) -> CIImage {
        let mask = rawMask(from: image, region: region, profile: profile, middleGray: middleGray)
        return profile == .layered ? refined(mask) : mask
    }

    /// 尚未細化的權重。
    static func rawMask(
        from image: CIImage,
        region: PhotoToneRegion,
        profile: PhotoToneMaskProfile,
        middleGray: Double = 0.18
    ) -> CIImage {
        channelMask(from: packedMasks(from: image, profile: profile, middleGray: middleGray), region: region)
    }

    private static func packedMasks(
        from image: CIImage,
        profile: PhotoToneMaskProfile,
        middleGray: Double
    ) -> CIImage {
        let parameters = parameters(for: profile)
        let fallback = CIImage(
            color: CIColor(red: 0, green: 1, blue: 0, alpha: 1)
        ).cropped(to: image.extent)
        guard !image.extent.isEmpty,
              let packedMaskKernel,
              let output = packedMaskKernel.apply(
                extent: image.extent,
                arguments: [
                    image,
                    Float(min(max(middleGray, 0.01), 0.50)),
                    parameters.shadowStart,
                    parameters.shadowEnd,
                    parameters.highlightStart,
                    parameters.highlightEnd,
                    parameters.negativeSigma,
                    parameters.positiveSigma
                ]
              ) else {
            return fallback
        }
        return output.cropped(to: image.extent)
    }

    private static func channelMask(
        from packed: CIImage,
        region: PhotoToneRegion
    ) -> CIImage {
        let channel = switch region {
        case .shadows: CIVector(x: 1, y: 0, z: 0, w: 0)
        case .midtones: CIVector(x: 0, y: 1, z: 0, w: 0)
        case .highlights: CIVector(x: 0, y: 0, z: 1, w: 0)
        }
        return packed.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": channel,
            "inputGVector": channel,
            "inputBVector": channel,
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1)
        ]).cropped(to: packed.extent)
    }

    private static func refined(_ mask: CIImage) -> CIImage {
        PhotoFastGuidedFilter.smooth(
            mask,
            maximumSampleShortEdge: 256,
            epsilon: 0.0008
        ).cropped(to: mask.extent)
    }

    static func parameters(
        for profile: PhotoToneMaskProfile
    ) -> (
        shadowStart: Float,
        shadowEnd: Float,
        highlightStart: Float,
        highlightEnd: Float,
        negativeSigma: Float,
        positiveSigma: Float
    ) {
        switch profile {
        case .layered:
            return (-1.55, 0.00, 0.55, 2.55, 0.65, 1.35)
        case .balanced:
            return (-1.35, 0.00, 0.85, 2.40, 0.70, 1.25)
        }
    }
}
