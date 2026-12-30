import CoreImage
import CoreImage.CIFilterBuiltins

public enum PhotoVignetteProfile: Sendable {
    case app
    case plan
}

public enum PhotoMaskProcessor {
    public static func opacity(_ mask: CIImage, value: Double) -> CIImage {
        let value = value.isNaN ? 0 : min(max(value, 0), 1)
        return mask.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: value, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: value, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: value, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
            "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 0)
        ])
    }
}

public enum PhotoVignetteProcessor {
    public static func applyVignette(
        to image: CIImage,
        amount: Double,
        profile: PhotoVignetteProfile,
        revised: Bool = false
    ) -> CIImage {
        let amount = min(max(amount, 0), 1)
        guard amount > 0.005, isUsableExtent(image.extent) else { return image }
        if revised {
            let extent = image.extent
            return falloffKernel?.apply(extent: extent, arguments: [image, CIVector(x: extent.midX, y: extent.midY),
                2 / hypot(extent.width, extent.height), 1.8 * amount]) ?? image
        }

        let intensity: Double
        let radius: Double
        switch profile {
        case .app:
            intensity = amount * 0.9
            radius = 1.8
        case .plan:
            intensity = min(1.0, amount * 1.1)
            radius = 1.65
        }
        return image.applyingFilter("CIVignette", parameters: [
            kCIInputRadiusKey: radius,
            kCIInputIntensityKey: intensity
        ])
    }

    public static func applyDevignette(
        to image: CIImage,
        amount: Double,
        profile: PhotoVignetteProfile
    ) -> CIImage {
        let amount = min(max(amount, 0), 1)
        guard amount > 0.005, isUsableExtent(image.extent) else { return image }

        // 角落曝光補償採乘法增益；不把純黑抬成灰，也不降低局部反差。
        let linearSpace = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
        guard let linear = image.matchedFromWorkingSpace(to: linearSpace),
              let corrected = devignetteKernel?.apply(extent: image.extent, arguments: [
                linear, cornerMask(extent: image.extent, profile: profile), amount
              ]) else { return image }
        return (corrected.matchedToWorkingSpace(from: linearSpace) ?? image).cropped(to: image.extent)
    }

    // 修訂後的暗角以到角落的距離計算，任何長寬比的角落都一樣暗，且不會歸零；3:2 與原本相近。
    // 系統濾鏡以短邊為單位，寬幅裁切的左右兩側會變成純黑。
    private static let falloffKernel = CIColorKernel(source: """
    kernel vec4 cornerFalloff(__sample image, vec2 center, float scale, float power) {
        float t = min(distance(destCoord(), center) * scale, 1.0);
        return vec4(image.rgb * pow(cos(1.2 * t), power), image.a);
    }
    """)

    private static let devignetteKernel = CIColorKernel(source: """
    kernel vec4 exposureCornerCompensation(__sample image, __sample mask, float amount) {
        return vec4(image.rgb * exp2(amount * clamp(mask.r, 0.0, 1.0)), image.a);
    }
    """)

    public static func cornerMask(extent: CGRect, profile: PhotoVignetteProfile) -> CIImage {
        guard isUsableExtent(extent) else { return CIImage.empty() }
        switch profile {
        case .app:
            let filter = CIFilter.radialGradient()
            filter.center = CGPoint(x: extent.midX, y: extent.midY)
            filter.radius0 = Float(min(extent.width, extent.height) * 0.32)
            filter.radius1 = Float(max(extent.width, extent.height) * 0.78)
            filter.color0 = CIColor(red: 0, green: 0, blue: 0, alpha: 1)
            filter.color1 = CIColor(red: 1, green: 1, blue: 1, alpha: 1)
            return filter.outputImage?.cropped(to: extent) ?? blackMask(extent: extent)

        case .plan:
            let radius = max(max(extent.width, extent.height) * 0.72, 1)
            let gradient = CIFilter.radialGradient()
            gradient.center = CGPoint(x: extent.midX, y: extent.midY)
            gradient.radius0 = Float(radius * 0.52)
            gradient.radius1 = Float(radius)
            gradient.color0 = .black
            gradient.color1 = .white
            // CIRadialGradient supplies clamped t; smoothstep(t) = 3t² − 2t³.
            let smooth = CIFilter.colorPolynomial()
            smooth.inputImage = gradient.outputImage
            let coefficients = CIVector(x: 0, y: 0, z: 3, w: -2)
            smooth.redCoefficients = coefficients
            smooth.greenCoefficients = coefficients
            smooth.blueCoefficients = coefficients
            return smooth.outputImage?.cropped(to: extent) ?? blackMask(extent: extent)
        }
    }

    private static func blackMask(extent: CGRect) -> CIImage {
        CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: 1)).cropped(to: extent)
    }

    private static func isUsableExtent(_ extent: CGRect) -> Bool {
        !extent.isInfinite && !extent.isEmpty
            && extent.minX.isFinite && extent.minY.isFinite
            && extent.maxX.isFinite && extent.maxY.isFinite
    }
}
