import Foundation
import CoreImage
import ImageIO

/// 修復結果獨立於底片配方，以原始照片的正規化座標保存，預覽及匯出共用。
public struct PhotoRepairPatch: Codable, Equatable, Sendable {
    public let id: UUID
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double
    public let imageData: Data
    public let maskData: Data
    public let linearGain: Double
    /// 只在算圖時使用，不隨紀錄保存；見 adapted。
    private var tone: PhotoRepairTone?
    private enum CodingKeys: String, CodingKey { case id, x, y, width, height, imageData, maskData, linearGain }

    public init(x: Double, y: Double, width: Double, height: Double,
                imageData: Data, maskData: Data, linearGain: Double = 1) {
        id = UUID(); self.x = x; self.y = y; self.width = width; self.height = height
        self.imageData = imageData; self.maskData = maskData; self.linearGain = linearGain
    }

    /// 換算後的修補內容；同一張照片反覆算圖時不必每次重新解碼。NSCache 本身可跨執行緒使用。
    private nonisolated(unsafe) static let replacements: NSCache<NSData, CGImage> = {
        let cache = NSCache<NSData, CGImage>()
        cache.totalCostLimit = 64 << 20
        return cache
    }()

    /// 修補內容存成 8 位元 PNG，由系統換算會損失暗部的精度（見 PhotoTransferTable）；周圍的照片已是精確值，拉亮後會看出差別。
    private var exactReplacement: CIImage? {
        let key = imageData as NSData
        if let image = Self.replacements.object(forKey: key) { return CIImage(cgImage: image) }
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let exact = PhotoTransferTable(for: image)?.linearized(image) else { return nil }
        Self.replacements.setObject(exact, forKey: key, cost: exact.bytesPerRow * exact.height)
        return CIImage(cgImage: exact)
    }

    /// 原尺寸的貼片以 JPEG 保存。畫面較小時先平均再取樣，否則細節會變成閃爍的雜點；舊版的 PNG 貼片維持原本的取樣方式。
    /// 舊紀錄的貼片是 PNG，外觀維持不變。
    public var isDetailed: Bool { imageData.starts(with: [0xFF, 0xD8]) }

    private final class FittedKey: NSObject {
        let data: Data, width, height: Int
        init(_ data: Data, _ width: Int, _ height: Int) { self.data = data; self.width = width; self.height = height }
        override var hash: Int { data.count &* 31 &+ width &* 7 &+ height }
        override func isEqual(_ object: Any?) -> Bool {
            guard let other = object as? FittedKey else { return false }
            return width == other.width && height == other.height && data == other.data
        }
    }
    nonisolated(unsafe) private static let fitted: NSCache<FittedKey, CGImage> = {
        let cache = NSCache<FittedKey, CGImage>()
        cache.totalCostLimit = 96 << 20
        return cache
    }()

    /// 縮小到畫面需要的尺寸；反覆預覽時不必每次重新解碼。畫面沒有明顯較小時為 nil。
    private static func fitted(_ data: Data, width: CGFloat, height: CGFloat, linear: Bool) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let columns = properties[kCGImagePropertyPixelWidth] as? Int, let rows = properties[kCGImagePropertyPixelHeight] as? Int else { return nil }
        let w = max(1, min(columns, Int(width.rounded()))), h = max(1, min(rows, Int(height.rounded())))
        guard Double(columns) > Double(w) * 1.25 || Double(rows) > Double(h) * 1.25 else { return nil }
        let key = FittedKey(data, w, h)
        if let image = fitted.object(forKey: key) { return image }
        guard let image = CGImageSourceCreateImageAtIndex(source, 0, nil), let small = PhotoRepairDetail.fitted(image, width: w, height: h, linear: linear) else { return nil }
        fitted.setObject(small, forKey: key, cost: small.bytesPerRow * small.height)
        return small
    }

    /// RAW 的「原圖」使用相機顯影，貼片保存的則是線性像素；取得兩者的對應關係，套用時一併換算。
    /// linear 與 display 為同一張照片的兩份顯影，方向與大小相同。舊紀錄的貼片不換算。
    public static func adapted(_ patches: [Self], linear: CIImage, display: CIImage, context: CIContext) -> [Self] {
        let extent = display.extent
        return patches.map { patch in
            guard patch.isDetailed, [patch.x, patch.y, patch.width, patch.height].allSatisfy(\.isFinite), patch.width > 0, patch.height > 0 else { return patch }
            var result = patch
            result.tone = PhotoRepairTone.measured(linear: linear, display: display,
                around: CGRect(x: patch.x * extent.width, y: patch.y * extent.height, width: patch.width * extent.width, height: patch.height * extent.height), context: context)
            return result
        }
    }

    public static func applying(_ patches: [Self], to source: CIImage, exactTransfer: Bool = false) -> CIImage {
        let extent = source.extent
        return patches.reduce(source) { image, patch in
            guard [patch.x, patch.y, patch.width, patch.height, patch.linearGain].allSatisfy(\.isFinite),
                  patch.width > 0, patch.height > 0, patch.linearGain > 0,
                  let replacement = (patch.isDetailed ? fitted(patch.imageData, width: patch.width * extent.width, height: patch.height * extent.height, linear: true) : nil).map({ CIImage(cgImage: $0) })
                    ?? (exactTransfer || patch.isDetailed ? patch.exactReplacement : nil) ?? CIImage(data: patch.imageData),
                  let mask = (patch.isDetailed ? fitted(patch.maskData, width: patch.width * extent.width, height: patch.height * extent.height, linear: false) : nil).map({ CIImage(cgImage: $0, options: [.colorSpace: NSNull()]) })
                    ?? CIImage(data: patch.maskData, options: [.colorSpace: NSNull()]) else { return image }
            let rect = CGRect(x: extent.minX + patch.x * extent.width, y: extent.minY + patch.y * extent.height,
                              width: patch.width * extent.width, height: patch.height * extent.height)
            func fit(_ value: CIImage) -> CIImage {
                let sx = rect.width / value.extent.width, sy = rect.height / value.extent.height
                return value.transformed(by: CGAffineTransform(a: sx, b: 0, c: 0, d: sy,
                    tx: rect.minX - value.extent.minX * sx, ty: rect.minY - value.extent.minY * sy)).cropped(to: rect)
            }
            let filled = patch.tone.map { tone in
                fit(replacement).applyingFilter("CIColorCubeWithColorSpace", parameters: [
                    "inputCubeDimension": PhotoRepairTone.cubeSize, "inputCubeData": tone.cube(gain: patch.linearGain), "inputColorSpace": CGColorSpace(name: CGColorSpace.sRGB)!])
            } ?? fit(replacement).applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: log2(patch.linearGain)])
            return filled.applyingFilter("CIBlendWithMask", parameters: [
                kCIInputBackgroundImageKey: image, kCIInputMaskImageKey: fit(mask)
            ]).cropped(to: extent)
        }
    }
}
