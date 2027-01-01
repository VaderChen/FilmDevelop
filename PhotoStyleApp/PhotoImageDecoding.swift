import Foundation
import AppKit
import CoreImage
import CoreVideo
import ImageIO
import UniformTypeIdentifiers
import PhotoStyleShared

enum PhotoRAWDecodePurpose: String {
    case complete, preview, completeWithPreview
}
struct PhotoRAWDecodeRequest {
    let data: Data
    let url: URL
    let lensCorrection: Bool
    let purpose: PhotoRAWDecodePurpose
    /// 0 沿用舊照片的外觀；1 讓軟體解碼補上機型曝光與通用色彩對照；2 再把線性顯影的中灰對齊原片。
    var rawRendering = 0
    var rendition = PhotoRAWRendition.all
    /// 僅供 .preview：系統解碼完成後只留下這些長邊的處理圖。
    var processingSizes: [CGFloat] = []
}
protocol PhotoRAWDecodeProvider {
    var route: String { get }
    func decode(_ request: PhotoRAWDecodeRequest) -> PhotoImage?
}
struct PhotoSystemRAWProvider: PhotoRAWDecodeProvider {
    let route = "mac-native-raw"
    func decode(_ request: PhotoRAWDecodeRequest) -> PhotoImage? {
        PhotoImageDecoder.decodeRAWImage(data: request.data, url: request.url, lensCorrection: request.lensCorrection, rawRendering: request.rawRendering, rendition: request.rendition,
                                         processingSizes: request.purpose == .preview ? request.processingSizes : [])
    }
}
struct PhotoSoftwareRAWProvider: PhotoRAWDecodeProvider {
    let route = "portable-libraw"
    func decode(_ request: PhotoRAWDecodeRequest) -> PhotoImage? {
        PhotoImageDecoder.decodeSoftwareRAWImage(data: request.data, purpose: request.purpose, rendering: request.rawRendering)
    }
}
extension PhotoBackendRouter {
    static func raw(_ backend: PhotoRAWBackend) -> any PhotoRAWDecodeProvider {
        switch backend {
        case .system: return PhotoSystemRAWProvider()
        case .software: return PhotoSoftwareRAWProvider()
        }
    }
    static func decodeRAW(data: Data, url: URL, backend: PhotoRAWBackend, lensCorrection: Bool, purpose: PhotoRAWDecodePurpose = .completeWithPreview, rendition: PhotoRAWRendition = .all, processingSizes: [CGFloat] = [], rawRendering: Int = 0) -> PhotoImage? {
        let request = PhotoRAWDecodeRequest(data: data, url: url, lensCorrection: lensCorrection, purpose: purpose, rawRendering: rawRendering, rendition: rendition, processingSizes: processingSizes)
        if let result = raw(backend).decode(request) { return result }
        let alternative: PhotoRAWBackend = backend == .system ? .software : .system
        guard var fallback = raw(alternative).decode(request) else { return nil }
        fallback.softwareRAWFallback = backend == .software
        return fallback
    }
    static func decode(data: Data, url: URL, backend: PhotoRAWBackend, lensCorrection: Bool, purpose: PhotoRAWDecodePurpose = .completeWithPreview, rendition: PhotoRAWRendition = .all, processingSizes: [CGFloat] = [], rawRendering: Int = 0, exactTransfer: Bool = false) -> PhotoImage? {
        PhotoImageDecoder.decode(data: data, url: url, backend: backend, lensCorrection: lensCorrection, purpose: purpose, rendition: rendition, processingSizes: processingSizes, rawRendering: rawRendering, exactTransfer: exactTransfer)
    }
}

/// 格式辨識、既有系統解碼及相容性處理集中於影像輸入層，不依賴 UI coordinator。
enum PhotoImageDecoder {
    // UTI 登錄受系統版本及其他 App 影響，已知 RAW 副檔名仍須走感光資料解碼。
    private static let rawExtensions = Set("3fr arw cr2 cr3 crw dng erf fff gpr iiq kdc mef mos mrw nef nrw orf pef raf raw rw2 rwl sr2 srf srw x3f".split(separator: " ").map(String.init))
    static func hasRAWExtension(_ url: URL) -> Bool {
        rawExtensions.contains(url.pathExtension.lowercased())
            || UTType(filenameExtension: url.pathExtension)?.conforms(to: .rawImage) == true
    }
    static func decode(data: Data, url: URL, backend: PhotoRAWBackend, lensCorrection: Bool, purpose: PhotoRAWDecodePurpose = .completeWithPreview, rendition: PhotoRAWRendition = .all, processingSizes: [CGFloat] = [], rawRendering: Int = 0, exactTransfer: Bool = false) -> PhotoImage? {
        let correctLens = lensCorrection
        let selectedBackend = backend
        let isRAWFile = hasRAWExtension(url)
        if let source = CGImageSourceCreateWithData(data as CFData, nil) {
            // Nikon NEF can be reported as public.tiff with a tiny embedded JPEG
            // at index zero. Decode camera RAW before accepting that raster image.
            if sourceContainsRAWData(source) || isRAWFile {
                return PhotoBackendRouter.decodeRAW(data: data, url: url, backend: selectedBackend, lensCorrection: correctLens, purpose: purpose, rendition: rendition, processingSizes: processingSizes, rawRendering: rawRendering)
            }
            if let image = decodeImageSource(source, exactTransfer: exactTransfer) {
                return image
            }
        }

        if let image = PhotoBackendRouter.decodeRAW(data: data, url: url, backend: selectedBackend, lensCorrection: correctLens, purpose: purpose, rendition: rendition, processingSizes: processingSizes, rawRendering: rawRendering) { return image }
        if isRAWFile { return nil }

        if let image = PhotoImage(data: data, exactTransfer: exactTransfer) {
            return image
        }

        // Decode only the coordinated snapshot: rereading the URL can display different bytes
        // from the content identifier and the copy persisted for the next launch.
        let ciImage = CIImage(data: data, options: [.applyOrientationProperty: true])
        guard let ciImage else { return nil }
        return PhotoImageRenderPrecision.renderedImage(
            from: ciImage,
            context: PhotoImageRenderPrecision.makeContext(),
            highPrecision: false,
            scale: 1
        )
    }

    static func decodeSoftwareRAWImage(data: Data, purpose: PhotoRAWDecodePurpose = .completeWithPreview, rendering: Int = 0) -> PhotoImage? {
        if purpose == .preview, let dimensions = PhotoSoftwareRAWDecoder.dimensions(data: data, rendering: rendering),
           var half = PhotoSoftwareRAWDecoder.decode(data: data, halfSize: true, rendering: rendering),
           let linear = half.cgImage, let display = half.cameraOriginal {
            // 與舊版 processingPreview 使用同一份 LibRaw 半尺寸感光解碼。
            half.softwareRAWPreview = (linear, display)
            half.decodedSourceSize = dimensions
            return half
        }
        guard var full = PhotoSoftwareRAWDecoder.decode(data: data, halfSize: false, rendering: rendering) else { return nil }
        if purpose != .complete {
            guard let half = PhotoSoftwareRAWDecoder.decode(data: data, halfSize: true, rendering: rendering),
                  let linear = half.cgImage, let display = half.cameraOriginal else { return nil }
            full.softwareRAWPreview = (linear, display)
        }
        return full
    }

    private static func sourceContainsRAWData(_ source: CGImageSource) -> Bool {
        guard let typeIdentifier = CGImageSourceGetType(source),
              let type = UTType(typeIdentifier as String) else {
            return false
        }
        return type.conforms(to: .rawImage)
    }

    static func decodeRAWImage(data: Data, url: URL, lensCorrection: Bool, rawRendering: Int = 0, rendition: PhotoRAWRendition = .all,
                               processingSizes: [CGFloat] = []) -> PhotoImage? {
        if !processingSizes.isEmpty {
            return decodeRAWPreviews(data: data, url: url, lensCorrection: lensCorrection, rawRendering: rawRendering, sizes: processingSizes, rendition: rendition)
        }
        // RAW 濾鏡及其 GPU 暫存約為成品的兩倍；每份顯影完成就釋放，不跨到下一份或後續階段。
        // 畫布讓 GPU 直接寫入成品記憶體，不必另留一份原尺寸貼圖再讀回。
        let canvas = PhotoRAWCanvas()
        func sceneLinear() -> (image: PhotoImage, extent: CGRect)? {
            releasingDecodeResources { decodeSceneLinear(data: data, url: url, lensCorrection: lensCorrection, rawRendering: rawRendering, context: $0, canvas: canvas) }
        }
        func cameraDisplay(_ extent: CGRect, canvas: PhotoRAWCanvas) -> PhotoImage? {
            releasingDecodeResources {
                decodeCameraDisplay(data: data, url: url, lensCorrection: lensCorrection, extent: extent, context: $0, canvas: canvas)
            }
        }
        switch rendition {
        case .sceneLinear:
            return sceneLinear()?.image
        case .all:
            guard let (linear, extent) = sceneLinear() else { return nil }
            var decoded = linear
            decoded.cameraOriginal = cameraDisplay(extent, canvas: PhotoRAWCanvas())?.cgImage
            return decoded
        case .cameraDisplay:
            if var decoded = releasingDecodeResources({
                decodeVisibleCameraDisplay(data: data, url: url, lensCorrection: lensCorrection, context: $0, canvas: canvas)
            })?.image {
                decoded.cameraOriginal = decoded.cgImage
                return decoded
            }
            // 線性顯影只用來確認感光資料有效；確認後就放開像素，讓相機顯影寫入同一塊記憶體。
            guard let extent = sceneLinear()?.extent else { return nil }
            guard var decoded = cameraDisplay(extent, canvas: canvas) else { return sceneLinear()?.image }
            decoded.cameraOriginal = decoded.cgImage
            decoded.rawDecoderBackend = .system
            return decoded
        }
    }

    /// 一般編輯只使用縮小後的處理圖。RAW 直接算入一塊共享記憶體，縮圖由 GPU 讀同一塊，
    /// 兩份顯影輪流使用：不回讀成影像再上傳，也不會同時存在兩張原尺寸像素。
    /// 只要求其中一份時，另一份由呼叫端稍後補上，照片可以提早約一次解碼的時間顯示。
    private static func decodeRAWPreviews(data: Data, url: URL, lensCorrection: Bool, rawRendering: Int, sizes: [CGFloat],
                                          rendition: PhotoRAWRendition) -> PhotoImage? {
        let canvas = PhotoRAWCanvas()
        func packaged(_ previews: [PhotoImage], extent: CGRect, rendition: PhotoRAWRendition) -> PhotoImage {
            var previews = previews
            for index in previews.indices {
                previews[index].rawDecoderBackend = .system
                previews[index].decodedRendition = rendition
            }
            var result = previews[0]
            result.decodedSourceSize = extent.integral.size
            result.decodedRendition = rendition
            result.processingPreviews = zip(sizes, previews).map { PhotoImage.ProcessingPreview(maxPixel: $0, image: $1) }
            return result
        }
        if rendition == .cameraDisplay, let display = releasingDecodeResources({
            decodeVisibleCameraDisplay(data: data, url: url, lensCorrection: lensCorrection, context: $0, canvas: canvas)
        }), var previews = canvas.previews(sizes: sizes, of: display.image) {
            for index in previews.indices { previews[index].cameraOriginal = previews[index].cgImage }
            return packaged(previews, extent: display.extent, rendition: .cameraDisplay)
        }
        // 先釋放 RAW 濾鏡的 GPU 暫存才縮圖；兩者重疊會讓開啟照片的峰值更高。
        func linear() -> (previews: [PhotoImage], extent: CGRect)? {
            releasingDecodeResources {
                decodeSceneLinear(data: data, url: url, lensCorrection: lensCorrection, rawRendering: rawRendering, context: $0, canvas: canvas)
            }.flatMap { scene in
                canvas.previews(sizes: sizes, of: scene.image).map { ($0, scene.extent) }
            }
        }
        guard let scene = linear() else { return nil }
        if rendition == .sceneLinear { return packaged(scene.previews, extent: scene.extent, rendition: .sceneLinear) }
        var previews = scene.previews
        let originals = releasingDecodeResources {
            decodeCameraDisplay(data: data, url: url, lensCorrection: lensCorrection, extent: scene.extent, context: $0, canvas: canvas)
        }.flatMap { canvas.previews(sizes: sizes, of: $0) }
        for index in previews.indices {
            previews[index].cameraOriginal = originals?[index].cgImage
        }
        return packaged(previews, extent: scene.extent, rendition: .all)
    }

    /// clearCaches 只把 RAW 解碼的 GPU 暫存標為可回收，約一秒後才歸還，會與後續階段疊加；
    /// 每份顯影使用自己的 context，結束時整批釋放。
    private static func releasingDecodeResources<T>(_ body: (CIContext) -> T) -> T {
        autoreleasepool { body(PhotoImageRenderPrecision.makeContext()) }
    }

    private static func decodeSceneLinear(data: Data, url: URL, lensCorrection: Bool, rawRendering: Int, context: CIContext, canvas: PhotoRAWCanvas? = nil)
        -> (image: PhotoImage, extent: CGRect)? {
        let identifierHint = UTType(filenameExtension: url.pathExtension)?.identifier
        let rawFilter = PhotoRAWDecoder.makeSceneLinearFilter(
            data: data,
            identifierHint: identifierHint,
            lensCorrectionEnabled: lensCorrection
        )
        // Malformed files can return nil metadata despite the SDK's nonnull annotation.
        // KVC keeps that Objective-C nil optional instead of trapping during Swift bridging.
        guard let rawFilter,
              rawFilter.value(forKey: "properties") is NSDictionary,
              var output = rawFilter.outputImage,
              output.extent.minX.isFinite,
              output.extent.minY.isFinite,
              output.extent.width.isFinite,
              output.extent.height.isFinite,
              !output.extent.isEmpty else {
            return nil
        }

        if rawRendering >= 2 {
            // 不用 filter.exposure：部分 DNG 會因此先截掉高光。
            output = output.applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: PhotoRAWDecoder.middleExposure(rawFilter)])
        }

        // Finish RAW decoding before any preview, statistics or development
        // branch resamples it. A deferred RAW provider can replay decoding
        // and return corrupt tiles when those branches request different scales.
        let gain = exp2(Double(rawFilter.baselineExposure) + PhotoRAWDecoder.middleExposure(rawFilter))
        let recover: PhotoRAWCanvas.Finish? = rawRendering >= 3 ? { PhotoSoftwareRAWDecoder.recoverHighlights(in: $0, data: data, gain: gain) } : nil
        guard var decoded = renderedRAW(output, context: context, highPrecision: true, canvas: canvas, finish: recover) else { return nil }
        // CIRAWFilter can succeed yet return only near-zero pixels for a NEF.
        // Require contradictory, visible camera-JPEG content before replacing
        // a dark RAW: real black frames and ordinary underexposure stay RAW.
        if Self.rawBitmapIsCollapsed(decoded),
           let bitmap = PhotoRAWThumbnail.make(from: data, maxPixel: Int(max(output.extent.width, output.extent.height))),
           bitmap.width >= 1024, bitmap.height >= 1024 {
            // 內嵌 JPEG 只能用於列表／載入提示；不可冒充 RAW 編輯來源。
            if Self.rawPreviewHasVisibleContent(PhotoImage(cgImage: bitmap)) { return nil }
        }
        decoded.rawDecoderBackend = .system
        return (decoded, output.extent)
    }

    /// 相機顯影有可見內容，就足以證明感光資料有效，不必另外算一次線性顯影來檢查。
    /// 近乎全黑時回傳 nil，由呼叫端走完整檢查，分辨真正的黑畫面與解碼失敗。
    private static func decodeVisibleCameraDisplay(data: Data, url: URL, lensCorrection: Bool, context: CIContext,
                                                   canvas: PhotoRAWCanvas) -> (image: PhotoImage, extent: CGRect)? {
        guard let filter = PhotoRAWDecoder.makeCameraFilter(data: data, identifierHint: UTType(filenameExtension: url.pathExtension)?.identifier,
                                                            lensCorrectionEnabled: lensCorrection),
              filter.value(forKey: "properties") is NSDictionary,
              let output = filter.outputImage, !output.extent.isInfinite, !output.extent.isEmpty,
              var decoded = renderedRAW(output, context: context, highPrecision: false, canvas: canvas),
              rawPreviewHasVisibleContent(decoded) else { return nil }
        decoded.rawDecoderBackend = .system
        return (decoded, output.extent)
    }

    /// 另存預設 RAW 顯影，保留每張照片的基準曝光、色調增強與白平衡。
    /// 不使用內嵌 JPEG 代替 RAW，也不把顯示曲線灌入底片的線性輸入。
    private static func decodeCameraDisplay(data: Data, url: URL, lensCorrection: Bool, extent: CGRect,
                                            context: CIContext, canvas: PhotoRAWCanvas? = nil) -> PhotoImage? {
        let identifierHint = UTType(filenameExtension: url.pathExtension)?.identifier
        let cameraFilter = CIRAWFilter(imageData: data, identifierHint: identifierHint)
        if let cameraFilter, cameraFilter.isLensCorrectionSupported {
            cameraFilter.isLensCorrectionEnabled = lensCorrection
        }
        guard let cameraFilter,
              let cameraOutput = cameraFilter.outputImage,
              cameraOutput.extent == extent else { return nil }
        return renderedRAW(cameraOutput, context: context, highPrecision: false, canvas: canvas)
    }

    /// 一律存成線性 extended sRGB。FP32 保留負值與高光，廣色域相機的顏色不會被裁切；
    /// 後續階段的運算本來就在這個色彩空間，不必每個階段換算一次。
    private static func renderedRAW(_ output: CIImage, context: CIContext, highPrecision: Bool, canvas: PhotoRAWCanvas?,
                                    finish: PhotoRAWCanvas.Finish? = nil) -> PhotoImage? {
        let colorSpace = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
        if let pixels = canvas?.render(output, colorSpace: colorSpace, finish: finish) {
            var result = PhotoImage(cgImage: pixels.cgImage, requiresRAWDisplayMapping: highPrecision)
            result.sharedPixels = pixels
            return result
        }
        let rendered = PhotoImageRenderPrecision.renderedImage(from: output, context: context, highPrecision: highPrecision,
                                                               colorSpace: colorSpace, scale: 1, deferred: false)
        guard let finish, let rendered else { return rendered }
        return rewritten(rendered, by: finish)
    }

    /// 沒有共用記憶體的大圖：複製一份像素再修改。
    private static func rewritten(_ image: PhotoImage, by finish: PhotoRAWCanvas.Finish) -> PhotoImage {
        guard let bitmap = image.cgImage, bitmap.bitsPerComponent == 32, bitmap.bitsPerPixel == 128, bitmap.bitmapInfo.contains(.floatComponents),
              let space = bitmap.colorSpace, var pixels = bitmap.dataProvider?.data as Data?, pixels.count >= bitmap.bytesPerRow * bitmap.height else { return image }
        let changed = pixels.withUnsafeMutableBytes { finish(.init(base: $0.baseAddress!, width: bitmap.width, height: bitmap.height, rowBytes: bitmap.bytesPerRow)) }
        guard changed, let provider = CGDataProvider(data: pixels as CFData),
              let result = CGImage(width: bitmap.width, height: bitmap.height, bitsPerComponent: 32, bitsPerPixel: 128, bytesPerRow: bitmap.bytesPerRow,
                                   space: space, bitmapInfo: bitmap.bitmapInfo, provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return image }
        return PhotoImage(cgImage: result, requiresRAWDisplayMapping: image.requiresRAWDisplayMapping)
    }

    /// Inspect stable FP32 storage directly: no second RAW decode, resampling or GPU allocation.
    private static func rawBitmapSampleRange(_ image: PhotoImage) -> (Float, Float)? {
        guard let bitmap = image.cgImage, bitmap.bitsPerComponent == 32,
              bitmap.bitsPerPixel == 128, bitmap.bitmapInfo.contains(.floatComponents),
              let data = bitmap.dataProvider?.data, let bytes = CFDataGetBytePtr(data),
              bitmap.bytesPerRow >= bitmap.width * 16,
              CFDataGetLength(data) / bitmap.bytesPerRow >= bitmap.height else { return nil }
        var minimum = Float.infinity, maximum = -Float.infinity
        for y in stride(from: 0, to: bitmap.height, by: max(1, bitmap.height / 64)) {
            let row = UnsafeRawPointer(bytes.advanced(by: y * bitmap.bytesPerRow)).assumingMemoryBound(to: Float.self)
            for x in stride(from: 0, to: bitmap.width, by: max(1, bitmap.width / 64)) {
                for channel in 0..<3 {
                    let value = row[x * 4 + channel]
                    guard value.isFinite else { return nil }
                    minimum = min(minimum, value); maximum = max(maximum, value)
                }
            }
        }
        return (minimum, maximum)
    }

    static func rawBitmapIsCollapsed(_ image: PhotoImage) -> Bool {
        guard let (minimum, maximum) = rawBitmapSampleRange(image) else { return false }
        return abs(minimum) < 1e-7 && abs(maximum) < 1e-7
    }

    static func rawPreviewHasVisibleContent(_ image: PhotoImage) -> Bool {
        guard let (minimum, maximum) = rawBitmapSampleRange(image) else { return false }
        return maximum > 0.05 && maximum - minimum > 0.02
    }

    static func decodeImageSource(_ source: CGImageSource, exactTransfer: Bool = false) -> PhotoImage? {
        guard CGImageSourceGetCount(source) > 0,
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldAllowFloat: true] as CFDictionary) else {
            return nil
        }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let rawOrientation = properties?[kCGImagePropertyOrientation] as? UInt32
        let orientation = rawOrientation
            .flatMap(CGImagePropertyOrientation.init(rawValue:)) ?? .up
        return PhotoImage(cgImage: cgImage, scale: 1, orientation: orientation, exactTransfer: exactTransfer)
    }
}

/// 一張 RAW 的原尺寸 FP32 共享記憶體。render 回傳的影像只是同一塊記憶體的唯讀檢視，
/// 下一次 render 會覆寫內容；要保留的像素須先由 previews 複製出去。
final class PhotoRAWCanvas {
    private var pixels: PhotoSharedPixels?
    struct Pixels { let base: UnsafeMutableRawPointer, width: Int, height: Int, rowBytes: Int }
    /// 算圖完成、交出唯讀檢視之前直接改寫像素；回傳是否有修改。
    typealias Finish = (Pixels) -> Bool

    /// 建立失敗時回傳 nil，由呼叫端改用一般解碼。
    func render(_ image: CIImage, colorSpace: CGColorSpace, finish: Finish? = nil) -> PhotoSharedPixels? {
        let extent = image.extent
        guard extent == extent.integral, !extent.isEmpty, !extent.isInfinite,
              max(extent.width, extent.height) <= CGFloat(PhotoSharedPixels.maximumEdge) else { return nil }
        let width = Int(extent.width), height = Int(extent.height)
        var reusable = pixels?.buffer
        pixels = nil
        if reusable.map({ CVPixelBufferGetWidth($0) != width || CVPixelBufferGetHeight($0) != height }) ?? true {
            reusable = nil
            CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_128RGBAFloat,
                                PhotoSharedPixels.attributes(width: width, height: height) as CFDictionary, &reusable)
        }
        guard let buffer = reusable else { return nil }
        let destination = CIRenderDestination(pixelBuffer: buffer)
        destination.colorSpace = colorSpace
        destination.alphaMode = .premultiplied
        // 分上下兩半，RAW 濾鏡的 GPU 暫存約少兩成。再分細會更省，但系統解碼器會改走
        // 小範圍路徑，少數像素與整張解碼不同（實測 NEF 三帶以上）。
        // 兩半各用一個 context：第一半的暫存隨 context 歸還，不與第二半疊加。
        let half = (height + 1) / 2
        for y in stride(from: 0, to: height, by: half) {
            let rows = CGRect(x: extent.minX, y: extent.minY + CGFloat(y), width: extent.width, height: CGFloat(min(half, height - y)))
            let finished = autoreleasepool {
                (try? PhotoImageRenderPrecision.makeContext()
                    .startTask(toRender: image, from: rows, to: destination, at: CGPoint(x: 0, y: y)).waitUntilCompleted()) != nil
            }
            guard finished else { return nil }
        }
        if let finish, CVPixelBufferLockBaseAddress(buffer, []) == kCVReturnSuccess {
            if let base = CVPixelBufferGetBaseAddress(buffer) {
                _ = finish(.init(base: base, width: width, height: height, rowBytes: CVPixelBufferGetBytesPerRow(buffer)))
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
        }
        pixels = PhotoSharedPixels(buffer: buffer, colorSpace: colorSpace)
        return pixels
    }

    /// 各尺寸的獨立副本；影像不是這塊記憶體的檢視時沿用一般縮圖。
    /// 任一尺寸縮圖失敗就回傳 nil：退回來源等於交出稍後會被覆寫的記憶體。
    func previews(sizes: [CGFloat], of image: PhotoImage) -> [PhotoImage]? {
        guard let pixels, let cgImage = image.cgImage, pixels.isFor(cgImage) else {
            return autoreleasepool { sizes.map { image.resizedForWebPreview(maxPixel: $0) } }
        }
        let shared = CIImage(cvPixelBuffer: pixels.buffer, options: [.colorSpace: pixels.colorSpace])
        // 較小的一份由剛縮好的較大一份取樣，不必再讀一次原尺寸。
        var results: [PhotoImage] = []
        for size in sizes {
            results.append(autoreleasepool {
                if let larger = results.last, max(larger.size.width, larger.size.height) >= size * 1.5, larger.cgImage !== cgImage {
                    return larger.resizedForWebPreview(maxPixel: size)
                }
                return image.resizedForWebPreview(maxPixel: size, reading: shared)
            })
        }
        return results.contains { $0.cgImage === cgImage } ? nil : results
    }
}
