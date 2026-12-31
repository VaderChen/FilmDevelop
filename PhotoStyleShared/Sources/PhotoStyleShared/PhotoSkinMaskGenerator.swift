import CoreImage

public enum PhotoSkinMaskProfile: Sendable {
    case app
    case plan
}

public enum PhotoSkinMaskGenerator {
    private static let kernel = CIColorKernel(source: """
        kernel vec4 skinMask(__sample s, float revised, float refined) {
            if(s.a<=0.0) return vec4(0.0,0.0,0.0,1.0);
            vec3 rgb = s.rgb / s.a;
            float sourceLuma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
            // 只正規化辨識訊號：欠曝膚色沿用色相／彩度判定，不改動照片曝光。
            rgb *= max(1.0, 0.18 / max(sourceLuma, 0.00001));
            float r = rgb.r;
            float g = rgb.g;
            float b = rgb.b;
            float l = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
            float maxc = max(r, max(g, b));
            float minc = min(r, min(g, b));
            float chroma = maxc - minc;
            float saturation = chroma / max(maxc, 0.001);
            float cb = (b - l) * 0.565;
            float cr = (r - l) * 0.713;
            float hue = 0.0;
            if (chroma > 0.0001) {
                if (maxc == r) {
                    hue = (g - b) / chroma;
                    if (hue < 0.0) { hue += 6.0; }
                } else if (maxc == g) {
                    hue = ((b - r) / chroma) + 2.0;
                } else {
                    hue = ((r - g) / chroma) + 4.0;
                }
                hue *= 60.0;
            }

            float lumaMask = smoothstep(0.0005, 0.01, sourceLuma) * (1.0 - smoothstep(0.96, 1.0, sourceLuma));
            // 修訂後彩度的下限依亮度而定：皮膚在線性光中的彩度約 0.7，只有亮部的淺膚會低到 0.2；
            // 暗部的鬍鬚、頭髮與灰色背景不到 0.4，原本全部放行，美白時會一起變亮。
            float bright = smoothstep(0.02, 0.35, sourceLuma);
            float saturationMask = smoothstep(mix(0.015, mix(0.18, 0.03, bright), revised), mix(0.080, mix(0.42, 0.14, bright), revised), saturation) * (1.0 - smoothstep(mix(0.76, 0.93, revised), mix(0.96, 1.0, revised), saturation));

            float rgbNormal = smoothstep(0.24, 0.38, r)
                * smoothstep(0.10, 0.18, g)
                * smoothstep(0.04, 0.10, b)
                * smoothstep(0.035, 0.10, chroma)
                * smoothstep(-0.03, 0.07, r - g)
                * smoothstep(-0.04, 0.08, r - b)
                * (1.0 - smoothstep(0.32, 0.58, abs(r - g)))
                * (1.0 - smoothstep(0.02, 0.20, g - r));

            float rgbBright = smoothstep(0.72, 0.86, r)
                * smoothstep(0.66, 0.82, g)
                * smoothstep(0.54, 0.72, b)
                * (1.0 - smoothstep(0.06, 0.18, abs(r - g)))
                * smoothstep(-0.02, 0.07, r - b)
                * smoothstep(-0.02, 0.07, g - b);

            float ycbcrFamily = smoothstep(-0.245, -0.185, cb)
                * (1.0 - smoothstep(0.010, 0.070, cb))
                * smoothstep(0.015, 0.070, cr)
                * (1.0 - smoothstep(0.205, 0.280, cr));

            float hueLow = 1.0 - smoothstep(48.0, 76.0, hue);
            float hueHigh = smoothstep(332.0, 348.0, hue);
            float hsvFamily = max(hueLow, hueHigh)
                * smoothstep(0.05, 0.18, saturation)
                * (1.0 - smoothstep(mix(0.72, 0.93, refined), mix(0.92, 1.0, refined), saturation))
                * smoothstep(0.12, 0.24, maxc);

            float warmFamily = smoothstep(-0.16, 0.035, r - b)
                * (1.0 - smoothstep(0.30, 0.58, abs(r - g)))
                * (1.0 - smoothstep(0.04, 0.24, g - r));

            float skinFamily = max(max(rgbNormal, rgbBright), max(ycbcrFamily, max(hsvFamily, warmFamily)));
            // 亮度正規化不應把非膚色色相擴充進遮罩。
            // 修訂後放寬上限：暖光下的棕色皮膚在線性光中的彩度可達 0.9，原本會被切成斑塊。
            // 第二版再放寬：曬紅或紅潤的臉頰原本落在門檻外，美白時周圍變亮而它不變，紅斑反而更明顯。
            // 大紅衣物與唇膏的比值在 0.8 以上，仍然排除。
            float redProtection = 1.0-smoothstep(mix(mix(0.35,0.48,revised),0.60,refined),mix(mix(0.55,0.56,revised),0.74,refined),(r-g)/max(r+g+b,0.00001));
            float m = s.a>0.0 ? clamp(lumaMask * saturationMask * skinFamily * max(hueLow, hueHigh) * redProtection, 0.0, 1.0) : 0.0;
            return vec4(m, m, m, 1.0);
        }
        """)

    private static let protection = PhotoGPUColorKernel.make("skinMaskProtection",
        parameters: "__sample refined, __sample raw", body: """
        float m=clamp(refined.r,0.0,1.0)*smoothstep(0.0,0.15,clamp(raw.r,0.0,1.0));
        return vec4(m,m,m,1.0);
        """)

    private static let subjectGate = PhotoGPUColorKernel.make("skinSubjectGate",
        parameters: "__sample skin, __sample person", body: """
        float m=skin.r*clamp(person.r,0.0,1.0);
        return vec4(m,m,m,1.0);
        """)

    public static func make(from image: CIImage, personMask: CIImage?, profile: PhotoSkinMaskProfile, revised: Bool = false,
                            refined isRefined: Bool = false) -> CIImage {
        let extent = image.extent
        guard !extent.isEmpty, !extent.isInfinite else { return CIImage.empty() }
        let rawMask: CIImage
        if let kernel,
           let output = kernel.apply(extent: extent, arguments: [image, revised ? 1 : 0, isRefined ? 1 : 0]) {
            rawMask = output
        } else {
            rawMask = CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: 1)).cropped(to: extent)
        }

        let masked: CIImage
        if let personMask {
            masked = subjectGate?.apply(extent: extent, arguments: [rawMask, personMask])
                ?? CIImage(color: .black).cropped(to: extent)
        } else {
            masked = rawMask
        }

        let radiusScale = radiusScale(for: extent, profile: profile)
        let refined = PhotoGuidedMaskRefiner.refine(
            masked, guidedBy: image, radius: max(2, 4 * radiusScale), epsilon: 0.0004, revised: revised
        )
        // 平滑遮罩後再次保護原本不可信的像素，避免滲入唇色、眼眉及人物外。
        return protection?.apply(extent: extent, arguments: [refined, masked]) ?? masked
    }

    private static func radiusScale(for extent: CGRect, profile: PhotoSkinMaskProfile) -> Double {
        switch profile {
        case .app:
            return max(min(extent.width, extent.height) / 1600, 0.5)
        case .plan:
            return min(max(max(extent.width, extent.height) / 1024, 0.5), 3)
        }
    }
}
