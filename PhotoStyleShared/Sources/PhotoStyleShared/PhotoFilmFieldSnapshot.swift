import CoreImage
import Foundation

/// Materialize bounded numerical fields once before a downstream branch or tile
/// samples them again. Alpha may carry simulation data rather than opacity:
/// retain FP32 channels without premultiplication or a display colour transform.
enum PhotoFilmFieldSnapshot {
    /// 由大圖縮成小場時傳入 tileEdge：逐塊算圖只上傳該塊需要的來源範圍，
    /// 不會一次把整張原尺寸影像放進 GPU。成品與整張算圖共用同一個 FP32 緩衝區。
    static func resolve(_ image: CIImage, context: CIContext?, tileEdge: Int? = nil) -> CIImage {
        guard let context else { return image }
        let bounds = image.extent.integral
        guard !bounds.isEmpty, !bounds.isInfinite,
              bounds.width <= 4096, bounds.height <= 4096 else { return image }
        let rowBytes = Int(bounds.width) * 16
        var pixels = Data(count: rowBytes * Int(bounds.height))
        pixels.withUnsafeMutableBytes { bytes in
            let width = Int(bounds.width), height = Int(bounds.height)
            let edge = max(1, tileEdge ?? max(width, height))
            for y in stride(from: 0, to: height, by: edge) {
                for x in stride(from: 0, to: width, by: edge) {
                    let w = min(edge, width - x), h = min(edge, height - y)
                    autoreleasepool {
                        context.render(image, toBitmap: bytes.baseAddress!.advanced(by: y * rowBytes + x * 16), rowBytes: rowBytes,
                            bounds: CGRect(x: bounds.minX + CGFloat(x), y: bounds.maxY - CGFloat(y + h), width: CGFloat(w), height: CGFloat(h)),
                            format: .RGBAf, colorSpace: nil)
                    }
                }
            }
        }
        return CIImage(bitmapData: pixels, bytesPerRow: rowBytes, size: bounds.size,
                       format: .RGBAf, colorSpace: nil)
            .transformed(by: .init(translationX: bounds.minX, y: bounds.minY))
            .cropped(to: image.extent)
    }
}
