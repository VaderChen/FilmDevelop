import CoreImage
import Foundation
import simd

/// 把線性 RAW 的顏色換算成同一張照片相機顯影的顏色。
///
/// RAW 有兩份顯影：底片使用線性像素，「原圖」使用解碼器的顯影。修補貼片只存線性的一份，直接貼到「原圖」會變成一塊灰斑。
/// 兩份顯影來自同一組像素，貼片四周的對應關係就是答案：取樣後以三次多項式擬合（sRGB 編碼值），再套用到貼片。
/// 與 engine/cpp/repair_tone.hpp 為同一套計算。
public struct PhotoRepairTone: Equatable, Sendable {
    static let terms = 20, passes = 3, ridge = 1e-3, globalWeight = 0.05
    public static let localGrid = 96, globalGrid = 48
    let coefficients: [SIMD3<Double>]
    /// 線性值除以此數後才編碼。
    let peak: Double

    /// linear 與 display 為相同位置的線性光顏色；前 local 個取自貼片四周，其餘取自整張照片。
    public init?(linear: [SIMD3<Float>], display: [SIMD3<Float>], local: Int) {
        guard linear.count == display.count, local >= 64 else { return nil }
        let levels = linear[..<local].map { Double($0.max()) }.filter(\.isFinite).sorted()
        guard !levels.isEmpty else { return nil }
        let peak = max(1, levels[min(levels.count - 1, levels.count * 199 / 200)])
        self.peak = peak
        var x: [[Double]] = [], y: [SIMD3<Double>] = [], base: [Double] = []
        for i in linear.indices {
            let l = SIMD3<Double>(linear[i]), o = SIMD3<Double>(display[i])
            guard (l.x + l.y + l.z + o.x + o.y + o.z).isFinite, l.max() <= peak else { continue }
            x.append(Self.basis(Self.encoded(l / peak))); y.append(Self.encoded(o)); base.append(i < local ? 1 : Self.globalWeight)
        }
        guard x.count >= 64 else { return nil }
        var weights = base, solution = [SIMD3<Double>](repeating: .zero, count: Self.terms)
        for _ in 0..<Self.passes {
            // 朝「顏色不變」收斂；顏色單一的地方才不會往外推出離譜的結果。
            var matrix = [Double](repeating: 0, count: Self.terms * Self.terms), right = [SIMD3<Double>](repeating: .zero, count: Self.terms), total = 0.0
            for i in x.indices {
                let row = x[i], w = weights[i], rest = y[i] - SIMD3(row[1], row[2], row[3]); total += w
                for a in 0..<Self.terms { let v = row[a] * w; right[a] += rest * v; for b in 0...a { matrix[a * Self.terms + b] += v * row[b] } }
            }
            for a in 0..<Self.terms { matrix[a * Self.terms + a] += Self.ridge * total * (a == 0 ? 1e-3 : 1) }
            guard let solved = Self.solve(matrix, right) else { return nil }
            solution = solved
            solution[1].x += 1; solution[2].y += 1; solution[3].z += 1
            // 移動的物件或過曝的像素不是同一個對應關係，降低其影響。
            let errors = x.indices.map { i -> Double in simd_abs(y[i] - Self.evaluate(x[i], solution)).max() }
            let scale = 3 * (errors.sorted()[errors.count / 2] + 1e-4)
            for i in weights.indices { let e = errors[i] / scale; weights[i] = base[i] / (1 + e * e) }
        }
        coefficients = solution
    }

    static func basis(_ c: SIMD3<Double>) -> [Double] {
        let r = c.x, g = c.y, b = c.z
        return [1, r, g, b, r * r, g * g, b * b, r * g, g * b, r * b, r * r * r, g * g * g, b * b * b,
                r * r * g, r * r * b, g * g * r, g * g * b, b * b * r, b * b * g, r * g * b]
    }
    private static func evaluate(_ row: [Double], _ c: [SIMD3<Double>]) -> SIMD3<Double> {
        var sum = SIMD3<Double>.zero
        for i in 0..<terms { sum += c[i] * row[i] }
        return sum
    }
    static func encoded(_ v: SIMD3<Double>) -> SIMD3<Double> {
        func curve(_ value: Double) -> Double { let v = min(1, max(0, value)); return v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - 0.055 }
        return .init(curve(v.x), curve(v.y), curve(v.z))
    }
    static func decoded(_ v: SIMD3<Double>) -> SIMD3<Double> {
        func curve(_ value: Double) -> Double { let v = min(1, max(0, value)); return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return .init(curve(v.x), curve(v.y), curve(v.z))
    }

    /// 對稱正定矩陣，只使用下三角。
    private static func solve(_ matrix: [Double], _ right: [SIMD3<Double>]) -> [SIMD3<Double>]? {
        let n = terms; var l = matrix, x = right
        for i in 0..<n { for j in 0...i {
            var sum = l[i * n + j]
            for k in 0..<j { sum -= l[i * n + k] * l[j * n + k] }
            if i == j { guard sum > 0 else { return nil }; l[i * n + i] = sum.squareRoot() } else { l[i * n + j] = sum / l[j * n + j] }
        } }
        for i in 0..<n { for k in 0..<i { x[i] -= x[k] * l[i * n + k] }; x[i] /= l[i * n + i] }
        for i in stride(from: n - 1, through: 0, by: -1) { for k in (i + 1)..<max(n, i + 1) { x[i] -= x[k] * l[k * n + i] }; x[i] /= l[i * n + i] }
        return x
    }

    /// 相機顯影的顏色（sRGB 編碼值，0…1）；輸入為線性光。
    func display(_ linear: SIMD3<Double>) -> SIMD3<Double> {
        simd_clamp(Self.evaluate(Self.basis(Self.encoded(linear / peak)), coefficients), .zero, .one)
    }

    static let cubeSize = 33
    /// 貼片的 sRGB 樣本對應相機顯影的 sRGB 樣本；gain 為貼片壓低亮部的倍數。
    func cube(gain: Double) -> Data {
        let n = Self.cubeSize; var values = [SIMD4<Float>](); values.reserveCapacity(n * n * n)
        let steps = (0..<n).map { Self.decoded(.init(repeating: Double($0) / Double(n - 1))).x * gain }
        for b in 0..<n { for g in 0..<n { for r in 0..<n { let v = display(.init(steps[r], steps[g], steps[b])); values.append(.init(Float(v.x), Float(v.y), Float(v.z), 1)) } } }
        return values.withUnsafeBytes { Data($0) }
    }

    /// 由同一張照片的兩份顯影取樣。兩張影像大小相同；rect 為貼片的位置。
    static func measured(linear: CIImage, display: CIImage, around rect: CGRect, context: CIContext) -> Self? {
        guard linear.extent.size == display.extent.size, !rect.isEmpty else { return nil }
        func colors(_ image: CIImage, _ area: CGRect, _ count: Int, averaged: Bool) -> [SIMD3<Float>] {
            var source = image.transformed(by: CGAffineTransform(translationX: -image.extent.minX, y: -image.extent.minY)).cropped(to: area.insetBy(dx: -2, dy: -2)).clampedToExtent()
            if averaged {
                let weights = [CGFloat](repeating: 1 / 9, count: 9)
                source = source.applyingFilter("CIConvolution3X3", parameters: ["inputWeights": CIVector(values: weights, count: 9), "inputBias": 0])
            }
            let small = source.samplingNearest().transformed(by: CGAffineTransform(translationX: -area.minX, y: -area.minY))
                .transformed(by: CGAffineTransform(scaleX: CGFloat(count) / area.width, y: CGFloat(count) / area.height))
            var pixels = [SIMD4<Float>](repeating: .zero, count: count * count)
            context.render(small, toBitmap: &pixels, rowBytes: count * 16, bounds: CGRect(x: 0, y: 0, width: count, height: count), format: .RGBAf,
                           colorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB))
            return pixels.map { SIMD3($0.x, $0.y, $0.z) }
        }
        let whole = CGRect(origin: .zero, size: linear.extent.size), local = rect.insetBy(dx: -max(32, rect.width / 2), dy: -max(32, rect.height / 2)).integral.intersection(whole)
        guard local.width >= 8, local.height >= 8 else { return nil }
        return .init(linear: colors(linear, local, localGrid, averaged: true) + colors(linear, whole, globalGrid, averaged: false),
                     display: colors(display, local, localGrid, averaged: true) + colors(display, whole, globalGrid, averaged: false), local: localGrid * localGrid)
    }
}
