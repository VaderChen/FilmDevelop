import CoreImage
import Foundation
import simd

/// 沖印店掃描底片時逐張做的兩件事：自動加減光與自動灰平衡。
///
/// 流程依富士第一代數位沖印機的公開專利（EP0784292，1995 年優先權，已到期）：成品的亮度先做極低頻的平滑，由整張的濃度範圍
/// 決定壓縮多少，再把壓縮量加回原影像。天空壓下來、暗部提上去，細節的反差不變。三色加減同樣的曝光，顏色不會跑掉。
/// 灰平衡在加減光之前；專利與 Frontier 350 的論文（Nakamura，1999）都只寫順序，沒有公布數值，以下的強度、範圍與半徑都是
/// 設計值，以 12 張不同題材與 6 張亞洲人像調整。
///
/// 計算在掃描曲線的曝光刻度上進行（正像的勝算比），等於沖印時局部多給或少給光：已經全白的地方維持白；
/// 接近紙白的大片區域（證件照的白背景、陰天）只壓一成，不會變成灰。
/// 灰平衡以三種估計法互相核對，方向一致才修正最小的量；綠地、花田與單色背景不會被誤改。C++ 使用相同公式（lab_scan.hpp）。
public struct PhotoFilmLabScan: Sendable {
    /// 曝光每差一級，正像勝算比的對數變化量。
    static let contrast = 1.35 * log(2.0)
    /// 滑桿 100、反差最大的照片壓掉的比例。
    static let range = 0.7

    /// 灰平衡換算成三色的勝算比倍率。
    var gain = SIMD3<Double>(repeating: 1)
    /// 低頻亮度被壓縮的比例。
    var rate = 0.0
    /// 每格四個數，前兩個為 a、b：低頻亮度 = a·亮度 + b。
    var map: [SIMD4<Float>] = []
    var width = 0, height = 0

    public static func isActive(_ effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> Bool {
        guard let stock, strength > 0, effects.scannerSource == .film else { return false }
        return (effects.scanDodging ?? 0) > 0 || (!stock.isMonochrome && (effects.scanBalance ?? 0) > 0)
    }

    /// image 須為已完成的影像；這裡會讀回長邊 160 格的小圖。
    public static func measure(_ image: CIImage, effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?, context: CIContext) -> PhotoFilmLabScan? {
        guard isActive(effects, strength: strength, stock: stock), let stock,
              let sample = PhotoAutoCorrection.sample(image, context: context) else { return nil }
        return PhotoFilmLabScan(sample, dodging: (effects.scanDodging ?? 0) / 100 * strength,
                                balance: stock.isMonochrome ? 0 : (effects.scanBalance ?? 0) / 100 * strength)
    }

    init(_ sample: PhotoAutoCorrection.Sample, dodging: Double, balance: Double) {
        width = sample.width; height = sample.height
        if balance > 0 {
            // 成品的反差會放大色偏；先換回曝光量再估計。
            var exposed = sample
            exposed.pixels = sample.pixels.map { $0.map { p in
                func light(_ v: Double) -> Double { min(1, 0.18 * exp2(Self.stops(v))) }
                return SIMD3(light(p.x), light(p.y), light(p.z))
            } }
            let cast = Self.cast(exposed)
            func odds(_ value: Double) -> Double { exp(-value / log(2.0) * Self.contrast * balance) }
            gain = .init(odds(cast.x / 2 - cast.y / 3), odds(2 * cast.y / 3), odds(-cast.x / 2 - cast.y / 3))
        }
        map = .init(repeating: .init(0, 0, 0, 1), count: width * height)
        guard dodging > 0, !map.isEmpty else { return }
        let known = sample.pixels.map { $0.map { Self.stops(Self.luminance(Self.scaled($0, gain))) } }, sorted = known.compactMap { $0 }.sorted()
        guard !sorted.isEmpty else { return }
        func percentile(_ p: Double) -> Double {
            let position = p * Double(sorted.count - 1), low = Int(position), high = min(low + 1, sorted.count - 1)
            return sorted[low] + (sorted[high] - sorted[low]) * (position - Double(low))
        }
        let t = min(max((percentile(0.98) - percentile(0.02) - 3) / 4.5, 0), 1), middle = percentile(0.5)
        rate = Self.range * dodging * t * t * (3 - 2 * t)
        let light = known.map { $0 ?? middle }, mean = blurred(light), square = blurred(light.map { $0 * $0 })
        // 大片的明暗交界（天空與屋頂）保留一部分，邊緣才不會出現光暈。
        var a = [Double](repeating: 0, count: light.count), b = a
        for i in light.indices {
            let variance = max(0, square[i] - mean[i] * mean[i])
            a[i] = variance / (variance + 6); b[i] = mean[i] * (1 - a[i])
        }
        a = blurred(a); b = blurred(b)
        for i in light.indices { map[i] = .init(Float(a[i]), Float(b[i]), 0, 1) }
    }

    /// 回傳 (紅−藍, 綠−洋紅) 的對數差。「自然色彩」的同類估計法在單色道具多的畫面有兩個穩定的答案，影像差一點就會跳到另一邊；
    /// 這裡放寬範圍並改用漸進的門檻，預覽與匯出才會相同。18 張照片加上已知的暖色偏，修正量的中位數為六至七成，原片有 15 張不變。
    static func cast(_ sample: PhotoAutoCorrection.Sample) -> SIMD2<Double> {
        func smooth(_ value: Double, _ low: Double, _ high: Double) -> Double {
            let t = min(max((value - low) / (high - low), 0), 1)
            return t * t * (3 - 2 * t)
        }
        let pixels = sample.pixels
        var usable = [Double](repeating: 0, count: pixels.count), total = 0.0, foliage = 0.0
        var power = SIMD3<Double>.zero, edges = SIMD3<Double>.zero
        for i in pixels.indices {
            guard let p = pixels[i] else { continue }
            let weight = (1 - smooth(p.max(), 0.85, 0.99)) * smooth(p.max(), 0.002, 0.008)
            usable[i] = weight; total += weight
            power += p * p * p * p * p * p * weight
            foliage += weight * smooth(p.y / (p.x + 1e-6), 0.97, 1.07) * smooth(p.y / (p.z + 1e-6), 1.15, 1.35)
        }
        guard total >= 100, sample.width > 2, sample.height > 2 else { return .zero }
        for y in 1..<sample.height - 1 {
            for x in 1..<sample.width - 1 {
                let i = y * sample.width + x
                guard usable[i] > 0, let left = pixels[i - 1], let right = pixels[i + 1],
                      let up = pixels[i - sample.width], let down = pixels[i + sample.width] else { continue }
                let h = right - left, v = down - up
                edges += (h * h + v * v).squareRoot() * usable[i]
            }
        }
        guard power.min() > 0, edges.min() > 0 else { return .zero }
        // 由中性出發，逐步靠向接近中性的像素。
        var neutral = SIMD3<Double>.zero
        for _ in 0..<3 {
            var sum = SIMD3<Double>.zero, weights = 0.0
            for i in pixels.indices where usable[i] > 0 {
                let p = pixels[i]!, l = SIMD3(log(p.x + 1e-3), log(p.y + 1e-3), log(p.z + 1e-3)), c = l - l.sum() / 3, d = c - neutral
                let w = usable[i] * luminance(p).squareRoot() * exp(-(d * d).sum() / 0.25)
                sum += c * w; weights += w
            }
            guard weights > 0 else { return .zero }
            neutral = sum / weights
        }
        func logs(_ v: SIMD3<Double>) -> SIMD3<Double> { .init(log(v.x), log(v.y), log(v.z)) }
        let estimates = [logs(power) / 6, neutral, logs(edges)].map { SIMD2($0.x - $0.z, $0.y - ($0.x + $0.z) / 2) }
        var agreed = SIMD2<Double>.zero
        for i in 0..<2 {
            let values = estimates.map { $0[i] }
            if values.allSatisfy({ $0 > 0 }) { agreed[i] = values.min()! }
            if values.allSatisfy({ $0 < 0 }) { agreed[i] = values.max()! }
        }
        let magnitude = (agreed.x * agreed.x / 2 + agreed.y * agreed.y * 2 / 3).squareRoot()
        return agreed * (0.8 * smooth(magnitude, 0.12, 0.24) * (1 - smooth(foliage / total, 0.45, 0.75)))
    }

    /// 正像的亮度換回相對於中灰的曝光級數。
    private static func stops(_ value: Double) -> Double {
        let v = min(max(value, 1e-6), 1 - 1e-6)
        return min(max((log(v / (1 - v)) - log(0.18 / 0.82)) / contrast, -8), 6)
    }
    private static func luminance(_ v: SIMD3<Double>) -> Double { (v * .init(0.2126, 0.7152, 0.0722)).sum() }
    /// 在掃描曲線上加減曝光，等於把勝算比乘上倍率；黑與白的端點不動。
    private static func scaled(_ v: SIMD3<Double>, _ g: SIMD3<Double>) -> SIMD3<Double> { v * g / (1 - v + v * g) }

    /// 長邊 5% 的高斯。
    private func blurred(_ source: [Double]) -> [Double] {
        let sigma = 0.05 * Double(max(width, height)), radius = max(1, Int(4 * sigma + 0.5))
        let weights = (-radius...radius).map { exp(-0.5 * Double($0 * $0) / (sigma * sigma)) }, total = weights.reduce(0, +)
        func pass(_ input: [Double], vertical: Bool) -> [Double] {
            var output = input
            for y in 0..<height {
                for x in 0..<width {
                    var sum = 0.0
                    for i in -radius...radius {
                        let c = vertical ? x : min(max(x + i, 0), width - 1), r = vertical ? min(max(y + i, 0), height - 1) : y
                        sum += weights[i + radius] * input[r * width + c]
                    }
                    output[y * width + x] = sum / total
                }
            }
            return output
        }
        return pass(pass(source, vertical: false), vertical: true)
    }

    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static let kernel = (try? CIKernel.kernels(withMetalString: """
        #include <CoreImage/CoreImage.h>
        using namespace metal; using namespace coreimage;
        [[ stitchable ]] float4 filmLabScan(coreimage::sampler image, coreimage::sampler field, float4 bounds, float2 cells, float4 setup, destination dest) {
            float4 px=image.sample(image.coord());
            if (px.a<=0.0f) return px;
            const float contrast=1.35f*0.69314718f;
            float3 color=px.rgb/px.a, v=clamp(color,float3(0.0f),float3(1.0f)), over=color-v;
            v=v*setup.xyz/(1.0f-v+v*setup.xyz);
            if (setup.w>0.0f) {
                float2 at=float2(dest.coord().x-bounds.x,bounds.y+bounds.w-dest.coord().y)/bounds.zw*cells-0.5f, k=floor(at), f=at-k;
                float2 corner[4];
                for (int n=0; n<4; ++n) {
                    float2 cell=clamp(k+float2(n&1,n>>1),float2(0.0f),cells-1.0f);
                    corner[n]=field.sample(field.transform(float2(cell.x+0.5f,cells.y-cell.y-0.5f))).xy;
                }
                float2 m=mix(mix(corner[0],corner[1],f.x),mix(corner[2],corner[3],f.x),f.y);
                float light=clamp(dot(v,float3(0.2126f,0.7152f,0.0722f)),1e-6f,1.0f-1e-6f);
                float base=m.x*clamp((log(light/(1.0f-light))-log(0.18f/0.82f))/contrast,-8.0f,6.0f)+m.y;
                float g=exp(contrast*clamp(-setup.w*(base>0.0f ? base*0.5f*(1.0f-0.9f*smoothstep(1.0f,3.5f,base)) : base),-2.0f,2.0f));
                v=v*g/(1.0f-v+v*g);
            }
            return float4((v+over)*px.a,px.a);
        }
        """))?.first
    static var isAvailable: Bool { kernel != nil }

    public func apply(to image: CIImage) -> CIImage {
        guard rate > 0 || gain != .one, let linear = image.matchedFromWorkingSpace(to: Self.space) else { return image }
        let bounds = image.extent.integral, whole = CGRect(x: 0, y: 0, width: width, height: height)
        let field = CIImage(bitmapData: map.withUnsafeBufferPointer { Data(buffer: $0) }, bytesPerRow: width * 16,
                            size: whole.size, format: .RGBAf, colorSpace: nil)
        guard let result = Self.kernel?.apply(extent: image.extent, roiCallback: { $0 == 0 ? $1 : whole }, arguments: [linear, field,
            CIVector(x: bounds.minX, y: bounds.minY, z: bounds.width, w: bounds.height), CIVector(x: CGFloat(width), y: CGFloat(height)),
            CIVector(x: gain.x, y: gain.y, z: gain.z, w: rate)]) else { return image }
        return (result.matchedToWorkingSpace(from: Self.space) ?? image).cropped(to: image.extent)
    }
}
