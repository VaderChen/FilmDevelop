import CoreImage

/// 影像乘上遮罩後的平均，以及遮罩本身的平均；兩者皆為工作色彩空間的數值。
/// GPU 先把每個 16×16 區塊加總，再由 CPU 以倍精度合計；大圖不必為每個小塊各等待一次 GPU。
public enum PhotoMaskedAverage {
    public struct Result: Sendable {
        public let weighted: SIMD4<Double>
        public let mask: SIMD4<Double>
    }
    private static let block = 16
    /// 每次最多處理 1024 像素見方的輸入，限制遮罩與影像的暫存貼圖。
    private static let tile = 64
    // 每個區塊輸出左右兩格：左為影像乘遮罩，右為遮罩。範圍外取樣為零，邊緣不足一塊時總和仍正確。
    private static let kernel = (try? CIKernel.kernels(withMetalString: """
        #include <CoreImage/CoreImage.h>
        using namespace metal; using namespace coreimage;
        [[ stitchable ]] float4 maskedBlockSum(coreimage::sampler image, coreimage::sampler mask, float2 origin, destination dest) {
            float2 cell=floor(dest.coord()); bool weighted=fmod(cell.x,2.0f)<0.5f;
            float2 corner=origin+float2(floor(cell.x*0.5f),cell.y)*16.0f+0.5f;
            float4 sum=float4(0.0f);
            for (int y=0; y<16; ++y) for (int x=0; x<16; ++x) {
                float2 p=corner+float2(x,y); float4 m=mask.sample(mask.transform(p));
                sum+=weighted ? m*image.sample(image.transform(p)) : m;
            }
            return sum;
        }
        """))?.first
    static var isAvailable: Bool { kernel != nil }

    public static func measure(_ image: CIImage, mask: CIImage, extent: CGRect, context: CIContext) -> Result? {
        let bounds = extent.integral
        guard let kernel, !bounds.isEmpty, !bounds.isInfinite else { return nil }
        let columns = (Int(bounds.width) + block - 1) / block, rows = (Int(bounds.height) + block - 1) / block
        // 範圍以外必須為零；乘法濾鏡只在兩者交集有值，這裡以相同範圍裁切。
        guard let sums = kernel.apply(extent: CGRect(x: 0, y: 0, width: columns * 2, height: rows), roiCallback: { _, r in
            let first = floor(r.minX / 2), last = ceil(r.maxX / 2), size = CGFloat(block)
            return CGRect(x: bounds.minX + first * size, y: bounds.minY + r.minY * size,
                          width: (last - first) * size, height: r.height * size)
        }, arguments: [image.cropped(to: bounds), mask.cropped(to: bounds), CIVector(x: bounds.minX, y: bounds.minY)]) else { return nil }
        var weighted = SIMD4<Double>(repeating: 0), coverage = weighted
        for y in stride(from: 0, to: rows, by: tile) {
            for x in stride(from: 0, to: columns, by: tile) {
                if Task.isCancelled { return nil }
                let width = min(tile, columns - x), height = min(tile, rows - y)
                var values = [SIMD4<Float>](repeating: .zero, count: width * 2 * height)
                autoreleasepool {
                    values.withUnsafeMutableBytes {
                        context.render(sums, toBitmap: $0.baseAddress!, rowBytes: width * 32,
                            bounds: CGRect(x: x * 2, y: y, width: width * 2, height: height), format: .RGBAf, colorSpace: nil)
                    }
                }
                for index in stride(from: 0, to: values.count, by: 2) {
                    weighted += SIMD4<Double>(values[index]); coverage += SIMD4<Double>(values[index + 1])
                }
            }
        }
        context.clearCaches()
        let area = Double(bounds.width * bounds.height)
        return Result(weighted: weighted / area, mask: coverage / area)
    }
}
