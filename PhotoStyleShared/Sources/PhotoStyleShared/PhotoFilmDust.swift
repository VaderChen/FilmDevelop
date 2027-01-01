import CoreImage
import Foundation
import simd

/// 底片上的灰塵、毛屑與刮痕。
///
/// 掃描或放大時，底片表面的灰塵擋住光線。負片被擋住的地方等於密度很高，翻成正像後是白點；正片被擋住就是黑點。片基上的刮痕
/// 把光折射到別處，結果相同。痕跡固定在整張底片上：裁切、縮放都不會移動，不同解析度看到的是同一張底片。
///
/// 數量與大小取自 Ivanova、Williamson、Henderson 2023（arXiv 2302.10004）表 1：10 張受損的 35 mm 底片共標註 12,135 處，
/// 分成五類，列出數量、平均面積與標準差。面積依論文用 Gamma 分布，這裡存成 33 個分位數；刮痕的標準差是平均的兩倍多，Gamma 會有
/// 三分之一小到看不見，改用平均與標準差相同的對數常態分布。論文的刮痕只有 65 條，100 時取三倍，並隨數值等比增加。
/// 毛屑與刮痕的寬度、彎曲、濃淡與疏密沒有公開數字，為設計值。底片愈大張，痕跡愈多、相對愈小。
public enum PhotoFilmDust {
    static let tile = 32
    private enum Kind: Int, CaseIterable { case dirt, dust, longHair, shortHair, scratch }
    /// 每張 36 × 24 mm 的數量。
    private static let counts = [270, 763.1, 39.8, 134.1, 19.5]
    /// 面積（平方微米）的 33 個分位數。
    private static let areas: [[Double]] = [
        [0, 46, 137, 262, 416, 597, 804, 1037, 1296, 1582, 1896, 2239, 2613, 3020, 3463, 3946, 4472, 5045, 5673, 6363, 7123, 7966, 8906, 9965, 11169, 12557, 14186, 16145, 18583, 21781, 26371, 34388, 58218],
        [0, 1012, 1266, 1457, 1619, 1764, 1897, 2024, 2146, 2264, 2381, 2496, 2611, 2726, 2842, 2960, 3081, 3205, 3333, 3466, 3605, 3752, 3908, 4075, 4257, 4457, 4681, 4938, 5243, 5622, 6136, 6973, 9213],
        [0, 8715, 12388, 15370, 18028, 20499, 22855, 25140, 27383, 29606, 31827, 34061, 36320, 38619, 40969, 43383, 45877, 48466, 51169, 54007, 57006, 60198, 63624, 67335, 71403, 75924, 81041, 86972, 94080, 103042, 115361, 135789, 192090],
        [0, 2147, 3195, 4072, 4868, 5618, 6342, 7049, 7749, 8447, 9149, 9858, 10579, 11316, 12072, 12853, 13662, 14504, 15387, 16317, 17303, 18356, 19489, 20720, 22073, 23582, 25296, 27287, 29683, 32713, 36897, 43869, 63240],
        [2506, 7518, 11707, 15666, 19639, 23729, 28002, 32509, 37298, 42414, 47907, 53834, 60256, 67247, 74893, 83297, 92584, 102905, 114452, 127466, 142255, 159226, 178924, 202098, 229819, 263668, 306110, 361236, 436474, 547153, 732185, 1140231, 3318405]
    ]

    /// 未啟用時呼叫端不可登記這個階段，理由見 PhotoFilmScanSharpness.isActive。
    public static func isActive(_ effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> Bool {
        stock != nil && strength > 0 && ((effects.filmDust ?? 0) > 0 || (effects.filmScratches ?? 0) > 0)
    }

    /// 同一組編號永遠得到同一個 0～1 的數；兩種語言的結果逐位元相同。
    static func random(_ seed: UInt32, _ kind: UInt32, _ item: UInt32, _ channel: UInt32) -> Double {
        var h = seed &* 0x9E3779B1 ^ (kind &+ 1) &* 0x85EBCA77 ^ (item &+ 1) &* 0xC2B2AE3D ^ (channel &+ 1) &* 0x27D4EB2F
        h ^= h >> 16; h = h &* 0x7FEB352D; h ^= h >> 15; h = h &* 0x846CA68B; h ^= h >> 16
        return (Double(h) + 0.5) / 4294967296
    }

    /// 擋住的光，0 為沒有痕跡。只有出現痕跡的 32 × 32 格才配置記憶體。
    struct Marks {
        let width: Int, height: Int, columns: Int
        var index: [Int32], values: [Float] = []

        /// frame 為裁切前的整張底片，extent 為目前影像；座標相同，Y 向上。
        init(_ effects: PhotoFilmEffects, strength: Double, frame: CGRect, extent: CGRect) {
            let e = effects.clamped(), dusty = (e.filmDust ?? 0) / 100, worn = (e.filmScratches ?? 0) / 100
            // 痕跡在底片表面，濃淡不跟著風格強度改變；只在強度接近 0 時淡出，和原片銜接。
            let strength = min(1, max(0, strength) / 0.2)
            width = Int(extent.width); height = Int(extent.height); columns = (width + tile - 1) / tile
            index = .init(repeating: -1, count: columns * ((height + tile - 1) / tile))
            let upright = frame.height > frame.width, longer = Double(max(frame.width, frame.height)), shorter = Double(min(frame.width, frame.height))
            let along = e.filmWidthMM * 1000, scale = longer / along, across = shorter / scale, film = (min(12, along * across / 864e6) * 50).rounded() / 50
            let seed = UInt32((e.dustPattern ?? 1).rounded()) ^ (e.frameSeed ?? 0)
            // 痕跡成群出現：6 × 4 區的疏密不同。
            var share = [0.0]
            for i in 0..<24 { let u = PhotoFilmDust.random(seed, 9, UInt32(i), 0); share.append(share[i] + 0.25 + 2.25 * u * u) }
            for kind in Kind.allCases {
                // 灰塵的數量隨數值的平方增加，低的一端才能細調；只要不是 0 就至少有一個。
                let level = kind == .scratch ? worn : dusty * dusty
                for i in 0..<UInt32((PhotoFilmDust.counts[kind.rawValue] * film * level).rounded(.up)) {
                    func u(_ channel: UInt32) -> Double { PhotoFilmDust.random(seed, UInt32(kind.rawValue), i, channel) }
                    let pick = u(0) * share[24]
                    var cell = 0
                    while cell < 23 && share[cell + 1] < pick { cell += 1 }
                    var x = (Double(cell % 6) + u(1)) * along / 6, y = (Double(cell / 6) + u(2)) * across / 4, angle = 2 * Double.pi * u(4)
                    // 長刮痕來自走片，沿著片長；其他方向是拿取時造成的短刮痕。
                    let handled = kind == .scratch && u(8) >= 0.75
                    if kind == .scratch && !handled { angle = 0.05 * (2 * u(4) - 1) }
                    // 直幅是把相機轉 90°，底片上的痕跡跟著轉。
                    if upright { (x, y) = (across - y, x); angle += Double.pi / 2 }
                    let at = u(3) * 32, cut = min(31, Int(at)), table = PhotoFilmDust.areas[kind.rawValue]
                    place(kind, x: x * scale - Double(extent.minX - frame.minX), y: Double(height) - (y * scale - Double(extent.minY - frame.minY)),
                          area: table[cut] + (table[cut + 1] - table[cut]) * (at - Double(cut)), angle: -angle, scale: scale, longest: kind == .scratch ? (handled ? 5000 : along) : 7000,
                          u: .init(u(5), u(6), u(7)), strength: strength)
                }
            }
        }

        subscript(_ x: Int, _ y: Int) -> Float {
            let start = index[y / tile * columns + x / tile]
            return start < 0 ? 0 : values[Int(start) + y % tile * tile + x % tile]
        }

        private mutating func cover(_ x: Int, _ y: Int, _ amount: Double) {
            let cell = y / tile * columns + x / tile
            if index[cell] < 0 { index[cell] = Int32(values.count); values.append(contentsOf: repeatElement(0, count: tile * tile)) }
            let at = Int(index[cell]) + y % tile * tile + x % tile
            values[at] = Float(1 - (1 - Double(values[at])) * (1 - amount))
        }

        private func range(_ low: Double, _ high: Double, _ end: Int) -> Range<Int> {
            let first = Int(min(Double(end), max(0, low.rounded(.down)))), last = Int(min(Double(end), max(0, high.rounded(.up))))
            return first..<max(first, last)
        }

        /// x、y 為像素座標（Y 向下），area 為平方微米，scale 為每微米的像素數，longest 為最長的長度（微米）。
        private mutating func place(_ kind: Kind, x: Double, y: Double, area: Double, angle: Double, scale: Double, longest: Double, u: SIMD3<Double>, strength: Double) {
            if kind == .dirt || kind == .dust {
                let radius = (max(area, 300) / Double.pi).squareRoot() * scale, ratio = (kind == .dust ? 0.75 + 0.25 * u.x : 0.45 + 0.5 * u.x).squareRoot(), rough = kind == .dust ? 0.08 : 0.28
                // 比一個像素小的灰塵依面積變淡。
                let drawn = max(radius, 0.6), a = drawn / ratio, b = drawn * ratio, soft = max(0.5, 0.12 * drawn), reach = a * (1 + 2.2 * rough) + soft + 1
                let opacity = (0.55 + 0.45 * u.z) * min(1, radius * radius / (drawn * drawn)) * strength, c = cos(angle), s = sin(angle)
                for py in range(y - reach, y + reach, height) {
                    for px in range(x - reach, x + reach, width) {
                        let dx = Double(px) + 0.5 - x, dy = Double(py) + 0.5 - y, p = (dx * c + dy * s) / a, q = (-dx * s + dy * c) / b, turn = atan2(q, p)
                        let edge = 1 + rough * (sin(2 * turn + 6.3 * u.y) + 0.7 * sin(3 * turn + 17 * u.y) + 0.5 * sin(5 * turn + 31 * u.y))
                        let v = min(1, max(0, 0.5 + (edge - hypot(p, q)) * drawn / (2 * soft)))
                        if v > 0 { cover(px, py, opacity * v) }
                    }
                }
                return
            }
            // 毛屑與刮痕：寬度固定，長度由面積決定；以短直線連成曲線。
            var wide = kind == .scratch ? 6 + 10 * u.x : 12 + 14 * u.x
            let length = min(area / wide, longest)
            if kind != .scratch { wide = max(wide, area / length) }
            guard length * scale > 1 else { return }
            let bend = (2 * u.y - 1) * (kind == .longHair ? 2.6 : kind == .shortHair ? 1.6 : 0.03), wave = kind == .scratch ? 0 : 0.6
            let half = wide * scale / 2, opacity = (kind == .scratch ? 0.25 + 0.5 * u.z : 0.5 + 0.5 * u.z) * strength, pieces = min(400, max(8, Int(length * scale / 6)))
            var points = [SIMD2<Double>.zero], sum = SIMD2<Double>.zero
            for i in 0..<pieces {
                let s = (Double(i) + 0.5) / Double(pieces) - 0.5, turn = angle + bend * (s + wave * sin(5 * s + 6.3 * u.z)), step = length * scale / Double(pieces)
                points.append(points[i] + SIMD2(cos(turn), sin(turn)) * step)
                sum += points[i + 1]
            }
            let shift = SIMD2(x, y) - sum / Double(pieces + 1)
            for i in points.indices { points[i] += shift }
            /// 像素中心到第 k 段的距離。
            func distance(_ k: Int, _ at: SIMD2<Double>) -> Double {
                guard k >= 0, k < pieces else { return 1e30 }
                let d = points[k + 1] - points[k], from = at - points[k], t = min(1, max(0, (from.x * d.x + from.y * d.y) / (d.x * d.x + d.y * d.y + 1e-12)))
                return hypot(from.x - t * d.x, from.y - t * d.y)
            }
            // 每個像素只算在最近的一段，相鄰兩段的接點不會重疊變濃。
            for i in 0..<pieces {
                let low = simd_min(points[i], points[i + 1]) - (half + 1), high = simd_max(points[i], points[i + 1]) + (half + 1)
                for py in range(low.y, high.y, height) {
                    for px in range(low.x, high.x, width) {
                        let at = SIMD2(Double(px) + 0.5, Double(py) + 0.5), d = distance(i, at), v = min(min(1, 2 * half), max(0, half + 0.5 - d))
                        if v > 0, d < distance(i - 1, at), d <= distance(i + 1, at) { cover(px, py, opacity * v) }
                    }
                }
            }
        }
    }

    // MARK: 混色

    /// 痕跡只占少數像素，直接在共用記憶體上修改。frame 為裁切前的整張底片，extent 為目前影像。
    public static func pass(effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?, frame: CGRect, extent: CGRect) -> PhotoFilmMetalStage.Pass? {
        guard isActive(effects, strength: strength, stock: stock), let stock else { return nil }
        return { source, destination in
            guard source.width == destination.width, source.height == destination.height, source.width == Int(extent.width), source.height == Int(extent.height) else { return false }
            let marks = Marks(effects, strength: strength, frame: frame, extent: extent), dark = stock.showsDustDark, white = Self.white(effects)
            let input = source.memory.contents().assumingMemoryBound(to: SIMD4<Float>.self), output = destination.memory.contents().assumingMemoryBound(to: SIMD4<Float>.self)
            let sourceTexels = source.rowTexels, destinationTexels = destination.rowTexels
            marks.values.withUnsafeBufferPointer { values in
                DispatchQueue.concurrentPerform(iterations: (marks.height + tile - 1) / tile) { band in
                    for y in band * tile..<min(marks.height, (band + 1) * tile) {
                        let from = input + y * sourceTexels, to = output + y * destinationTexels
                        to.update(from: from, count: marks.width)
                        for column in 0..<marks.columns {
                            let start = Int(marks.index[band * marks.columns + column])
                            guard start >= 0 else { continue }
                            for x in column * tile..<min(marks.width, (column + 1) * tile) {
                                let amount = values[start + y % tile * tile + x % tile]
                                if amount > 0 { to[x] = blended(from[x], Double(amount), dark: dark, white: white) }
                            }
                        }
                    }
                }
            }
            return true
        }
    }

    /// 掃描底片時痕跡翻成正像是純白；印在相紙上最亮只到紙的白。
    static func white(_ effects: PhotoFilmEffects) -> Double { effects.scannerSource == .paper ? 0.95 : 1 }

    private static func blended(_ p: SIMD4<Float>, _ amount: Double, dark: Bool, white: Double) -> SIMD4<Float> {
        guard p.w > 0 else { return p }
        let alpha = Double(p.w)
        var result = p
        for i in 0..<3 {
            if dark { result[i] = Float(Double(p[i]) * (1 - amount)); continue }
            let v = Double(p[i]) / alpha, x = min(1, max(0, v)), y = x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1 / 2.4) - 0.055
            let z = y + max(0, white - y) * amount
            result[i] = Float(((z <= 0.04045 ? z / 12.92 : pow((z + 0.055) / 1.055, 2.4)) + v - x) * alpha)
        }
        return result
    }

    // MARK: 運算圖

    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static let kernel = PhotoGPUColorKernel.make("filmDust", parameters: "__sample src, __sample mark, float darkens, float white", body: """
        if (src.a<=0.0 || mark.r<=0.0) return src;
        if (darkens>0.5) return vec4(src.rgb*(1.0-mark.r),src.a);
        vec3 v=src.rgb/src.a, x=clamp(v,vec3(0.0),vec3(1.0));
        vec3 y=vec3(x.r<=0.0031308?12.92*x.r:1.055*pow(x.r,1.0/2.4)-0.055,x.g<=0.0031308?12.92*x.g:1.055*pow(x.g,1.0/2.4)-0.055,x.b<=0.0031308?12.92*x.b:1.055*pow(x.b,1.0/2.4)-0.055);
        vec3 z=y+max(vec3(white)-y,vec3(0.0))*mark.r;
        vec3 o=vec3(z.r<=0.04045?z.r/12.92:pow((z.r+0.055)/1.055,2.4),z.g<=0.04045?z.g/12.92:pow((z.g+0.055)/1.055,2.4),z.b<=0.04045?z.b/12.92:pow((z.b+0.055)/1.055,2.4));
        return vec4((o+v-x)*src.a,src.a);
        """)

    /// 無法直接讀寫點陣時的備援。
    public static func apply(to image: CIImage, effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?, frame: CGRect) -> CIImage {
        guard isActive(effects, strength: strength, stock: stock), let stock, let kernel, let linear = image.matchedFromWorkingSpace(to: space) else { return image }
        let extent = image.extent, marks = Marks(effects, strength: strength, frame: frame, extent: extent)
        var cover = [Float](repeating: 0, count: marks.width * marks.height)
        for y in 0..<marks.height { for x in 0..<marks.width { cover[y * marks.width + x] = marks[x, y] } }
        let map = CIImage(bitmapData: cover.withUnsafeBufferPointer { Data(buffer: $0) }, bytesPerRow: marks.width * 4, size: .init(width: marks.width, height: marks.height), format: .Rf, colorSpace: nil)
            .transformed(by: .init(translationX: extent.minX, y: extent.minY))
        guard let result = kernel.apply(extent: extent, arguments: [linear, map, stock.showsDustDark ? 1 : 0, white(effects)]) else { return image }
        return (result.matchedToWorkingSpace(from: space) ?? image).cropped(to: extent)
    }
}
