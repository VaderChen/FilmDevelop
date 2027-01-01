import CoreGraphics
import Foundation
import simd

/// 保留完整色度（4:4:4）的 JPEG 編碼器。
///
/// 系統編碼器在品質低於 100 時一律把色度縮成四分之一，底片的彩色顆粒與飽和的邊緣會因此模糊；
/// 品質 100 雖保留色度，檔案卻變成三倍。高品質匯出改用這裡的標準循序 JPEG（ITU-T T.81）：
/// 量化表依 libjpeg 的品質刻度，霍夫曼表依內容最佳化，並以重新起始標記分段平行編碼。
public enum PhotoJPEGEncoder {
    /// 附錄 K 的量化表，自然順序。
    private static let luma: [Int] = [
        16, 11, 10, 16, 24, 40, 51, 61, 12, 12, 14, 19, 26, 58, 60, 55, 14, 13, 16, 24, 40, 57, 69, 56, 14, 17, 22, 29, 51, 87, 80, 62,
        18, 22, 37, 56, 68, 109, 103, 77, 24, 35, 55, 64, 81, 104, 113, 92, 49, 64, 78, 87, 103, 121, 120, 101, 72, 92, 95, 98, 112, 100, 103, 99]
    private static let chroma: [Int] = [
        17, 18, 24, 47, 99, 99, 99, 99, 18, 21, 26, 66, 99, 99, 99, 99, 24, 26, 56, 99, 99, 99, 99, 99, 47, 66, 99, 99, 99, 99, 99, 99]
        + [Int](repeating: 99, count: 32)
    private static let zigzag: [Int] = [
        0, 1, 8, 16, 9, 2, 3, 10, 17, 24, 32, 25, 18, 11, 4, 5, 12, 19, 26, 33, 40, 48, 41, 34, 27, 20, 13, 6, 7, 14, 21, 28,
        35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23, 30, 37, 44, 51, 58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54, 47, 55, 62, 63]

    /// image 為 8 位元 RGBA 或 RGBX，色彩空間的描述檔一併寫入。quality 為 0…1。
    public static func encode(_ image: CGImage, quality: Double) -> Data? {
        let width = image.width, height = image.height, stride = image.bytesPerRow
        guard width > 0, height > 0, width <= 65535, height <= 65535, quality.isFinite, image.bitsPerComponent == 8, image.bitsPerPixel == 32,
              image.byteOrderInfo == .orderDefault || image.byteOrderInfo == .order32Big,
              [.noneSkipLast, .premultipliedLast, .last].contains(image.alphaInfo),
              let pixels = image.dataProvider?.data as Data?, pixels.count >= stride * (height - 1) + width * 4 else { return nil }
        let percent = min(100, max(1, (quality * 100).rounded())), scale = percent < 50 ? 5000 / percent : 200 - 2 * percent
        let tables = [luma, chroma].map { $0.map { min(255, max(1, Int((Double($0) * scale + 50) / 100))) } }
        let columns = (width + 7) / 8, rows = (height + 7) / 8
        // 每段須有相同的區塊數，且不超過標記能表示的上限。
        let segment = min(8, 65535 / columns), segments = (rows + segment - 1) / segment
        let reciprocals = tables.map { table in (0..<8).map { row in SIMD8<Float>((0..<8).map { 1 / Float(table[row * 8 + $0]) }) } }

        return pixels.withUnsafeBytes { raw -> Data? in
            let bytes = raw.bindMemory(to: UInt8.self).baseAddress!
            /// 依序交出一段內每個區塊的量化係數（鋸齒順序）；直流已換成與前一個區塊的差。
            func blocks(_ index: Int, _ body: (UnsafePointer<Int32>, Int) -> Void) {
                var previous = (Int32(0), Int32(0), Int32(0))
                var planes = [SIMD8<Float>](repeating: .zero, count: 24), values = [Int32](repeating: 0, count: 64)
                for by in (index * segment)..<min(rows, (index + 1) * segment) {
                    for bx in 0..<columns {
                        for y in 0..<8 {
                            let line = bytes + min(height - 1, by * 8 + y) * stride
                            var r = SIMD8<Float>(), g = r, b = r
                            for x in 0..<8 {
                                let p = line + min(width - 1, bx * 8 + x) * 4
                                r[x] = Float(p[0]); g[x] = Float(p[1]); b[x] = Float(p[2])
                            }
                            planes[y] = 0.299 * r + 0.587 * g + 0.114 * b - 128
                            planes[8 + y] = -0.168735892 * r - 0.331264108 * g + 0.5 * b
                            planes[16 + y] = 0.5 * r - 0.418687589 * g - 0.081312411 * b
                        }
                        for c in 0..<3 {
                            planes.withUnsafeMutableBufferPointer { buffer in
                                let block = buffer.baseAddress! + c * 8
                                transform(block); transpose(block); transform(block); transpose(block)
                                values.withUnsafeMutableBufferPointer { out in
                                    out.withMemoryRebound(to: SIMD8<Int32>.self) { lanes in
                                        for y in 0..<8 { lanes[y] = SIMD8<Int32>((block[y] * reciprocals[min(c, 1)][y]).rounded(.toNearestOrEven)) }
                                    }
                                }
                            }
                            let dc = values[0]
                            switch c {
                            case 0: values[0] = dc - previous.0; previous.0 = dc
                            case 1: values[0] = dc - previous.1; previous.1 = dc
                            default: values[0] = dc - previous.2; previous.2 = dc
                            }
                            values.withUnsafeBufferPointer { body($0.baseAddress!, min(c, 1)) }
                        }
                    }
                }
            }

            // 先由四分之一的段落統計符號，決定霍夫曼表；每個合法符號至少一次，確保都有編碼。
            let sampled = Array(Swift.stride(from: 0, to: segments, by: segments > 8 ? 4 : 1))
            var counted = [[Int]](repeating: [], count: sampled.count)
            counted.withUnsafeMutableBufferPointer { results in
                let results = Box(results)
                DispatchQueue.concurrentPerform(iterations: sampled.count) { i in
                    var counts = [Int](repeating: 0, count: 4 * 256)
                    blocks(sampled[i]) { block, table in symbols(block) { symbol, dc, _, _ in counts[(table * 2 + (dc ? 0 : 1)) * 256 + symbol] += 1 } }
                    results.value[i] = counts
                }
            }
            let codes = (0..<4).map { table -> Huffman in
                let legal = table % 2 == 0 ? Array(0...11) : [0x00, 0xF0] + (0...15).flatMap { run in (1...10).map { run << 4 | $0 } }
                return Huffman(legal.map { symbol in (symbol, 1 + counted.reduce(0) { $0 + $1[table * 256 + symbol] }) })
            }
            var coded = [[UInt8]](repeating: [], count: segments)
            coded.withUnsafeMutableBufferPointer { results in
                let results = Box(results)
                DispatchQueue.concurrentPerform(iterations: segments) { index in
                    var writer = Writer()
                    blocks(index) { block, table in
                        symbols(block) { symbol, dc, bits, size in
                            let code = codes[table * 2 + (dc ? 0 : 1)]
                            writer.put(code.code[symbol], code.length[symbol]); if size > 0 { writer.put(bits, size) }
                        }
                    }
                    results.value[index] = writer.finish()
                }
            }

            var out = Data([0xFF, 0xD8])
            func marker(_ code: UInt8, _ body: [UInt8]) { out.append(contentsOf: [0xFF, code, UInt8((body.count + 2) >> 8), UInt8((body.count + 2) & 255)]); out.append(contentsOf: body) }
            marker(0xE0, [0x4A, 0x46, 0x49, 0x46, 0, 1, 1, 1, 0, 72, 0, 72, 0, 0])
            if let profile = image.colorSpace?.copyICCData() as Data? {
                let size = 65519, count = (profile.count + size - 1) / size
                if count <= 255 { for i in 0..<count {
                    marker(0xE2, Array("ICC_PROFILE\0".utf8) + [UInt8(i + 1), UInt8(count)] + profile[profile.startIndex + i * size..<profile.startIndex + min(profile.count, (i + 1) * size)])
                } }
            }
            for (i, table) in tables.enumerated() { marker(0xDB, [UInt8(i)] + zigzag.map { UInt8(table[$0]) }) }
            marker(0xC0, [8, UInt8(height >> 8), UInt8(height & 255), UInt8(width >> 8), UInt8(width & 255), 3, 1, 0x11, 0, 2, 0x11, 1, 3, 0x11, 1])
            for (i, code) in codes.enumerated() { marker(0xC4, [UInt8((i % 2) << 4 | (i / 2))] + code.counts + code.symbols) }
            let interval = segment * columns
            marker(0xDD, [UInt8(interval >> 8), UInt8(interval & 255)])
            marker(0xDA, [3, 1, 0x00, 2, 0x11, 3, 0x11, 0, 63, 0])
            out.reserveCapacity(out.count + coded.reduce(2) { $0 + $1.count + 2 })
            for index in 0..<segments {
                out.append(contentsOf: coded[index]); coded[index] = []
                if index + 1 < segments { out.append(contentsOf: [0xFF, 0xD0 + UInt8(index % 8)]) }
            }
            out.append(contentsOf: [0xFF, 0xD9])
            return out
        }
    }

    /// 各段只寫入自己的位置。
    private struct Box<T>: @unchecked Sendable { let value: T; init(_ value: T) { self.value = value } }

    /// 沿欄方向的一維 DCT-II（正規化），八欄同時計算。
    @inline(__always) private static func transform(_ v: UnsafeMutablePointer<SIMD8<Float>>) {
        let c1: Float = 0.490392640, c2: Float = 0.461939766, c3: Float = 0.415734806, c4: Float = 0.353553391
        let c5: Float = 0.277785117, c6: Float = 0.191341716, c7: Float = 0.097545161
        let s0 = v[0] + v[7], s1 = v[1] + v[6], s2 = v[2] + v[5], s3 = v[3] + v[4]
        let d0 = v[0] - v[7], d1 = v[1] - v[6], d2 = v[2] - v[5], d3 = v[3] - v[4]
        let e0 = s0 + s3, e1 = s1 + s2, e2 = s0 - s3, e3 = s1 - s2
        v[0] = c4 * (e0 + e1); v[4] = c4 * (e0 - e1)
        v[2] = c2 * e2 + c6 * e3; v[6] = c6 * e2 - c2 * e3
        v[1] = (c1 * d0 + c3 * d1) + (c5 * d2 + c7 * d3); v[3] = (c3 * d0 - c7 * d1) - (c1 * d2 + c5 * d3)
        v[5] = (c5 * d0 - c1 * d1) + (c7 * d2 + c3 * d3); v[7] = (c7 * d0 - c5 * d1) + (c3 * d2 - c1 * d3)
    }
    @inline(__always) private static func transpose(_ v: UnsafeMutablePointer<SIMD8<Float>>) {
        v.withMemoryRebound(to: Float.self, capacity: 64) { f in
            for y in 0..<8 { for x in (y + 1)..<max(8, y + 1) { let t = f[y * 8 + x]; f[y * 8 + x] = f[x * 8 + y]; f[x * 8 + y] = t } }
        }
    }

    /// 一個區塊的霍夫曼符號：符號、是否為直流、附加位元及其長度。
    @inline(__always) private static func symbols(_ block: UnsafePointer<Int32>, _ emit: (Int, Bool, UInt32, Int) -> Void) {
        func size(_ v: Int32) -> Int { 32 - v.magnitude.leadingZeroBitCount }
        func bits(_ v: Int32, _ n: Int) -> UInt32 { UInt32(bitPattern: v < 0 ? v - 1 : v) & (1 << UInt32(n) - 1) }
        let n = size(block[0]); emit(n, true, bits(block[0], n), n)
        let order = order.value
        var run = 0
        for i in 1..<64 {
            // 量化後的交流係數不超過 1023，超出範圍時收在標準允許的上限。
            let v = min(1023, max(-1023, block[order[i]]))
            if v == 0 { run += 1; continue }
            while run > 15 { emit(0xF0, false, 0, 0); run -= 16 }
            let n = size(v); emit(run << 4 | n, false, bits(v, n), n); run = 0
        }
        if run > 0 { emit(0, false, 0, 0) }
    }
    private static let order: Box<UnsafePointer<Int>> = {
        let pointer = UnsafeMutablePointer<Int>.allocate(capacity: 64); for i in 0..<64 { pointer[i] = zigzag[i] }; return Box(UnsafePointer(pointer))
    }()

    /// 依次數建立長度不超過 16 位元的霍夫曼表（T.81 附錄 K.2、C.2）。
    private struct Huffman: Sendable {
        var counts = [UInt8](repeating: 0, count: 16), symbols: [UInt8] = []
        var code = [UInt32](repeating: 0, count: 256), length = [Int](repeating: 0, count: 256)

        init(_ frequencies: [(Int, Int)]) {
            // 多一個假符號，避免出現全為 1 的編碼。
            var weight = [Int](repeating: 0, count: 257), size = weight, other = [Int](repeating: -1, count: 257)
            for (symbol, count) in frequencies { weight[symbol] = count }
            weight[256] = 1
            while true {
                var a = -1, b = -1
                for i in 0...256 where weight[i] > 0 {
                    if a < 0 || weight[i] <= weight[a] { b = a; a = i } else if b < 0 || weight[i] <= weight[b] { b = i }
                }
                guard b >= 0 else { break }
                weight[a] += weight[b]; weight[b] = 0
                size[a] += 1; while other[a] >= 0 { a = other[a]; size[a] += 1 }
                other[a] = b
                size[b] += 1; while other[b] >= 0 { b = other[b]; size[b] += 1 }
            }
            var bits = [Int](repeating: 0, count: 258)
            for value in size where value > 0 { bits[value] += 1 }
            for i in Swift.stride(from: 257, to: 16, by: -1) {
                while bits[i] > 0 {
                    var j = i - 2; while bits[j] == 0 { j -= 1 }
                    bits[i] -= 2; bits[i - 1] += 1; bits[j + 1] += 2; bits[j] -= 1
                }
            }
            var last = 16; while bits[last] == 0 { last -= 1 }
            bits[last] -= 1
            for i in 1...16 { counts[i - 1] = UInt8(bits[i]) }
            let ordered = (0..<256).filter { size[$0] > 0 }.sorted { (size[$0], $0) < (size[$1], $1) }
            symbols = ordered.map { UInt8($0) }
            var next: UInt32 = 0, k = 0
            for i in 1...16 { for _ in 0..<bits[i] { code[ordered[k]] = next; length[ordered[k]] = i; next += 1; k += 1 }; next <<= 1 }
        }
    }

    private struct Writer {
        var bytes: [UInt8] = [], buffer: UInt64 = 0, filled = 0
        @inline(__always) mutating func put(_ value: UInt32, _ count: Int) {
            buffer = buffer << UInt64(count) | UInt64(value); filled += count
            while filled >= 8 {
                filled -= 8
                let byte = UInt8(truncatingIfNeeded: buffer >> UInt64(filled)); bytes.append(byte)
                if byte == 0xFF { bytes.append(0) }
            }
        }
        mutating func finish() -> [UInt8] { if filled > 0 { put(UInt32(1) << UInt32(8 - filled) - 1, 8 - filled) }; return bytes }
    }
}
