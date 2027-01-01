import CoreImage

/// 重複曝光：同一格底片曝光兩次，兩次的光量在感光之前相加，之後的裁切、白平衡與底片計算都作用在相加後的影像。
/// 圖檔的亮部已被相機壓縮，直接相加會讓天空與燈光發灰；先還原成曝光量再相加，亮部才會蓋過另一張、暗部才會透出另一張。
/// 還原所用的曲線與「沖掃」的階調相同。與 engine/cpp/double_exposure.hpp 逐式相同。
public struct PhotoSecondExposure: @unchecked Sendable {
    /// 已轉正的顯示影像。
    public let image: CIImage
    /// 第二次曝光占總曝光量的比例，0～1。
    public let share: Double
    /// 以填滿畫面為 1 的放大倍率；位置 -1～1，正值向右、向上。
    public let scale, x, y: Double
    public let mirror: Bool

    public init(image: CIImage, share: Double, scale: Double = 1, x: Double = 0, y: Double = 0, mirror: Bool = false) {
        self.image = image.transformed(by: .init(translationX: -image.extent.minX, y: -image.extent.minY))
        self.share = share; self.scale = scale; self.x = x; self.y = y; self.mirror = mirror
    }

    /// 第二張以填滿畫面為準的大小；原圖不夠大時不預先放大。
    public static func fittedSize(of size: CGSize, in frame: CGSize, scale: Double) -> CGSize {
        let fill = min(1, max(frame.width / size.width, frame.height / size.height) * scale)
        return CGSize(width: max(1, (size.width * fill).rounded()), height: max(1, (size.height * fill).rounded()))
    }

    private static let kernel: CIKernel? = try? CIKernel.kernels(withMetalString: """
    #include <metal_stdlib>
    #include <CoreImage/CoreImage.h>
    using namespace metal; using namespace coreimage;
    \(PhotoDetailSampler.metalFunctions)
    static float3 photoExposureOf(float3 value, float knee) {
        value=clamp(value,0.0f,knee<1.0f?1.0f:0.998f);
        return pow(value/(1.0f-knee*value),float3(1.0f/1.35f));
    }
    [[ stitchable ]] float4 photoSecondExposure(coreimage::sampler base, coreimage::sampler second, float4 frame, float2 size, float4 placement, float2 light, destination dest) {
        float2 p=(dest.coord()-(frame.xy+frame.zw*0.5f)-placement.xy)*placement.zw+size*0.5f-0.5f;
        float3 added=light.x*photoExposureOf(photoDetailSample(second,float2(0.5f),size-1.0f,p).rgb,light.y>0.0f?0.93f:1.0f);
        float4 first=base.sample(base.coord());
        if(light.y>0.0f)return float4((1.0f-light.x)*first.rgb+added*light.y,first.a);
        float3 ratio=pow((1.0f-light.x)*photoExposureOf(first.rgb,1.0f)+added,float3(1.35f));
        return float4(ratio/(1.0f+ratio),first.a);
    }
    """).first

    public static var isAvailable: Bool { kernel != nil && PhotoDetailSampler.isAvailable }

    /// 場景線性的 RAW 以中灰 0.18 對齊圖檔的中灰；圖檔的純白對應場景的 4 倍（中灰以上約 4.5 級），與 RAW 本身的亮部相當。
    /// 若照顯示影像的曲線還原，純白會是 55 倍，光暈與反差都會失真。
    static let sceneGain = 0.18 / pow(0.18 / (1 - 0.93 * 0.18), 1 / 1.35)

    public func exposing(_ base: CIImage, sceneReferred: Bool) -> CIImage {
        let share = min(1, max(0, self.share)), frame = base.extent
        guard share > 0, let kernel = Self.kernel, !frame.isInfinite, image.extent.width >= 1, image.extent.height >= 1 else { return base }
        let fitted = Self.fittedSize(of: image.extent.size, in: frame.size, scale: scale)
        let source = fitted.width < image.extent.width && fitted.height < image.extent.height ? PhotoDetailSampler.reduced(image, to: fitted) : image
        let size = source.extent.size
        let fill = max(frame.width / size.width, frame.height / size.height) * scale
        let offset = CGPoint(x: x * max(0, size.width * fill - frame.width) / 2, y: y * max(0, size.height * fill - frame.height) / 2)
        let horizontal = (mirror ? -1 : 1) / fill
        return kernel.apply(extent: frame, roiCallback: { index, area in
            guard index == 1 else { return area }
            let moved = area.offsetBy(dx: -frame.midX - offset.x, dy: -frame.midY - offset.y)
                .applying(CGAffineTransform(scaleX: horizontal, y: 1 / fill)).offsetBy(dx: size.width / 2, dy: size.height / 2)
                .insetBy(dx: -PhotoDetailSampler.reach, dy: -PhotoDetailSampler.reach).intersection(source.extent)
            return moved.isNull ? source.extent : moved
        }, arguments: [base, source, CIVector(cgRect: frame), CIVector(x: size.width, y: size.height),
                       CIVector(x: offset.x, y: offset.y, z: horizontal, w: 1 / fill),
                       CIVector(x: share, y: sceneReferred ? Self.sceneGain : 0)]) ?? base
    }
}
