import CoreImage

/// 片基全反射的紅暈分布。
///
/// 穿過乳劑的光在片基內散開，到達背面時，入射角小於臨界角的部分幾乎都射出底片，只有約 4% 反射；
/// 超過臨界角則完全反射，回到乳劑時已離原點 2t·tanθ。因此亮點周圍先是較暗的間隙，接著是光環，
/// 再以 cos⁴θ 遠遠衰減，與單一高斯模糊的形狀不同。
///
/// 分布由 Fresnel 反射率乘 cos⁴θ 推得，並先計入乳劑內 0.25t 的橫向散射。片基折射率 1.481 取自
/// US2481770 的醋酸片基，厚度 0.13 mm 取自 Kodak E-4050 的 135 規格；此時光環內緣為 1.83t，約 0.24 mm。
/// 下列四個高斯是該分布的擬合：權重合計為 1，處處不為負，1t 以外的面積加權誤差約 10%。
/// 不是特定底片的量測。
enum PhotoFilmHalation {
    static let baseThicknessMM = 0.13
    /// 標準差以片基厚度為單位。
    static let components: [(weight: Double, sigma: Double)] = [(0.764, 0.71), (-2.105, 0.91), (1.724, 1.27), (0.617, 3.47)]

    private static let combine = PhotoGPUColorKernel.make("halationRing",
        parameters: "__sample plain, __sample a, __sample b, __sample c, __sample d, vec4 weights, float ring", body: """
        vec3 spread=max(a.rgb*weights.x+b.rgb*weights.y+c.rgb*weights.z+d.rgb*weights.w,vec3(0.0));
        return vec4(mix(plain.rgb,spread,ring),plain.a);
        """)

    /// 光環比單一高斯寬得多。返照與影像曝在同一層乳劑，顆粒對比因此跟影像相同；原本的合成
    /// 以晶體覆蓋完全遮擋返照，寬光環會變成粗斑點。兩者的平均亮度一樣。
    static let compositeBody = """
    vec3 weights=max(zones.rgb,vec3(0.0));
    float amount=dot(weights,amounts)/max(dot(weights,vec3(1.0)),0.000001);
    float coverage=source.a>0.0 ? clamp(captured.a/source.a,0.0,1.0)/absorption : 0.0;
    float peak=source.a>0.0 ? max(source.r,max(source.g,source.b))/source.a : 0.0;
    float grain=amount*0.35/max(1.0,peak);
    vec3 developed=mix(source.rgb,captured.rgb/absorption,grain);
    return vec4(developed+bounced.rgb*mix(coverage,mix(1.0,coverage,grain),ring),source.a);
    """
    static let composite = PhotoGPUColorKernel.make("halationComposite", parameters: "__sample source, __sample captured, __sample bounced, "
        + "__sample zones, vec3 amounts, float absorption, float ring", body: compositeBody)
    /// 三層顆粒獨立時，各色有自己的顆粒對比；返照仍共用亮度顆粒。
    static let separatedBody = compositeBody.replacingOccurrences(of: "captured.rgb/absorption,grain)", with: "captured.rgb/absorption,min(grain*gain,vec3(1.0)))")
    static let separatedComposite = PhotoGPUColorKernel.make("halationComposite", parameters: "__sample source, __sample captured, __sample bounced, "
        + "__sample zones, vec3 amounts, float absorption, float ring, vec3 gain", body: separatedBody)

    /// 平坦場的平均吸收率，與 emulsionComposite 內的算式相同。
    static func absorption(chroma: Double, clumping: Double, separation: Double = 0) -> Double {
        let mu = 1.2 * 2.598076211 * (0.25 * 0.25 + 0.25 * 0.35 + 0.35 * 0.35) / 3
        var exponent = 0.0, correction = 1.0
        for (depth, own) in [(0.25, 0.0), (0.5, 0), (1.35, 2.1)] {
            let mixed = 0.70 + (depth - 0.70) * chroma
            let layer = mu * (exp(-(mixed + (own - mixed) * separation)) - 1), delta = layer * 0.25 * clumping
            exponent += layer
            correction *= 1 + delta * delta / 6 + pow(delta, 4) / 120
        }
        return 1 - exp(exponent) * correction
    }

    /// 小圖放大到捕獲場時，最外一圈會淡出成半透明；光環的寬模糊會把它往外延伸，使四邊變暗。
    /// 先延伸邊緣再放大，並以整數範圍計算，最外一列才不會只有部分覆蓋。單一高斯只差不到半級，維持原樣讓既有照片不變。
    static func edgeExtended(_ image: CIImage, ring: Double) -> CIImage {
        ring > 0 ? image.clampedToExtent() : image
    }

    /// 反射光擴散後的分布；ring 為 0 時與單一高斯完全相同。pixelsPerMM 為底片上每毫米的取樣數。
    static func spread(_ reflected: CIImage, extent: CGRect, sigma: Double, ring: Double, pixelsPerMM: Double) -> CIImage {
        func blur(_ sigma: Double) -> CIImage {
            reflected.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: sigma]).cropped(to: extent)
        }
        guard ring > 0, let combine else { return blur(sigma) }
        let layers = components.map { blur($0.sigma * baseThicknessMM * pixelsPerMM) }
        return combine.apply(extent: extent, arguments: [ring < 1 ? blur(sigma) : layers[0]] + layers
            + [CIVector(x: components[0].weight, y: components[1].weight, z: components[2].weight, w: components[3].weight), ring]) ?? blur(sigma)
    }
}
