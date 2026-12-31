import CoreImage
import Foundation

/// 「自然色彩」的自動曝光與白平衡，換算成既有的調整，沿用相同的亮部肩部與色溫模型。
/// 係數以 76 張照片（62 個 RAW、14 張人像）加上已知的曝光與色偏擬合；正常曝光與中性的照片落在門檻內，不會被改動。
/// 統計取整張原圖，不受裁切與使用者自己的調整影響。C++ 使用相同公式。
public struct PhotoAutoCorrection: Equatable, Sendable {
    /// 過暗時提高的曝光。
    public var exposureEV = 0.0
    /// 過亮時只壓中間調；單看亮度分不出過曝與白色背景，因此保留白色。
    public var midtoneEV = 0.0
    /// 與 `PhotoWhiteBalance` 相同的刻度：色溫的 mired，與換算後的色調。
    public var mired = 0.0
    public var tint = 0.0

    static let longEdge = 160

    /// 每格取平均後的線性影像；數值已限制在 0…1，透明的格略過。
    struct Sample {
        var pixels: [SIMD3<Double>?], width: Int, height: Int
    }

    /// 加上使用者自己的調整；兩者都以物理單位相加，再換回滑桿。
    public func exposure(addingTo slider: Double, strength: Double) -> Double {
        PhotoExposureScale.sliderValue(fromEV: PhotoExposureScale.ev(fromSlider: slider) + exposureEV * strength)
    }
    public func midtoneExposure(addingTo slider: Double, strength: Double) -> Double {
        PhotoExposureScale.sliderValue(fromEV: PhotoExposureScale.ev(fromSlider: slider) + midtoneEV * strength)
    }
    public func warmth(addingTo slider: Double, strength: Double) -> Double {
        let value = PhotoWhiteBalance.shift(slider) + mired * strength
        let x = ((22.5 * 22.5 + 700 * min(197.5, abs(value))).squareRoot() - 22.5) / 350 * 100
        return value < 0 ? -x : x
    }
    public func tint(addingTo slider: Double, strength: Double) -> Double {
        let value = PhotoWhiteBalance.tint(slider) + tint * strength
        let x = (2500 + 200 * min(100, abs(value))).squareRoot() - 50
        return value < 0 ? -x : x
    }

    // MARK: 曝到頂的顏色

    /// 白平衡對中性色的倍率；色調的倍率為系統濾鏡的近似。
    func gains(strength: Double) -> SIMD3<Double> {
        let gray = Self.gray(warmth: warmth(addingTo: 0, strength: strength)), shift = tint * strength * 0.0036
        return gray * .init(exp(shift / 3), exp(-2 * shift / 3), exp(shift / 3))
    }

    private static let clippedKernel = PhotoGPUColorKernel.make("autoCorrectionClipped", parameters: "__sample src, vec3 gain", body: """
        if(src.a<=0.0) return vec4(0.0);
        vec3 v=max(src.rgb/src.a,vec3(0.0)), balanced=v*gain;
        float peak=max(balanced.r,max(balanced.g,balanced.b)), most=max(gain.r,max(gain.g,gain.b));
        vec3 raised=max(v,min(vec3(peak),v*most)/gain);
        return vec4(mix(v,raised,smoothstep(vec3(0.9),vec3(1.0),v))*src.a,src.a);
        """)

    /// 曝到頂的通道真實亮度未知，照比例修正會把白色背景與天空變成薄荷綠；先補到修正後不低於其他通道。
    /// 沒有曝到頂的顏色、以及本來就鮮豔的顏色（最亮的通道仍是最亮）不受影響。
    public func protectingClipped(_ image: CIImage, strength: Double) -> CIImage {
        let gain = gains(strength: strength), space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
        guard strength > 0, mired != 0 || tint != 0, let linear = image.matchedFromWorkingSpace(to: space),
              let result = Self.clippedKernel?.apply(extent: image.extent, arguments: [linear, CIVector(x: gain.x, y: gain.y, z: gain.z)]) else { return image }
        return (result.matchedToWorkingSpace(from: space) ?? image).cropped(to: image.extent)
    }

    // MARK: 估計

    static func estimate(_ sample: Sample) -> PhotoAutoCorrection {
        var result = PhotoAutoCorrection()
        let exposure = exposure(sample.pixels.compactMap { $0 })
        result.exposureEV = exposure.global; result.midtoneEV = exposure.midtones
        let cast = cast(sample)
        guard cast != .zero else { return result }
        // 先沿黑體軌跡抵消紅藍差，剩下的綠／洋紅只修正一部分；草地與樹蔭的綠不是色偏。
        var low = -100.0, high = 100.0
        for _ in 0..<40 {
            let middle = (low + high) / 2
            if axes(gray(warmth: middle)).x < -cast.x { low = middle } else { high = middle }
        }
        let warmth = (low + high) / 2
        result.mired = PhotoWhiteBalance.shift(warmth)
        result.tint = min(max((cast.y + axes(gray(warmth: warmth)).y) / 0.0036 * 0.6, -15), 15)
        return result
    }

    /// 只取整張的曝光建議，供 AI 分析參考；過亮時為中間調的量。
    public static func exposureEV(_ pixels: [SIMD3<Double>]) -> Double {
        let result = exposure(pixels)
        return result.global + result.midtones
    }

    /// 過暗由最亮處離白點多遠判斷；全白的像素不列入中位數，白色背景才不會被當成過曝。
    static func exposure(_ pixels: [SIMD3<Double>]) -> (global: Double, midtones: Double) {
        guard pixels.count > 32 else { return (0, 0) }
        var all: [Double] = [], unclipped: [Double] = []
        all.reserveCapacity(pixels.count); unclipped.reserveCapacity(pixels.count)
        for p in pixels {
            let level = log2((p * luminance).sum() + 1 / 512)
            all.append(level)
            if p.max() <= 0.98 { unclipped.append(level) }
        }
        let clipped = 1 - Double(unclipped.count) / Double(all.count)
        all.sort(); unclipped.sort()
        let median = percentile(0.5, unclipped.count > 50 ? unclipped : all)
        let dark = -0.1792 - 0.0460 * median + 0.3341 * percentile(0.95, all) - 1.0583 * percentile(0.99, all)
        if dark > 0 { return (min(2, dark * smooth(dark, 0.3, 0.8)), 0) }
        let bright = 0.0784 + 0.0168 * median + 1.8491 * clipped.squareRoot()
        return (0, -0.6 * smooth(bright, 0.5, 1.2))
    }

    /// 三種估計法方向一致時才視為色偏，並取其中最小的量；藍天、膚色與單一色調的場景因此不會被誤改。
    /// 回傳 (紅−藍, 綠−洋紅) 的對數差。
    static func cast(_ sample: Sample) -> SIMD2<Double> {
        func usable(_ p: SIMD3<Double>?) -> SIMD3<Double>? { p.flatMap { $0.max() < 0.96 && $0.max() > 0.004 ? $0 : nil } }
        let pixels = sample.pixels.compactMap(usable)
        guard pixels.count > 100 else { return .zero }
        // 灰影法（六次方平均）。
        let power = pixels.reduce(into: SIMD3<Double>.zero) { $0 += $1 * $1 * $1 * $1 * $1 * $1 } / Double(pixels.count)
        let shades = SIMD3(pow(power.x, 1 / 6), pow(power.y, 1 / 6), pow(power.z, 1 / 6))
        // 灰邊法：邊緣兩側的差異平均為中性。
        var edges = SIMD3<Double>.zero
        if sample.width > 2, sample.height > 2 {
            for y in 1..<sample.height - 1 {
                for x in 1..<sample.width - 1 {
                    let i = y * sample.width + x
                    guard usable(sample.pixels[i]) != nil, let left = sample.pixels[i - 1], let right = sample.pixels[i + 1],
                          let up = sample.pixels[i - sample.width], let down = sample.pixels[i + sample.width] else { continue }
                    let h = right - left, v = down - up
                    edges += (h * h + v * v).squareRoot()
                }
            }
        }
        guard edges.min() > 0, shades.min() > 0 else { return .zero }
        // 反覆挑出接近中性的像素。
        var neutral = SIMD3<Double>(repeating: 1)
        for _ in 0..<6 {
            var sum = SIMD3<Double>.zero
            for p in pixels {
                let r = p / neutral, l = SIMD3(log(r.x + 1e-3), log(r.y + 1e-3), log(r.z + 1e-3)), d = l - l.sum() / 3
                sum += p * (exp(-(d * d).sum() / (0.22 * 0.22)) * (p * luminance).sum().squareRoot())
            }
            let level = (sum * luminance).sum()
            guard level > 0, sum.min() > 0 else { return .zero }
            neutral = sum / level
        }
        let estimates = [axes(shades), axes(neutral), axes(edges)]
        var agreed = SIMD2<Double>.zero
        for i in 0..<2 {
            let values = estimates.map { $0[i] }
            if values.allSatisfy({ $0 > 0 }) { agreed[i] = values.min()! }
            if values.allSatisfy({ $0 < 0 }) { agreed[i] = values.max()! }
        }
        let magnitude = (agreed.x * agreed.x / 2 + agreed.y * agreed.y * 2 / 3).squareRoot()
        // 陽光下的草木本來就偏黃綠，三種估計法會一起誤判；綠葉占一半以上時逐漸不修。
        let foliage = Double(pixels.count { $0.y > $0.x * 1.02 && $0.y > $0.z * 1.25 }) / Double(pixels.count)
        return agreed * (0.8 * smooth(magnitude, 0.15, 0.25) * (1 - smooth(foliage, 0.5, 0.75)))
    }

    private static let luminance = SIMD3(0.2126, 0.7152, 0.0722)
    private static func axes(_ v: SIMD3<Double>) -> SIMD2<Double> {
        let r = log(v.x), g = log(v.y), b = log(v.z)
        return .init(r - b, g - (r + b) / 2)
    }
    private static func gray(warmth: Double) -> SIMD3<Double> {
        let rows = PhotoWhiteBalance.matrix(warmth: warmth)
        return .init(rows[0].sum(), rows[1].sum(), rows[2].sum())
    }
    private static func smooth(_ value: Double, _ low: Double, _ high: Double) -> Double {
        let t = min(max((value - low) / (high - low), 0), 1)
        return t * t * (3 - 2 * t)
    }
    private static func percentile(_ p: Double, _ values: [Double]) -> Double {
        let position = p * Double(values.count - 1), low = Int(position), high = min(low + 1, values.count - 1)
        return values[low] + (values[high] - values[low]) * (position - Double(low))
    }

    // MARK: 取樣

    // 每格在 GPU 上取平均，只讀回長邊 160 的小圖；大圖不必整張讀回。
    // 格數固定，預覽與原尺寸匯出的邊緣尺度才會相同；每格的邊界取整數像素。
    private static let kernel = (try? CIKernel.kernels(withMetalString: """
        #include <CoreImage/CoreImage.h>
        using namespace metal; using namespace coreimage;
        [[ stitchable ]] float4 autoCorrectionCellMean(coreimage::sampler image, float4 bounds, float2 cells, destination dest) {
            float2 cell=floor(dest.coord()); cell.y=cells.y-1.0f-cell.y;
            int2 size=int2(bounds.zw), count=int2(cells), index=int2(cell);
            int2 first=index*size/count, last=max(first+1,(index+1)*size/count); float4 sum=float4(0.0f);
            for (int y=first.y; y<last.y; ++y) {
                float4 row=float4(0.0f);
                for (int x=first.x; x<last.x; ++x) row+=image.sample(image.transform(float2(bounds.x+x+0.5f,bounds.y+bounds.w-y-0.5f)));
                sum+=row/float(last.x-first.x);
            }
            return sum/float(last.y-first.y);
        }
        """))?.first
    static var isAvailable: Bool { kernel != nil }

    /// 小圖的格數；C++ 使用相同的整數算式。
    static func cells(_ width: Int, _ height: Int) -> (width: Int, height: Int) {
        let edge = max(width, height)
        guard edge > longEdge else { return (width, height) }
        return (max(1, (width * longEdge + edge / 2) / edge), max(1, (height * longEdge + edge / 2) / edge))
    }

    static func sample(_ image: CIImage, context: CIContext) -> Sample? {
        let bounds = image.extent.integral
        guard let kernel, !bounds.isEmpty, !bounds.isInfinite else { return nil }
        let (width, height) = cells(Int(bounds.width), Int(bounds.height))
        let scale = CGSize(width: bounds.width / CGFloat(width), height: bounds.height / CGFloat(height))
        guard let means = kernel.apply(extent: CGRect(x: 0, y: 0, width: width, height: height), roiCallback: { _, r in
            CGRect(x: bounds.minX + r.minX * scale.width, y: bounds.minY + r.minY * scale.height,
                   width: r.width * scale.width, height: r.height * scale.height).insetBy(dx: -1, dy: -1)
        }, arguments: [image, CIVector(x: bounds.minX, y: bounds.minY, z: bounds.width, w: bounds.height), CIVector(x: CGFloat(width), y: CGFloat(height))]) else { return nil }
        let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!, tile = max(8, Int(2048 / max(scale.width, scale.height)))
        var pixels = [SIMD3<Double>?](repeating: nil, count: width * height)
        for y in stride(from: 0, to: height, by: tile) {
            for x in stride(from: 0, to: width, by: tile) {
                let columns = min(tile, width - x), rows = min(tile, height - y)
                var values = [SIMD4<Float>](repeating: .zero, count: columns * rows)
                autoreleasepool {
                    values.withUnsafeMutableBytes {
                        context.render(means, toBitmap: $0.baseAddress!, rowBytes: columns * 16,
                            bounds: CGRect(x: x, y: height - y - rows, width: columns, height: rows), format: .RGBAf, colorSpace: space)
                    }
                }
                for row in 0..<rows {
                    for column in 0..<columns {
                        let p = SIMD4<Double>(values[row * columns + column])
                        guard p.w > 0.1, p.x.isFinite, p.y.isFinite, p.z.isFinite else { continue }
                        pixels[(y + row) * width + x + column] = (SIMD3(p.x, p.y, p.z) / p.w).clamped(lowerBound: .zero, upperBound: .init(repeating: 1))
                    }
                }
            }
        }
        context.clearCaches() // 不讓整張原圖的貼圖留到後面的階段。
        return Sample(pixels: pixels, width: width, height: height)
    }

    /// 已在共用記憶體的 FP32 像素直接由 CPU 分格平均，不必為整張原圖建立貼圖；平均是線性運算，之後再換色彩空間。
    public static func cellMeans(_ pixels: UnsafeRawPointer, width: Int, height: Int, rowBytes: Int, colorSpace: CGColorSpace) -> CIImage? {
        guard width > 0, height > 0 else { return nil }
        let (columns, rows) = cells(width, height)
        var means = [SIMD4<Float>](repeating: .zero, count: columns * rows)
        means.withUnsafeMutableBufferPointer { output in
            nonisolated(unsafe) let output = output, pixels = pixels
            DispatchQueue.concurrentPerform(iterations: rows) { row in
                let first = row * height / rows, last = max(first + 1, (row + 1) * height / rows)
                for column in 0..<columns {
                    let left = column * width / columns, right = max(left + 1, (column + 1) * width / columns)
                    var sum = SIMD4<Double>.zero
                    for y in first..<last {
                        let line = pixels.advanced(by: y * rowBytes).assumingMemoryBound(to: SIMD4<Float>.self)
                        var part = SIMD4<Float>.zero
                        for x in left..<right { part += line[x] }
                        sum += SIMD4<Double>(part)
                    }
                    output[row * columns + column] = SIMD4<Float>(sum / Double((last - first) * (right - left)))
                }
            }
        }
        return CIImage(bitmapData: means.withUnsafeBufferPointer { Data(buffer: $0) }, bytesPerRow: columns * 16,
                       size: .init(width: columns, height: rows), format: .RGBAf, colorSpace: colorSpace)
    }

    public static func measure(_ image: CIImage, context: CIContext) -> PhotoAutoCorrection? {
        sample(image, context: context).map(estimate)
    }
}
