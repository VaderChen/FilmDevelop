import CoreGraphics
import Foundation
import ImageIO
import simd
import UniformTypeIdentifiers

/// 修補時決定模型要看哪些範圍，並補回原尺寸的細節。
///
/// 修補模型只處理固定大小的小圖，而且塗抹處在畫布上佔得愈大，畫得愈糊。因此：
/// - 成塊的塗抹連同足夠的周圍一次處理，讓模型看得到該接續的輪廓；
/// - 細長的塗抹（電線、刮痕）沿線分段，每段都接近原尺寸，前一段的結果供下一段參考。
///
/// 縮小過的部分再補回細節：模型決定「這裡應該是什麼」，小於小圖一個像素的紋理與顆粒則取自同一張照片裡最相似的地方，
/// 把那一塊在原尺寸上「原片減去小圖」的差加回來。原理同 Yi 等人的 Contextual Residual Aggregation（CVPR 2020）；
/// 尋找相似處用 PatchMatch（Barnes 等，2009）。亂數固定，同樣的塗抹每次得到同樣的結果。
public enum PhotoRepairDetail {
    public struct Raster: Sendable {
        public let width, height: Int
        public var pixels: [SIMD4<Float>]
        public init(width: Int, height: Int, pixels: [SIMD4<Float>]) {
            precondition(width > 0 && height > 0 && pixels.count == width * height)
            self.width = width; self.height = height; self.pixels = pixels
        }
    }

    /// 一次交給模型的範圍 frame，以及採用結果的部分 core。單位為像素，由上往下。
    public struct Window: Equatable, Sendable {
        public var frame, core: Box
    }
    public struct Box: Equatable, Sendable {
        public var x, y, width, height: Int
        public init(x: Int, y: Int, width: Int, height: Int) { self.x = x; self.y = y; self.width = width; self.height = height }
        public var maxX: Int { x + width }
        public var maxY: Int { y + height }
    }

    /// 成塊的塗抹：畫布邊長為塗抹處的幾倍。細長的塗抹：為線寬的幾倍。
    static let surroundings = 3.5, lineSurroundings = 4.0
    /// 長度超過寬度幾倍時視為細長。
    static let elongation = 2.5
    public static let maximumWindows = 16
    /// 小圖上小於這個尺度（像素）的細節取自原片，其餘用模型的輸出。
    static let softness = 1.0
    static let radius = 3, rounds = 5
    /// 找不到相似的地方時，搬來的細節只會是雜訊；均方差達到「此值加上當地紋理的強度」時減半。
    static let tolerance: Float = 0.0006

    // MARK: 範圍

    /// 縮小的塗抹處，用來快速查詢某個範圍內塗抹在哪裡。ratio 為此圖相對於工作影像的比例。
    public struct Probe {
        let hole: [Bool], width, height: Int, painted: Box, ratio: Double
        public init(hole: [Bool], width: Int, height: Int, painted: Box, ratio: Double) {
            precondition(hole.count == width * height)
            self.hole = hole; self.width = width; self.height = height; self.painted = painted; self.ratio = ratio
        }
        /// 範圍內塗抹處的外框，四周多留一格；沒有塗抹時為 nil。
        func bounds(_ box: Box) -> Box? {
            let a = max(0, Int(Double(box.x - painted.x) * ratio) - 1), b = min(width - 1, Int(Double(box.maxX - painted.x) * ratio) + 1)
            let c = max(0, Int(Double(box.y - painted.y) * ratio) - 1), d = min(height - 1, Int(Double(box.maxY - painted.y) * ratio) + 1)
            var x0 = Int.max, y0 = Int.max, x1 = -1, y1 = -1
            for y in stride(from: c, through: d, by: 1) { for x in stride(from: a, through: b, by: 1) where hole[y * width + x] {
                x0 = min(x0, x); y0 = min(y0, y); x1 = max(x1, x); y1 = max(y1, y)
            } }
            guard x1 >= 0 else { return nil }
            func edge(_ value: Int, _ origin: Int) -> Int { origin + Int((Double(value) / ratio).rounded(.down)) }
            let left = max(box.x, edge(x0 - 1, painted.x)), top = max(box.y, edge(y0 - 1, painted.y))
            let right = min(box.maxX, edge(x1 + 2, painted.x) + 1), bottom = min(box.maxY, edge(y1 + 2, painted.y) + 1)
            return left < right && top < bottom ? Box(x: left, y: top, width: right - left, height: bottom - top) : nil
        }
    }

    /// thickness 為塗抹處最寬的地方；單位與 painted 相同。
    public static func windows(probe: Probe, thickness: Double, imageWidth: Int, imageHeight: Int, model: Int, maximum: Int = maximumWindows) -> [Window] {
        let painted = probe.painted
        func frame(_ core: Box, _ side: Int) -> Box {
            func axis(_ start: Int, _ length: Int, _ limit: Int) -> (Int, Int) {
                let size = min(limit, max(side, length))
                return (min(limit - size, max(0, start + length / 2 - size / 2)), size)
            }
            let (x, w) = axis(core.x, core.width, imageWidth), (y, h) = axis(core.y, core.height, imageHeight)
            return Box(x: x, y: y, width: w, height: h)
        }
        let longest = max(painted.width, painted.height), whole = max(model, Int((Double(longest) * surroundings).rounded()))
        let single = [Window(frame: frame(painted, whole), core: painted)]
        guard whole > model, Double(longest) > thickness * elongation else { return single }
        var side = max(Double(model), thickness * lineSurroundings)
        while side < Double(whole) {
            // 線愈細，兩側需要的周圍愈少，每段就能處理愈長。
            let step = max(1, Int(min(side * 0.75, max(side * 0.5, side - thickness * (lineSurroundings - 1))))); var result: [Window] = []
            // 由塗抹處的起點開始切，不從固定的格線切，避免只剩幾個像素的零頭也要執行一次模型。
            var y = painted.y
            while y < painted.maxY, let rest = probe.bounds(Box(x: painted.x, y: y, width: painted.width, height: painted.maxY - y)) {
                y = rest.y; let height = min(step, painted.maxY - y); var x = painted.x
                while x < painted.maxX, let next = probe.bounds(Box(x: x, y: y, width: painted.maxX - x, height: height)) {
                    x = next.x
                    let core = probe.bounds(Box(x: x, y: y, width: min(step, painted.maxX - x), height: height)) ?? next
                    result.append(Window(frame: frame(core, Int(side)), core: core)); x += step
                }
                y += height
            }
            if result.count <= maximum { return result.isEmpty ? single : result }
            side *= 1.25
        }
        return single
    }

    /// 塗抹處最寬的地方（像素）：到邊緣最遠距離的兩倍。
    public static func thickness(_ hole: [Bool], width: Int, height: Int) -> Double {
        // 外圍補一圈空白，貼著邊緣的塗抹才有邊界。
        let w = width + 2, h = height + 2, far = Float(w + h); var d = [Float](repeating: 0, count: w * h)
        for y in 0..<height { for x in 0..<width where hole[y * width + x] { d[(y + 1) * w + x + 1] = far } }
        let diagonal = Float(2).squareRoot()
        for y in 1..<(h - 1) { for x in 1..<(w - 1) where d[y * w + x] > 0 {
            let i = y * w + x; d[i] = min(d[i], min(min(d[i - 1], d[i - w]) + 1, min(d[i - w - 1], d[i - w + 1]) + diagonal))
        } }
        var best: Float = 0
        for y in stride(from: h - 2, to: 0, by: -1) { for x in stride(from: w - 2, to: 0, by: -1) where d[y * w + x] > 0 {
            let i = y * w + x; d[i] = min(d[i], min(min(d[i + 1], d[i + w]) + 1, min(d[i + w + 1], d[i + w - 1]) + diagonal)); best = max(best, d[i])
        } }
        return Double(best) * 2
    }

    // MARK: 修補

    /// 依序修補各範圍。image 為線性光，hole 為同尺寸的塗抹處；完成的部分直接寫回 image，並從 hole 移除。
    /// predict 收到 sRGB 編碼的小圖與塗抹處，回傳同尺寸的修補結果。
    public static func fill(_ image: inout Raster, hole: inout [Bool], windows: [Window], model: Int,
                            predict: (Raster, [Bool]) async throws -> Raster) async throws {
        precondition(hole.count == image.pixels.count)
        for window in windows {
            try Task.checkCancellation()
            let f = window.frame, scale = min(1, Double(model) / Double(max(f.width, f.height)))
            let w = max(1, Int((Double(f.width) * scale).rounded())), h = max(1, Int((Double(f.height) * scale).rounded()))
            let gain = level(image, hole, f)
            // 縮小取整格平均；直接取樣會讓細紋變成假花紋，模型便照著假花紋修補。
            let small = resized(image, f, width: w, height: h, gain: gain), mask = reduced(hole, image.width, f, width: w, height: h)
            let repaired = try await predict(small, mask)
            precondition(repaired.width == w && repaired.height == h)
            restore(&image, &hole, window, small: small, repaired: repaired, mask: mask, gain: gain)
        }
    }

    /// 周圍的亮部上限；RAW 的高光超過 1，整體壓低後才能交給模型。極少數的反光點不計，避免畫面被壓得過暗。
    static func level(_ image: Raster, _ hole: [Bool], _ box: Box) -> Float {
        let step = max(1, Int((Double(box.width * box.height) / 40_000).squareRoot())); var values: [Float] = []
        for y in stride(from: box.y, to: box.maxY, by: step) { for x in stride(from: box.x, to: box.maxX, by: step) where !hole[y * image.width + x] {
            let v = image.pixels[y * image.width + x], m = max(v.x, max(v.y, v.z)); if m.isFinite { values.append(m) }
        } }
        values.sort()
        return values.isEmpty ? 1 : max(1, values[min(values.count - 1, values.count * 199 / 200)])
    }

    @inline(__always) static func encoded(_ v: SIMD4<Float>, _ scale: Float) -> SIMD4<Float> {
        @inline(__always) func curve(_ value: Float) -> Float {
            let v = value.isFinite ? min(1, max(0, value * scale)) : 0
            return v <= 0.0031308 ? 12.92 * v : 1.055 * powf(v, 1 / 2.4) - 0.055
        }
        return .init(curve(v.x), curve(v.y), curve(v.z), 1)
    }
    @inline(__always) static func decoded(_ v: SIMD4<Float>, _ scale: Float) -> SIMD4<Float> {
        @inline(__always) func curve(_ value: Float) -> Float {
            let v = min(1, max(0, value))
            return (v <= 0.04045 ? v / 12.92 : powf((v + 0.055) / 1.055, 2.4)) * scale
        }
        return .init(curve(v.x), curve(v.y), curve(v.z), 1)
    }

    static func restore(_ image: inout Raster, _ hole: inout [Bool], _ window: Window, small: Raster, repaired: Raster, mask: [Bool], gain: Float) {
        let w = small.width, h = small.height, f = window.frame, c = window.core, W = image.width
        // 塗抹掉的內容不得混進周圍的平均。
        var filled = small
        for i in mask.indices where mask[i] { filled.pixels[i] = repaired.pixels[i] }
        let base = blurred(filled, softness), found = matches(base, hole: mask)
        let kx = Double(f.width) / Double(w), ky = Double(f.height) / Double(h), inverse = 1 / gain
        image.pixels.withUnsafeMutableBufferPointer { pixels in hole.withUnsafeMutableBufferPointer { hole in
            // 只寫入塗抹處、只讀取塗抹處以外，兩者不重疊。
            nonisolated(unsafe) let pixels = pixels
            nonisolated(unsafe) let hole = hole
            DispatchQueue.concurrentPerform(iterations: c.height) { j in
                let y = c.y + j, v = (Double(y - f.y) + 0.5) / ky, row = min(h - 1, Int(v))
                for x in c.x..<c.maxX where hole[y * W + x] {
                    let u = (Double(x - f.x) + 0.5) / kx, column = min(w - 1, Int(u))
                    var value = sample(repaired, u, v)
                    if let found, found.places[row * w + column] >= 0 {
                        let match = Int(found.places[row * w + column])
                        let sx = min(f.width - 1, max(0, x - f.x + Int((Double(match % w - column) * kx).rounded())))
                        let sy = min(f.height - 1, max(0, y - f.y + Int((Double(match / w - row) * ky).rounded())))
                        let detail = encoded(pixels[(sy + f.y) * W + sx + f.x], inverse) - sample(base, (Double(sx) + 0.5) / kx, (Double(sy) + 0.5) / ky)
                        let weight = found.weights[row * w + column]
                        value = sample(base, u, v) * weight + value * (1 - weight) + detail * weight
                    }
                    pixels[y * W + x] = decoded(value, gain)
                }
            }
            for y in c.y..<c.maxY { for x in c.x..<c.maxX { hole[y * W + x] = false } }
        } }
    }

    /// 塗抹處每一點最相似的來源位置，與採用其細節的比例；沒有來源的位置為 −1。
    static func matches(_ image: Raster, hole: [Bool]) -> (places: [Int32], weights: [Float])? {
        let w = image.width, h = image.height, r = radius
        guard w > 2 * r + 1, h > 2 * r + 1 else { return nil }
        // 來源那一塊必須完全在塗抹範圍之外。
        var sums = [Int32](repeating: 0, count: (w + 1) * (h + 1))
        for y in 0..<h { for x in 0..<w {
            sums[(y + 1) * (w + 1) + x + 1] = (hole[y * w + x] ? 1 : 0) + sums[y * (w + 1) + x + 1] + sums[(y + 1) * (w + 1) + x] - sums[y * (w + 1) + x]
        } }
        var allowed = [Bool](repeating: false, count: w * h), sources: [Int32] = []
        for y in r..<(h - r) { for x in r..<(w - r) {
            let a = (y - r) * (w + 1), b = (y + r + 1) * (w + 1)
            if sums[b + x + r + 1] - sums[a + x + r + 1] - sums[b + x - r] + sums[a + x - r] == 0 { allowed[y * w + x] = true; sources.append(Int32(y * w + x)) }
        } }
        guard sources.count >= 64 else { return nil }
        let targets = hole.indices.filter { hole[$0] }
        var found = [Int32](repeating: -1, count: w * h), costs = [Float](repeating: .infinity, count: w * h), seed: UInt64 = 0x9E37_79B9_7F4A_7C15
        func random(_ limit: Int) -> Int {
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            return Int(seed % UInt64(limit))
        }
        image.pixels.withUnsafeBufferPointer { a in
            func cost(_ p: Int, _ q: Int, _ limit: Float) -> Float {
                let px = p % w, py = p / w, qx = q % w, qy = q / w; var total: Float = 0
                for j in -r...r {
                    let line = min(h - 1, max(0, py + j)) * w, other = (qy + j) * w
                    for i in -r...r {
                        let d = a[line + min(w - 1, max(0, px + i))] - a[other + qx + i]
                        total += d.x * d.x + d.y * d.y + d.z * d.z
                    }
                    if total >= limit { return .infinity }
                }
                return total
            }
            func attempt(_ p: Int, _ x: Int, _ y: Int) {
                guard x >= r, y >= r, x < w - r, y < h - r, allowed[y * w + x], found[p] != Int32(y * w + x) else { return }
                let value = cost(p, y * w + x, costs[p])
                if value < costs[p] { costs[p] = value; found[p] = Int32(y * w + x) }
            }
            for p in targets { let q = Int(sources[random(sources.count)]); found[p] = Int32(q); costs[p] = cost(p, q, .infinity) }
            for round in 0..<rounds {
                let step = round % 2 == 0 ? 1 : -1
                for index in stride(from: step > 0 ? 0 : targets.count - 1, through: step > 0 ? targets.count - 1 : 0, by: step) {
                    let p = targets[index], x = p % w, y = p / w
                    if x - step >= 0, x - step < w, found[p - step] >= 0 { let q = Int(found[p - step]); attempt(p, q % w + step, q / w) }
                    if y - step >= 0, y - step < h, found[p - step * w] >= 0 { let q = Int(found[p - step * w]); attempt(p, q % w, q / w + step) }
                    var reach = max(w, h)
                    while reach >= 1 {
                        let q = Int(found[p]); attempt(p, q % w + random(2 * reach + 1) - reach, q / w + random(2 * reach + 1) - reach); reach /= 2
                    }
                }
            }
        }
        let count = Float((2 * r + 1) * (2 * r + 1))
        for p in targets {
            let x = p % w, y = p / w; var sum = SIMD4<Float>.zero, squares = SIMD4<Float>.zero
            for j in -r...r { for i in -r...r {
                let v = image.pixels[min(h - 1, max(0, y + j)) * w + min(w - 1, max(0, x + i))]; sum += v; squares += v * v
            } }
            let spread = squares / count - (sum / count) * (sum / count), allowance = tolerance + max(0, (spread.x + spread.y + spread.z) / 3)
            costs[p] = allowance / (allowance + costs[p] / (count * 3))
        }
        return (found, costs)
    }

    // MARK: 影像

    /// 座標以像素邊界為整數；邊緣延伸。
    @inline(__always) static func sample(_ image: Raster, _ u: Double, _ v: Double) -> SIMD4<Float> {
        let x = min(Double(image.width - 1), max(0, u - 0.5)), y = min(Double(image.height - 1), max(0, v - 0.5))
        let x0 = Int(x), y0 = Int(y), x1 = min(image.width - 1, x0 + 1), y1 = min(image.height - 1, y0 + 1), fx = Float(x - Double(x0)), fy = Float(y - Double(y0))
        let top = image.pixels[y0 * image.width + x0] * (1 - fx) + image.pixels[y0 * image.width + x1] * fx
        let bottom = image.pixels[y1 * image.width + x0] * (1 - fx) + image.pixels[y1 * image.width + x1] * fx
        return top * (1 - fy) + bottom * fy
    }

    static func blurred(_ image: Raster, _ sigma: Double) -> Raster {
        let reach = Int((sigma * 3).rounded(.up)); var weights = (-reach...reach).map { Float(exp(-Double($0 * $0) / (2 * sigma * sigma))) }
        let total = weights.reduce(0, +); weights = weights.map { $0 / total }
        let w = image.width, h = image.height; var middle = image, output = image
        for y in 0..<h { for x in 0..<w {
            var v = SIMD4<Float>.zero
            for (i, weight) in weights.enumerated() { v += image.pixels[y * w + min(w - 1, max(0, x + i - reach))] * weight }
            middle.pixels[y * w + x] = v
        } }
        for y in 0..<h { for x in 0..<w {
            var v = SIMD4<Float>.zero
            for (i, weight) in weights.enumerated() { v += middle.pixels[min(h - 1, max(0, y + i - reach)) * w + x] * weight }
            output.pixels[y * w + x] = v
        } }
        return output
    }

    /// 範圍內以 sRGB 編碼值縮小；每一格取涵蓋面積的平均。
    static func resized(_ image: Raster, _ box: Box, width: Int, height: Int, gain: Float) -> Raster {
        let inverse = 1 / gain
        return resized(image, box, width: width, height: height) { encoded($0, inverse) }
    }

    /// 貼片縮小到畫面需要的尺寸。linear 為真時以線性光平均並回傳線性影像；否則直接平均樣本（遮罩）。
    static func fitted(_ image: CGImage, width: Int, height: Int, linear: Bool) -> CGImage? {
        let space = linear ? CGColorSpace(name: CGColorSpace.sRGB)! : (image.colorSpace?.model == .rgb ? image.colorSpace! : CGColorSpace(name: CGColorSpace.sRGB)!)
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                          space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            context.setBlendMode(.copy); context.interpolationQuality = .none
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard drawn else { return nil }
        let table = (0...255).map { value -> Float in linear ? decoded(.init(repeating: Float(value) / 255), 1).x : Float(value) / 255 }
        let pixels = [SIMD4<Float>](unsafeUninitializedCapacity: image.width * image.height) { target, count in
            for i in 0..<target.count { target[i] = .init(table[Int(bytes[i * 4])], table[Int(bytes[i * 4 + 1])], table[Int(bytes[i * 4 + 2])], 1) }
            count = target.count
        }
        let small = resized(Raster(width: image.width, height: image.height, pixels: pixels), Box(x: 0, y: 0, width: image.width, height: image.height), width: width, height: height) { $0 }
        let data = small.pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData), let output = CGColorSpace(name: linear ? CGColorSpace.linearSRGB : CGColorSpace.sRGB) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 32, bitsPerPixel: 128, bytesPerRow: width * 16, space: output,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    static func resized(_ image: Raster, _ box: Box, width: Int, height: Int, convert: @Sendable (SIMD4<Float>) -> SIMD4<Float>) -> Raster {
        func axis(_ from: Int, _ to: Int) -> [(Int, [Float])] {
            let k = Double(from) / Double(to)
            return (0..<to).map { i in
                let a = Double(i) * k, b = a + k, first = Int(a), last = min(from, max(first + 1, Int((b - 1e-9).rounded(.up))))
                let weights = (first..<last).map { Float((min(b, Double($0 + 1)) - max(a, Double($0))) / k) }, total = weights.reduce(0, +)
                return (first, weights.map { $0 / total })
            }
        }
        let xs = axis(box.width, width), ys = axis(box.height, height)
        var output = [SIMD4<Float>](repeating: .zero, count: width * height)
        output.withUnsafeMutableBufferPointer { target in
            nonisolated(unsafe) let target = target
            DispatchQueue.concurrentPerform(iterations: height) { y in
                let (top, rows) = ys[y]; var line = [SIMD4<Float>](repeating: .zero, count: box.width)
                for (j, weight) in rows.enumerated() {
                    let start = (box.y + top + j) * image.width + box.x
                    for x in 0..<box.width { line[x] += convert(image.pixels[start + x]) * weight }
                }
                for x in 0..<width { var v = SIMD4<Float>.zero; for (i, weight) in xs[x].1.enumerated() { v += line[xs[x].0 + i] * weight }; target[y * width + x] = v }
            }
        }
        return Raster(width: width, height: height, pixels: output)
    }

    /// 縮小後的塗抹處；格內只要有一點塗抹就算。
    static func reduced(_ hole: [Bool], _ stride: Int, _ box: Box, width: Int, height: Int) -> [Bool] {
        var output = [Bool](repeating: false, count: width * height)
        for y in 0..<box.height {
            let row = min(height - 1, Int((Double(y) + 0.5) * Double(height) / Double(box.height))) * width, start = (box.y + y) * stride + box.x
            for x in 0..<box.width where hole[start + x] { output[row + min(width - 1, Int((Double(x) + 0.5) * Double(width) / Double(box.width)))] = true }
        }
        return output
    }

    /// 貼片隨照片的編輯紀錄保存，每次預覽都會傳給引擎；帶顆粒的 PNG 是 JPEG 的數倍大。
    /// visible 以外不會顯示，填入單一顏色以節省空間。回傳影像與壓低亮部的倍數。
    public static func patch(_ image: Raster, _ box: Box, visible: [Bool], quality: Double) -> (data: Data, gain: Double)? {
        precondition(visible.count == box.width * box.height)
        // 多留兩個 JPEG 區塊，填入的顏色才不會滲進看得到的地方。
        let kept = widened(visible, box.width, box.height, 32)
        var peak: Float = 1, sum = SIMD4<Float>.zero, count: Float = 0
        var bytes = [UInt8](repeating: 255, count: box.width * box.height * 4)
        func write(_ v: SIMD4<Float>, _ i: Int) { for c in 0..<3 { bytes[i * 4 + c] = UInt8((min(1, max(0, v[c])) * 255).rounded()) } }
        for y in 0..<box.height { for x in 0..<box.width where kept[y * box.width + x] {
            let v = image.pixels[(box.y + y) * image.width + box.x + x], m = max(v.x, max(v.y, v.z))
            if m.isFinite { peak = max(peak, m) }
        } }
        for y in 0..<box.height { for x in 0..<box.width where kept[y * box.width + x] {
            let v = encoded(image.pixels[(box.y + y) * image.width + box.x + x], 1 / peak); write(v, y * box.width + x); sum += v; count += 1
        } }
        let average = count > 0 ? sum / count : .init(repeating: 0.5)
        for i in kept.indices where !kept[i] { write(average, i) }
        let data = NSMutableData()
        guard let provider = CGDataProvider(data: Data(bytes) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB),
              let cgImage = CGImage(width: box.width, height: box.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: box.width * 4, space: space,
                                    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: provider, decode: nil,
                                    shouldInterpolate: false, intent: .defaultIntent),
              let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, cgImage, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? (data as Data, Double(peak)) : nil
    }

    static func widened(_ mask: [Bool], _ w: Int, _ h: Int, _ reach: Int) -> [Bool] {
        func pass(_ input: [Bool], _ count: Int, _ length: Int, _ line: Int, _ step: Int) -> [Bool] {
            var output = input
            for i in 0..<count {
                var last = -reach - 1
                for j in 0..<length { let k = i * line + j * step; if input[k] { last = j } else if j - last <= reach { output[k] = true } }
                last = length + reach + 1
                for j in Swift.stride(from: length - 1, through: 0, by: -1) { let k = i * line + j * step; if input[k] { last = j } else if last - j <= reach { output[k] = true } }
            }
            return output
        }
        return pass(pass(mask, h, w, w, 1), w, h, 1, w)
    }
}
