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
        PhotoImageDecoder.decodeRAWImage(data: request.data, url: request.url, lensCorrection: request.lensCorrection, rendition: request.rendition,
                                         processingSizes: request.purpose == .preview ? request.processingSizes : [])
    }
}
struct PhotoSoftwareRAWProvider: PhotoRAWDecodeProvider {
    let route = "portable-libraw"
    func decode(_ request: PhotoRAWDecodeRequest) -> PhotoImage? {
        PhotoImageDecoder.decodeSoftwareRAWImage(data: request.data, purpose: request.purpose)
    }
}
extension PhotoBackendRouter {
    static func raw(_ backend: PhotoRAWBackend) -> any PhotoRAWDecodeProvider {
        switch backend {
        case .system: return PhotoSystemRAWProvider()
        case .software: return PhotoSoftwareRAWProvider()
        }
    }
    static func decodeRAW(data: Data, url: URL, backend: PhotoRAWBackend, lensCorrection: Bool, purpose: PhotoRAWDecodePurpose = .completeWithPreview, rendition: PhotoRAWRendition = .all, processingSizes: [CGFloat] = []) -> PhotoImage? {
        let request = PhotoRAWDecodeRequest(data: data, url: url, lensCorrection: lensCorrection, purpose: purpose, rendition: rendition, processingSizes: processingSizes)
        if let result = raw(backend).decode(request) { return result }
        let alternative: PhotoRAWBackend = backend == .system ? .software : .system
        guard var fallback = raw(alternative).decode(request) else { return nil }
        fallback.softwareRAWFallback = backend == .software
        return fallback
    }
    static func decode(data: Data, url: URL, backend: PhotoRAWBackend, lensCorrection: Bool, purpose: PhotoRAWDecodePurpose = .completeWithPreview, rendition: PhotoRAWRendition = .all, processingSizes: [CGFloat] = []) -> PhotoImage? {
        PhotoImageDecoder.decode(data: data, url: url, backend: backend, lensCorrection: lensCorrection, purpose: purpose, rendition: rendition, processingSizes: processingSizes)
    }
}

/// 格式辨識、既有系統解碼及相容性處理集中於影像輸入層，不依賴 UI coordinator。
enum PhotoImageDecoder {
    // UTI 登錄受系統版本及其他 App 影響，已知 RAW 副檔名仍須走感光資料解碼。
    private static let rawExtensions = Set("3fr arw cr2 cr3 crw dng erf fff gpr iiq kdc mef mos mrw nef nrw orf pef raf raw rw2 rwl sr2 srf srw x3f".split(separator: " ").map(String.init))
    static func decode(data: Data, url: URL, backend: PhotoRAWBackend, lensCorrection: Bool, purpose: PhotoRAWDecodePurpose = .completeWithPreview, rendition: PhotoRAWRendition = .all, processingSizes: [CGFloat] = []) -> PhotoImage? {
        let correctLens = lensCorrection
        let selectedBackend = backend
        let isRAWFile = rawExtensions.contains(url.pathExtension.lowercased())
            || UTType(filenameExtension: url.pathExtension)?.conforms(to: .rawImage) == true
        if let source = CGImageSourceCreateWithData(data as CFData, nil) {
            // Nikon NEF can be reported as public.tiff with a tiny embedded JPEG
            // at index zero. Decode camera RAW before accepting that raster image.
            if sourceContainsRAWData(source) || isRAWFile {
                return PhotoBackendRouter.decodeRAW(data: data, url: url, backend: selectedBackend, lensCorrection: correctLens, purpose: purpose, rendition: rendition, processingSizes: processingSizes)
            }
            if let image = decodeImageSource(source) {
                return image
            }
        }

        if let image = PhotoBackendRouter.decodeRAW(data: data, url: url, backend: selectedBackend, lensCorrection: correctLens, purpose: purpose, rendition: rendition, processingSizes: processingSizes) { return image }
        if isRAWFile { return nil }

        if let image = PhotoImage(data: data) {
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

    static func decodeSoftwareRAWImage(data: Data, purpose: PhotoRAWDecodePurpose = .completeWithPreview) -> PhotoImage? {
        if purpose == .preview, let dimensions = PhotoSoftwareRAWDecoder.dimensions(data: data),
           var half = PhotoSoftwareRAWDecoder.decode(data: data, halfSize: true),
           let linear = half.cgImage, let display = half.cameraOriginal {
            // 與舊版 processingPreview 使用同一份 LibRaw 半尺寸感光解碼。
            half.softwareRAWPreview = (linear, display)
            half.decodedSourceSize = dimensions
            return half
        }
        guard var full = PhotoSoftwareRAWDecoder.decode(data: data, halfSize: false) else { return nil }
        if purpose != .complete {
            guard let half = PhotoSoftwareRAWDecoder.decode(data: data, halfSize: true),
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

    static func decodeRAWImage(data: Data, url: URL, lensCorrection: Bool, rendition: PhotoRAWRendition = .all,
                               processingSizes: [CGFloat] = []) -> PhotoImage? {
        if !processingSizes.isEmpty {
            return decodeRAWPreviews(data: data, url: url, lensCorrection: lensCorrection, sizes: processingSizes)
        }
        // RAW 濾鏡及其 GPU 暫存約為成品的兩倍；每份顯影完成就釋放，不跨到下一份或後續階段。
        func sceneLinear() -> (image: PhotoImage, extent: CGRect, colorSpaceName: CFString)? {
            releasingDecodeResources { decodeSceneLinear(data: data, url: url, lensCorrection: lensCorrection, context: $0) }
        }
        guard let (linear, extent, colorSpaceName) = sceneLinear() else { return nil }
        guard rendition != .sceneLinear else { return linear }
        var decoded = linear
        decoded.cameraOriginal = releasingDecodeResources {
            decodeCameraDisplay(data: data, url: url, lensCorrection: lensCorrection, extent: extent,
                                colorSpaceName: colorSpaceName, context: $0)
        }
        return decoded.keeping(rendition)
    }

    /// 一般編輯只使用縮小後的處理圖。RAW 直接算入一塊共享記憶體，縮圖由 GPU 讀同一塊，
    /// 兩份顯影輪流使用：不回讀成影像再上傳，也不會同時存在兩張原尺寸像素。
    private static func decodeRAWPreviews(data: Data, url: URL, lensCorrection: Bool, sizes: [CGFloat]) -> PhotoImage? {
        let canvas = PhotoRAWCanvas()
        // 先釋放 RAW 濾鏡的 GPU 暫存才縮圖；兩者重疊會讓開啟照片的峰值更高。
        func linear() -> (previews: [PhotoImage], extent: CGRect, colorSpaceName: CFString)? {
            releasingDecodeResources {
                decodeSceneLinear(data: data, url: url, lensCorrection: lensCorrection, context: $0, canvas: canvas)
            }.flatMap { scene in
                canvas.previews(sizes: sizes, of: scene.image).map { ($0, scene.extent, scene.colorSpaceName) }
            }
        }
        guard let scene = linear() else { return nil }
        var previews = scene.previews
        let originals = releasingDecodeResources {
            decodeCameraDisplay(data: data, url: url, lensCorrection: lensCorrection, extent: scene.extent,
                                colorSpaceName: scene.colorSpaceName, context: $0, canvas: canvas)
        }.flatMap { canvas.previews(sizes: sizes, of: PhotoImage(cgImage: $0)) }
        for index in previews.indices {
            previews[index].cameraOriginal = originals?[index].cgImage
            previews[index].rawDecoderBackend = .system
        }
        var result = previews[0]
        result.decodedSourceSize = scene.extent.integral.size
        result.processingPreviews = zip(sizes, previews).map { PhotoImage.ProcessingPreview(maxPixel: $0, image: $1) }
        return result
    }

    /// clearCaches 只把 RAW 解碼的 GPU 暫存標為可回收，約一秒後才歸還，會與後續階段疊加；
    /// 每份顯影使用自己的 context，結束時整批釋放。
    private static func releasingDecodeResources<T>(_ body: (CIContext) -> T) -> T {
        autoreleasepool { body(PhotoImageRenderPrecision.makeContext()) }
    }

    private static func decodeSceneLinear(data: Data, url: URL, lensCorrection: Bool, context: CIContext, canvas: PhotoRAWCanvas? = nil)
        -> (image: PhotoImage, extent: CGRect, colorSpaceName: CFString)? {
        let identifierHint = UTType(filenameExtension: url.pathExtension)?.identifier
        let rawFilter = PhotoRAWDecoder.makeSceneLinearFilter(
            data: data,
            identifierHint: identifierHint,
            lensCorrectionEnabled: lensCorrection
        )
        // Malformed files can return nil metadata despite the SDK's nonnull annotation.
        // KVC keeps that Objective-C nil optional instead of trapping during Swift bridging.
        guard let rawFilter,
              let rawProperties = rawFilter.value(forKey: "properties") as? NSDictionary,
              let output = rawFilter.outputImage,
              output.extent.minX.isFinite,
              output.extent.minY.isFinite,
              output.extent.width.isFinite,
              output.extent.height.isFinite,
              !output.extent.isEmpty else {
            return nil
        }

        let properties = rawProperties
        let profileName = properties[kCGImagePropertyProfileName] as? String
        let colorSpaceName = profileName?.localizedCaseInsensitiveContains("P3") == true
            ? CGColorSpace.extendedLinearDisplayP3
            : CGColorSpace.extendedLinearSRGB
        // Finish RAW decoding before any preview, statistics or development
        // branch resamples it. A deferred RAW provider can replay decoding
        // and return corrupt tiles when those branches request different scales.
        guard var decoded = renderedRAW(output, context: context, highPrecision: true,
                                        colorSpace: CGColorSpace(name: colorSpaceName)!, canvas: canvas) else { return nil }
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
        return (decoded, output.extent, colorSpaceName)
    }

    /// 另存預設 RAW 顯影，保留每張照片的基準曝光、色調增強與白平衡。
    /// 不使用內嵌 JPEG 代替 RAW，也不把顯示曲線灌入底片的線性輸入。
    private static func decodeCameraDisplay(data: Data, url: URL, lensCorrection: Bool, extent: CGRect,
                                            colorSpaceName: CFString, context: CIContext, canvas: PhotoRAWCanvas? = nil) -> CGImage? {
        let identifierHint = UTType(filenameExtension: url.pathExtension)?.identifier
        let cameraFilter = CIRAWFilter(imageData: data, identifierHint: identifierHint)
        if let cameraFilter, cameraFilter.isLensCorrectionSupported {
            cameraFilter.isLensCorrectionEnabled = lensCorrection
        }
        guard let cameraFilter,
              let cameraOutput = cameraFilter.outputImage,
              cameraOutput.extent == extent else { return nil }
        return renderedRAW(cameraOutput, context: context, highPrecision: false,
                           colorSpace: CGColorSpace(name: colorSpaceName)!, canvas: canvas)?.cgImage
    }

    private static func renderedRAW(_ output: CIImage, context: CIContext, highPrecision: Bool,
                                    colorSpace: CGColorSpace, canvas: PhotoRAWCanvas?) -> PhotoImage? {
        if let bitmap = canvas?.render(output, context: context, colorSpace: colorSpace) {
            return PhotoImage(cgImage: bitmap, requiresRAWDisplayMapping: highPrecision)
        }
        return PhotoImageRenderPrecision.renderedImage(from: output, context: context, highPrecision: highPrecision,
                                                       colorSpace: colorSpace, scale: 1, deferred: false)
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

    static func decodeImageSource(_ source: CGImageSource) -> PhotoImage? {
        guard CGImageSourceGetCount(source) > 0,
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldAllowFloat: true] as CFDictionary) else {
            return nil
        }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let rawOrientation = properties?[kCGImagePropertyOrientation] as? UInt32
        let orientation = rawOrientation
            .flatMap(CGImagePropertyOrientation.init(rawValue:)) ?? .up
        return PhotoImage(cgImage: cgImage, scale: 1, orientation: orientation)
    }
}

/// 一張 RAW 的原尺寸 FP32 共享記憶體。render 回傳的影像只是同一塊記憶體的唯讀檢視，
/// 下一次 render 會覆寫內容；要保留的像素須先由 previews 複製出去。
final class PhotoRAWCanvas {
    private var buffer: CVPixelBuffer?
    private var view: CGImage?

    /// 建立失敗時回傳 nil，由呼叫端改用一般解碼。
    func render(_ image: CIImage, context: CIContext, colorSpace: CGColorSpace) -> CGImage? {
        let extent = image.extent
        guard extent == extent.integral, !extent.isEmpty, !extent.isInfinite else { return nil }
        let width = Int(extent.width), height = Int(extent.height)
        view = nil
        if buffer.map({ CVPixelBufferGetWidth($0) != width || CVPixelBufferGetHeight($0) != height }) ?? true {
            buffer = nil
            CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_128RGBAFloat, [
                kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary, kCVPixelBufferMetalCompatibilityKey: true
            ] as CFDictionary, &buffer)
        }
        guard let buffer else { return nil }
        let destination = CIRenderDestination(pixelBuffer: buffer)
        destination.colorSpace = colorSpace
        destination.alphaMode = .premultiplied
        // 分上下兩半，RAW 濾鏡的 GPU 暫存約少兩成。再分細會更省，但系統解碼器會改走
        // 小範圍路徑，少數像素與整張解碼不同（實測 NEF 三帶以上）。
        let half = (height + 1) / 2
        for y in stride(from: 0, to: height, by: half) {
            let rows = CGRect(x: extent.minX, y: extent.minY + CGFloat(y), width: extent.width, height: CGFloat(min(half, height - y)))
            let finished = autoreleasepool {
                (try? context.startTask(toRender: image, from: rows, to: destination, at: CGPoint(x: 0, y: y)).waitUntilCompleted()) != nil
            }
            guard finished else { return nil }
        }
        // 檢視存在期間保持唯讀鎖定；最後一位使用者放開後才解除並允許覆寫。
        guard CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess else { return nil }
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        guard let base = CVPixelBufferGetBaseAddress(buffer),
              let provider = CGDataProvider(dataInfo: Unmanaged.passRetained(buffer).toOpaque(), data: base, size: rowBytes * height,
                                            releaseData: { info, _, _ in
                                                let buffer = Unmanaged<CVPixelBuffer>.fromOpaque(info!).takeRetainedValue()
                                                CVPixelBufferUnlockBaseAddress(buffer, .readOnly)
                                            }) else {
            CVPixelBufferUnlockBaseAddress(buffer, .readOnly)
            return nil
        }
        view = CGImage(width: width, height: height, bitsPerComponent: 32, bitsPerPixel: 128, bytesPerRow: rowBytes, space: colorSpace,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue
                           | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        return view
    }

    /// 各尺寸的獨立副本；影像不是這塊記憶體的檢視時沿用一般縮圖。
    /// 任一尺寸縮圖失敗就回傳 nil：退回來源等於交出稍後會被覆寫的記憶體。
    func previews(sizes: [CGFloat], of image: PhotoImage) -> [PhotoImage]? {
        guard let buffer, let view, image.cgImage === view, let colorSpace = view.colorSpace else {
            return autoreleasepool { sizes.map { image.resizedForWebPreview(maxPixel: $0) } }
        }
        let shared = CIImage(cvPixelBuffer: buffer, options: [.colorSpace: colorSpace])
        let results = autoreleasepool { sizes.map { image.resizedForWebPreview(maxPixel: $0, reading: shared) } }
        return results.contains { $0.cgImage === view } ? nil : results
    }
}
