import CoreGraphics
import Foundation

/// 8 位元影像換算成線性光的精確對照表。
/// 系統的色彩轉換遇到 8 位元來源時，線性值只有 1/4096 的精度：sRGB 第 1～4 階變成 0.8、1.6、3.2、4.0，
/// Adobe RGB 最暗的四階全部變成 0，拉亮暗部就會出現不均勻的色階。浮點來源沒有這個問題，因此先以原本的
/// 編碼取出 0～255 階，再由浮點色階換算一次得到的對照表逐點取代。
public struct PhotoTransferTable: Sendable {
    /// 三個色版各 256 個線性值。
    let red: [Float], green: [Float], blue: [Float]
    /// 對照表使用的來源色彩空間；索引色影像為其底層色彩空間。
    public let source: CGColorSpace
    public let linear: CGColorSpace

    /// 沒有對應的線性色彩空間（CMYK、以查表定義的 RGB）時回傳 nil，由呼叫端沿用系統轉換。
    public init?(for image: CGImage) {
        guard image.bitsPerComponent == 8 || image.colorSpace?.model == .indexed, !image.isMask,
              !image.bitmapInfo.contains(.floatComponents), var space = image.colorSpace else { return nil }
        if space.model == .indexed { guard let base = space.baseColorSpace else { return nil }; space = base }
        let isGray = space.model == .monochrome
        guard isGray || space.model == .rgb,
              let linear = isGray ? CGColorSpace(name: CGColorSpace.extendedLinearSRGB) : CGColorSpaceCreateExtendedLinearized(space),
              let ramp = Self.ramp(in: space, linear: linear) else { return nil }
        red = ramp[0]; green = ramp[1]; blue = ramp[2]
        source = space; self.linear = linear
    }

    private static func ramp(in space: CGColorSpace, linear: CGColorSpace) -> [[Float]]? {
        let channels = space.model == .monochrome ? 1 : 4
        var samples = [Float](repeating: 1, count: 256 * channels)
        for level in 0..<256 { for channel in 0..<min(3, channels) { samples[level * channels + channel] = Float(level) / 255 } }
        let alpha = channels == 1 ? CGImageAlphaInfo.none : .noneSkipLast
        guard let provider = CGDataProvider(data: samples.withUnsafeBytes { Data($0) } as CFData),
              let image = CGImage(width: 256, height: 1, bitsPerComponent: 32, bitsPerPixel: 32 * channels, bytesPerRow: 1024 * channels,
                space: space, bitmapInfo: CGBitmapInfo(rawValue: alpha.rawValue | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
              let context = PhotoTransferTable.context(width: 256, height: 1, space: linear) else { return nil }
        context.setBlendMode(.copy)
        context.draw(image, in: CGRect(x: 0, y: 0, width: 256, height: 1))
        guard let pixels = context.data?.assumingMemoryBound(to: Float.self) else { return nil }
        let result = (0..<3).map { channel in (0..<256).map { pixels[$0 * 4 + channel] } }
        // 不單調或超出範圍的描述檔不使用對照表。
        guard result.allSatisfy({ table in table.allSatisfy(\.isFinite) && zip(table, table.dropFirst()).allSatisfy { $0 <= $1 } }) else { return nil }
        return result
    }

    static func context(width: Int, height: Int, space: CGColorSpace) -> CGContext? {
        CGContext(data: nil, width: width, height: height, bitsPerComponent: 32, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
    }

    /// 以來源編碼繪入 FP32 畫布，再就地換算；除了成品本身不另占整張影像的記憶體。
    public func linearized(_ image: CGImage) -> CGImage? {
        let width = image.width, height = image.height
        guard width > 0, height > 0 else { return nil }
        let isGray = source.model == .monochrome
        // 灰階畫布不能直接是 RGBA；先取出單一色版，展開時一併換算。
        guard let context = Self.context(width: width, height: height, space: isGray ? linear : source),
              let base = context.data else { return nil }
        let rowBytes = context.bytesPerRow, bounds = CGRect(x: 0, y: 0, width: width, height: height)
        nonisolated(unsafe) let pixels = base
        if isGray {
            guard image.alphaInfo == .none,
                  let plane = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                    space: source, bitmapInfo: CGImageAlphaInfo.none.rawValue), let levels = plane.data else { return nil }
            plane.setBlendMode(.copy)
            plane.draw(image, in: bounds)
            nonisolated(unsafe) let gray = levels
            let grayBytes = plane.bytesPerRow
            withExtendedLifetime(plane) {
                Self.rows(height) { y in
                    let input = (gray + y * grayBytes).assumingMemoryBound(to: UInt8.self)
                    let output = (pixels + y * rowBytes).assumingMemoryBound(to: Float.self)
                    for x in 0..<width {
                        let level = Int(input[x]), pixel = output + x * 4
                        pixel[0] = red[level]; pixel[1] = green[level]; pixel[2] = blue[level]; pixel[3] = 1
                    }
                }
            }
            return context.makeImage()
        }
        context.setBlendMode(.copy)
        context.draw(image, in: bounds)
        red.withUnsafeBufferPointer { red in green.withUnsafeBufferPointer { green in blue.withUnsafeBufferPointer { blue in
            nonisolated(unsafe) let tables = (red, green, blue)
            Self.rows(height) { y in
                let row = (pixels + y * rowBytes).assumingMemoryBound(to: Float.self)
                for x in 0..<width {
                    let pixel = row + x * 4, alpha = pixel[3]
                    guard alpha > 0 else { continue }
                    // 半透明像素的色彩已乘上透明度；還原後不一定落在整數階，於相鄰兩階之間內插。
                    pixel[0] = Self.value(pixel[0], alpha, tables.0)
                    pixel[1] = Self.value(pixel[1], alpha, tables.1)
                    pixel[2] = Self.value(pixel[2], alpha, tables.2)
                }
            }
        } } }
        return context.makeImage()?.copy(colorSpace: linear)
    }

    @inline(__always)
    private static func value(_ sample: Float, _ alpha: Float, _ table: UnsafeBufferPointer<Float>) -> Float {
        if alpha == 1 { return table[Int(min(max(sample, 0), 1) * 255 + 0.5)] }
        let level = min(max(sample / alpha, 0), 1) * 255, low = Int(level), fraction = level - Float(low)
        return (table[low] + (table[min(low + 1, 255)] - table[low]) * fraction) * alpha
    }

    private static func rows(_ height: Int, _ body: @Sendable (Int) -> Void) {
        let bands = min(height, 64)
        DispatchQueue.concurrentPerform(iterations: bands) { band in
            for y in height * band / bands..<height * (band + 1) / bands { body(y) }
        }
    }
}
