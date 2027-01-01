import AppKit
import PhotoStyleShared
import CoreImage
import ImageIO
import Metal
import UniformTypeIdentifiers

enum PhotoRAWBackend: String {
    case system, software
    static let defaultsKey = "rawDecoderBackend.v1"
    static func preference(defaults: UserDefaults = .standard) -> Self {
        defaults.string(forKey: defaultsKey).flatMap(Self.init(rawValue:)) ?? .system
    }
}

/// 系統 RAW 的兩份顯影各為整張 Float32；匯出只需要一份時不必同時解出、保留另一份。
enum PhotoRAWRendition {
    case all, sceneLinear, cameraDisplay
}

enum PhotoExportColorSpace: String, CaseIterable {
    case sRGB, adobeRGB, displayP3
    var cgColorSpace: CGColorSpace {
        CGColorSpace(name: self == .adobeRGB ? CGColorSpace.adobeRGB1998 : (self == .displayP3 ? CGColorSpace.displayP3 : CGColorSpace.sRGB))!
    }
}

enum PhotoExportFormat: String, CaseIterable {
    case jpeg, png, webp, tiff

    var supportedBitDepths: [Int] { self == .png || self == .tiff ? [8, 16] : [8] }
    var defaultBitDepth: Int { self == .tiff ? 16 : 8 }
    var displayName: String { rawValue.uppercased() }
    var fileExtensions: [String] {
        switch self {
        case .jpeg: return ["jpg", "jpeg"]
        case .png: return ["png"]
        case .webp: return ["webp"]
        case .tiff: return ["tif", "tiff"]
        }
    }
    var contentType: UTType {
        switch self {
        case .jpeg: return .jpeg
        case .png: return .png
        case .webp: return .webP
        case .tiff: return .tiff
        }
    }
}

/// A photo is measured in pixels, independent of a window's Retina backing scale.
/// Decode EXIF orientation once so previews, crops and exports share coordinates.
struct PhotoImage: Sendable {
    static let previewMaxPixel: CGFloat = 1024
    let cgImage: CGImage?
    /// Scene-referred RAW needs display mapping once. Storage depth is independent.
    let requiresRAWDisplayMapping: Bool
    /// The sensor decoder failed; editing/export uses the camera JPEG instead.
    let usesEmbeddedRAWPreview: Bool
    /// 相同 RAW 的解碼器預設顯影；與供底片運算的線性像素分開保存。
    var cameraOriginal: CGImage?
    var rawDecoderBackend: PhotoRAWBackend?
    /// 偏好軟體解析但此檔案須改用系統解析。
    var softwareRAWFallback = false
    var softwareRAWPreview: (linear: CGImage, display: CGImage)?
    /// cgImage 為共用記憶體的檢視時，供 GPU 直接讀取同一份像素。
    var sharedPixels: PhotoSharedPixels?
    /// 預覽可只解碼半尺寸感光資料；編輯座標與輸出規格仍使用完整尺寸。
    var decodedSourceSize: CGSize?
    /// 互動預覽固定使用的長邊：拖曳中與放開後各一份。
    static let processingSizes: [CGFloat] = [2048, previewMaxPixel]
    /// 預覽可先只解出眼前要用的顯影；不是 .all 時由呼叫端在需要前補上另一份。
    var decodedRendition = PhotoRAWRendition.all
    /// 解碼時已逐份縮好的處理圖；有值時本身不再帶有原尺寸像素。
    var processingPreviews: [ProcessingPreview] = []
    struct ProcessingPreview: Sendable {
        let maxPixel: CGFloat
        let image: PhotoImage
    }

    func processingPreview(maxPixel: CGFloat) -> PhotoImage {
        if let prepared = processingPreviews.first(where: { $0.maxPixel == maxPixel }) { return prepared.image }
        guard let preview = softwareRAWPreview else { return resizedForWebPreview(maxPixel: maxPixel) }
        var result = PhotoImage(cgImage: preview.linear)
        result.cameraOriginal = preview.display
        // 靜止預覽沿用半尺寸解碼；拖曳用的小圖須真正縮小，否則每一格都以半尺寸運算。
        if maxPixel <= Self.previewMaxPixel { result = result.resizedForWebPreview(maxPixel: maxPixel) }
        result.rawDecoderBackend = .software
        return result
    }
    func editingWebPreview() -> PhotoImage {
        let input = softwareRAWPreview == nil ? self : processingPreview(maxPixel: Self.previewMaxPixel)
        return input.resizedForWebPreview(maxPixel: Self.previewMaxPixel)
    }

    var originalRendering: PhotoImage {
        guard let cameraOriginal else { return self }
        var result = PhotoImage(cgImage: cameraOriginal)
        if let sharedPixels, sharedPixels.isFor(cameraOriginal) { result.sharedPixels = sharedPixels }
        return result
    }
    /// 只留下後續會用到的顯影；沒有相機顯影時一律保留線性像素。
    func keeping(_ rendition: PhotoRAWRendition) -> PhotoImage {
        var result = self
        switch rendition {
        case .all: return self
        case .sceneLinear: result.cameraOriginal = nil
        case .cameraDisplay:
            guard cameraOriginal != nil else { return self }
            // 線性解碼已完成有效性檢查；原片只使用相機顯影，其後不再持有線性像素。
            result = originalRendering
            result.cameraOriginal = result.cgImage
            result.rawDecoderBackend = rawDecoderBackend
            result.softwareRAWFallback = softwareRAWFallback
            result.decodedSourceSize = decodedSourceSize
        }
        return result
    }
    var scale: CGFloat { 1 }
    var imageOrientation: CGImagePropertyOrientation { .up }
    var size: CGSize {
        CGSize(width: cgImage?.width ?? 0, height: cgImage?.height ?? 0)
    }

    private static let context = PhotoImageRenderPrecision.makeContext()

    init(cgImage: CGImage, scale: CGFloat = 1, orientation: CGImagePropertyOrientation = .up,
         requiresRAWDisplayMapping: Bool = false, usesEmbeddedRAWPreview: Bool = false, exactTransfer: Bool = false) {
        self.requiresRAWDisplayMapping = requiresRAWDisplayMapping
        self.usesEmbeddedRAWPreview = usesEmbeddedRAWPreview
        // Materialize integer/decoder-backed images into a stable FP32 bitmap.
        // This also avoids Core Image's direct JPEG-provider → RGBAf conversion,
        // which can produce invalid samples on macOS for some decoded layouts.
        // 早先儲存的照片沿用系統轉換；新版計算的 8 位元圖檔改用精確對照表。
        let exact = exactTransfer ? PhotoTransferTable(for: cgImage)?.linearized(cgImage) : nil
        guard let bitmap = exact ?? Self.floatingBitmap(cgImage) else {
            self.cgImage = nil
            return
        }
        if orientation == .up {
            self.cgImage = bitmap
        } else {
            let oriented = CIImage(cgImage: bitmap).oriented(orientation)
            self.cgImage = Self.context.createCGImage(
                oriented, from: oriented.extent,
                format: .RGBAf,
                colorSpace: bitmap.colorSpace ?? CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
            ) ?? bitmap
        }
    }

    private static func floatingBitmap(_ image: CGImage) -> CGImage? {
        if image.bitsPerComponent == 32 && image.bitmapInfo.contains(.floatComponents) { return image }
        let colorSpace = workingColorSpace(for: image)
        guard let context = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 32, bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        context.setBlendMode(.copy)
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context.makeImage()
    }

    private static func workingColorSpace(for image: CGImage?) -> CGColorSpace {
        if let source = image?.colorSpace, source.model == .rgb,
           let linear = CGColorSpaceCreateExtendedLinearized(source) { return linear }
        return CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    }

    init?(data: Data, exactTransfer: Bool = false) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldAllowFloat: true] as CFDictionary) else { return nil }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let orientation = (properties?[kCGImagePropertyOrientation] as? UInt32)
            .flatMap(CGImagePropertyOrientation.init(rawValue:)) ?? .up
        self.init(cgImage: image, orientation: orientation, exactTransfer: exactTransfer)
        guard cgImage != nil else { return nil }
    }

    func jpegData(compressionQuality: CGFloat) -> Data? {
        encodedData(format: .jpeg, bitDepth: 8, quality: compressionQuality)
    }

    func pngData() -> Data? { encodedData(format: .png, bitDepth: PhotoExportFormat.png.defaultBitDepth) }

    func encodedData(format: PhotoExportFormat, bitDepth: Int, quality: CGFloat = 0.95, webPLossless: Bool = false, tiffCompression: Int = 1, exportColorSpace: PhotoExportColorSpace? = nil) -> Data? {
        guard format.supportedBitDepths.contains(bitDepth), quality.isFinite, let cgImage else { return nil }
        // Quantize only at the output boundary; working images remain Float32.
        let bounds = CGRect(origin: .zero, size: size)
        var image = CIImage(image: self)!
        let opaquePNG = format == .png && bitDepth == 8
        // 系統的 JPEG 編碼器會縮減色度；高品質匯出保留完整色度。
        let fullChroma = format == .jpeg && quality >= 0.9 && quality < 1
        if opaquePNG || fullChroma {
            // Match the black preview background when rotation leaves transparent edges.
            image = image.composited(over: CIImage(color: .black)).cropped(to: bounds)
        }
        let pixelFormat: CIFormat = opaquePNG || fullChroma ? .RGBX8 : (bitDepth == 16 ? .RGBA16 : .RGBA8)
        guard let bitmap = Self.context.createCGImage(
            image, from: bounds, format: pixelFormat,
            colorSpace: exportColorSpace?.cgColorSpace ?? (format == .jpeg || format == .webp || opaquePNG
                ? CGColorSpace(name: CGColorSpace.sRGB)!
                : (cgImage.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!)),
            deferred: false
        ) else { return nil }
        if format == .webp {
            return PhotoWebPEncoder.encode(bitmap, quality: Float(min(1, max(0, quality)) * 100), lossless: webPLossless, colorSpace: bitmap.colorSpace)
        }
        if fullChroma, let data = PhotoJPEGEncoder.encode(bitmap, quality: quality) { return data }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, format.contentType.identifier as CFString, 1, nil) else { return nil }
        var properties: [CFString: Any] = [kCGImagePropertyOrientation: 1]
        if format == .jpeg { properties[kCGImageDestinationLossyCompressionQuality] = min(1, max(0, quality)) }
        if format == .tiff {
            guard [1, 5].contains(tiffCompression) else { return nil }
            properties[kCGImagePropertyTIFFDictionary] = [kCGImagePropertyTIFFCompression: tiffCompression]
        }
        CGImageDestinationAddImage(destination, bitmap, properties as CFDictionary)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    /// Resize the finished composition without quantizing before 16-bit export.
    func resizedForExport(maxPixel: Int) -> PhotoImage? {
        guard maxPixel > 0, let cgImage else { return self }
        let longest = max(cgImage.width, cgImage.height)
        guard longest > maxPixel else { return self }
        let scale = Double(maxPixel) / Double(longest)
        let target = CGRect(x: 0, y: 0,
            width: max(1, (Double(cgImage.width) * scale).rounded()),
            height: max(1, (Double(cgImage.height) * scale).rounded()))
        // 先延展邊緣；否則長寬不能整除時，最外一列與一欄會混入透明，JPEG 留下淺線、PNG 留下深線。
        let resized = CIImage(image: self)!.clampedToExtent().applyingFilter("CILanczosScaleTransform",
            parameters: [kCIInputScaleKey: scale, kCIInputAspectRatioKey: 1]).cropped(to: target)
        return PhotoImageRenderPrecision.renderedImage(from: resized, context: Self.context,
            highPrecision: true, colorSpace: cgImage.colorSpace, deferred: false)
    }

    /// Internal lossless cache, including scene-linear values above 1 and negative values.
    func floatingPointTIFFData() -> Data? {
        guard let cgImage else { return nil }
        return Self.context.tiffRepresentation(
            of: CIImage(cgImage: cgImage), format: .RGBAf,
            colorSpace: cgImage.colorSpace ?? CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!,
            options: [:]
        )
    }

    func rotatedForCrop(degrees: Double) -> PhotoImage {
        guard degrees.isFinite, abs(degrees) > 0.000001, let cgImage else { return self }
        let source = CIImage(cgImage: cgImage)
        let transform = PhotoCropCalculator.rotationTransform(in: source.extent, clockwiseDegrees: degrees)
        let rotated = PhotoDetailSampler.transformed(source, by: transform)
        var result = PhotoImageRenderPrecision.renderedImage(from: rotated, context: Self.context, preserving: self) ?? self
        if cameraOriginal != nil { result.cameraOriginal = originalRendering.rotatedForCrop(degrees: degrees).cgImage }
        return result
    }

    func cropped(to rect: CGRect) -> PhotoImage {
        guard let image = cgImage?.cropping(to: rect.integral) else { return self }
        var result = PhotoImage(cgImage: image, requiresRAWDisplayMapping: requiresRAWDisplayMapping, usesEmbeddedRAWPreview: usesEmbeddedRAWPreview)
        result.cameraOriginal = cameraOriginal?.cropping(to: rect.integral)
        return result
    }

    func resized(to target: CGSize, reading pixels: CIImage? = nil) -> PhotoImage {
        guard let cgImage, size.width > 0, size.height > 0 else { return self }
        let image = PhotoDetailSampler.reduced(pixels ?? CIImage(cgImage: cgImage),
            to: CGSize(width: max(1, target.width.rounded()), height: max(1, target.height.rounded())))
        // A cached preview must own only its resized pixels. A deferred CGImage
        // retains the complete source bitmap/graph, defeating preview cache costs.
        var result = PhotoImageRenderPrecision.renderedImage(
            from: image, context: Self.context, highPrecision: requiresRAWDisplayMapping,
            colorSpace: cgImage.colorSpace, deferred: false, usesEmbeddedRAWPreview: usesEmbeddedRAWPreview
        ) ?? self
        if cameraOriginal != nil { result.cameraOriginal = originalRendering.resized(to: target).cgImage }
        return result
    }

    func resizedForWebPreview(maxPixel: CGFloat) -> PhotoImage {
        let longest = max(size.width, size.height)
        guard longest > maxPixel else { return self }
        let factor = maxPixel / longest
        return resized(to: CGSize(width: size.width * factor, height: size.height * factor))
    }

    /// 結果與 resizedForWebPreview 相同，但由已在 GPU 可讀記憶體中的同一份像素取樣，省去上傳；
    /// 不需縮小時也回傳獨立副本，因為來源記憶體稍後會被覆寫。
    func resizedForWebPreview(maxPixel: CGFloat, reading pixels: CIImage) -> PhotoImage {
        let factor = min(1, maxPixel / max(size.width, size.height))
        return resized(to: CGSize(width: size.width * factor, height: size.height * factor), reading: pixels)
    }

    /// AppKit text and frame drawing use a top-left coordinate system, like the crop UI.
    func renderedCanvas(size: CGSize, draw: (CGContext) -> Void) -> PhotoImage {
        let colorSpace = Self.workingColorSpace(for: cgImage)
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
            | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let context = CGContext(
            data: nil, width: max(1, Int(size.width.rounded())), height: max(1, Int(size.height.rounded())),
            bitsPerComponent: 32, bytesPerRow: 0,
            space: colorSpace, bitmapInfo: bitmapInfo
        ) else { return self }
        context.translateBy(x: 0, y: CGFloat(context.height))
        context.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        draw(context)
        NSGraphicsContext.restoreGraphicsState()
        guard let output = context.makeImage() else { return self }
        return PhotoImage(cgImage: output, requiresRAWDisplayMapping: requiresRAWDisplayMapping, usesEmbeddedRAWPreview: usesEmbeddedRAWPreview)
    }

    func draw(in rect: CGRect) {
        guard let cgImage else { return }
        NSImage(cgImage: cgImage, size: size).draw(
            in: rect, from: .zero, operation: .sourceOver, fraction: 1,
            respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high]
        )
    }
}

extension CIImage {
    convenience init?(image: PhotoImage) {
        guard let cgImage = image.cgImage else { return nil }
        if let shared = image.sharedPixels, shared.isFor(cgImage) {
            self.init(cvPixelBuffer: shared.buffer, options: [.colorSpace: shared.colorSpace])
        } else {
            self.init(cgImage: cgImage)
        }
    }
}

/// CPU 與 GPU 共用的 FP32 像素。cgImage 只是同一塊記憶體的唯讀檢視，不另外複製；
/// GPU 讀寫也直接使用這塊記憶體，省去整張影像的上傳與讀回。
struct PhotoSharedPixels: @unchecked Sendable {
    /// Metal 單張貼圖的邊長上限；更大的影像由呼叫端改用點陣算圖。
    static let maximumEdge = 16384
    let buffer: CVPixelBuffer
    let colorSpace: CGColorSpace
    let cgImage: CGImage

    static func attributes(width: Int, height: Int) -> [CFString: Any] {
        var result: [CFString: Any] = [kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_128RGBAFloat,
            kCVPixelBufferWidthKey: width, kCVPixelBufferHeightKey: height]
        if max(width, height) <= maximumEdge {
            result[kCVPixelBufferIOSurfacePropertiesKey] = [:] as CFDictionary
            result[kCVPixelBufferMetalCompatibilityKey] = true
        }
        return result
    }

    /// 檢視存在期間保持唯讀鎖定；最後一位使用者放開後才解除並允許覆寫。
    init?(buffer: CVPixelBuffer, colorSpace: CGColorSpace, shouldInterpolate: Bool = true) {
        guard CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess else { return nil }
        let width = CVPixelBufferGetWidth(buffer), height = CVPixelBufferGetHeight(buffer)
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
        guard let view = CGImage(width: width, height: height, bitsPerComponent: 32, bitsPerPixel: 128, bytesPerRow: rowBytes, space: colorSpace,
                                 bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue
                                     | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                                 provider: provider, decode: nil, shouldInterpolate: shouldInterpolate, intent: .defaultIntent) else { return nil }
        self.buffer = buffer
        self.colorSpace = colorSpace
        cgImage = view
    }

    /// cgImage 存在期間已鎖定為唯讀，可直接讀取。
    func cellMeans() -> CIImage? {
        CVPixelBufferGetBaseAddress(buffer).flatMap {
            PhotoAutoCorrection.cellMeans($0, width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer),
                                          rowBytes: CVPixelBufferGetBytesPerRow(buffer), colorSpace: colorSpace)
        }
    }

    func isFor(_ image: CGImage) -> Bool { image === cgImage && CVPixelBufferGetIOSurface(buffer) != nil }
}

enum PhotoImageRenderPrecision {
    /// Hardware acceleration is restricted to Apple Silicon.
    static let device: MTLDevice? = {
        #if arch(arm64)
        if let device = MTLCreateSystemDefaultDevice(), device.supportsFamily(.apple1) { return device }
        #endif
        return nil
    }()

    static func makeContext() -> CIContext {
        let options: [CIContextOption: Any] = [
            .workingFormat: CIFormat.RGBAf,
            .workingColorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!,
            .cacheIntermediates: false
        ]
        if let device { return CIContext(mtlDevice: device, options: options) }
        return CIContext(options: options.merging([.useSoftwareRenderer: true]) { _, new in new })
    }

    static func isHighPrecision(_ image: PhotoImage) -> Bool {
        guard let cgImage = image.cgImage else { return false }
        return cgImage.bitsPerComponent > 8 || cgImage.bitmapInfo.contains(.floatComponents)
    }

    static func renderedImage(
        from image: CIImage, context: CIContext, highPrecision: Bool,
        colorSpace: CGColorSpace? = nil, scale: CGFloat = 1, deferred: Bool = true, usesEmbeddedRAWPreview: Bool = false
    ) -> PhotoImage? {
        // The legacy highPrecision argument marks scene-referred RAW only.
        // Every working image is FP32, including those originating in 8-bit files.
        let resolvedColorSpace = colorSpace ?? CGColorSpace(
            name: highPrecision ? CGColorSpace.extendedLinearSRGB : CGColorSpace.sRGB
        )!
        guard let cgImage = context.createCGImage(
            image, from: image.extent, format: .RGBAf,
            colorSpace: resolvedColorSpace, deferred: deferred
        ) else { return nil }
        return PhotoImage(cgImage: cgImage, requiresRAWDisplayMapping: highPrecision, usesEmbeddedRAWPreview: usesEmbeddedRAWPreview)
    }

    static func renderedImage(
        from image: CIImage, context: CIContext, preserving source: PhotoImage, scale: CGFloat? = nil
    ) -> PhotoImage? {
        renderedImage(from: image, context: context, highPrecision: source.requiresRAWDisplayMapping, colorSpace: source.cgImage?.colorSpace, usesEmbeddedRAWPreview: source.usesEmbeddedRAWPreview)
    }
}
