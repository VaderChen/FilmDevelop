import AppKit
import CoreImage
import CoreML
import CryptoKit
import PhotoStyleShared
import Vision

struct PhotoRepairStroke: Decodable, Sendable {
    struct Point: Decodable, Sendable { let x: Double; let y: Double }
    let radius: Double
    let points: [Point]
}

enum PhotoRepairError: LocalizedError {
    case invalidMask, invalidModel, downloadFailed, tooManyRepairs
    var errorDescription: String? {
        switch self {
        case .invalidMask: return "請先在照片上塗抹要修復的區域。"
        case .invalidModel: return "修復模型無法使用，請稍後重試。"
        case .downloadFailed: return "修復模型下載失敗，請檢查網路後重試。"
        case .tooManyRepairs: return "這張照片的修復次數已達上限，請先匯出成品再繼續。"
        }
    }
}

struct PhotoRepairModelProgress: Sendable {
    let received: Int64
    let total: Int64
    var preparing = false
    var payload: [String: Any] { ["received": received, "total": total, "preparing": preparing] }
}

actor PhotoRepairService {
    static let shared = PhotoRepairService()
    private var model: MLModel?
    private let context = PhotoImageRenderPrecision.makeContext()
    private static let revision = "5ed76e3799ab4cad31381750d29880c267477e18"
    static var directory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PhotoStyleApp/RepairModels/LaMa-\(revision)", isDirectory: true)
    }
    private let modelDirectory: URL
    init(directory: URL = PhotoRepairService.directory) { modelDirectory = directory }

    func repair(source: PhotoImage, patches: [PhotoRepairPatch], strokes: [PhotoRepairStroke],
                downloadProgress: @escaping @Sendable (PhotoRepairModelProgress?) -> Void = { _ in },
                progress: @Sendable (String) -> Void) async throws -> PhotoRepairPatch {
        guard !strokes.isEmpty, strokes.count <= 128,
              strokes.reduce(0, { $0 + $1.points.count }) <= 20_000,
              strokes.allSatisfy({ stroke in
                  stroke.radius.isFinite && stroke.radius > 0 && stroke.radius <= 0.5 && !stroke.points.isEmpty
                    && stroke.points.allSatisfy { $0.x.isFinite && $0.y.isFinite && (0...1).contains($0.x) && (0...1).contains($0.y) }
              }), let decoded = CIImage(image: source) else { throw PhotoRepairError.invalidMask }
        try Task.checkCancellation()
        let model = try await loadModel(progress: progress, downloadProgress: downloadProgress)
        progress("正在修復塗抹區域…")
        let image = PhotoRepairPatch.applying(patches, to: decoded.oriented(source.imageOrientation))
        let extent = image.extent
        var painted = CGRect.null
        for stroke in strokes {
            let radius = stroke.radius * extent.width
            for p in stroke.points {
                let point = CGPoint(x: extent.minX + p.x * extent.width, y: extent.maxY - p.y * extent.height)
                painted = painted.union(CGRect(x: point.x-radius, y: point.y-radius, width: radius*2, height: radius*2))
            }
        }
        painted = painted.intersection(extent)
        guard !painted.isEmpty,
              let imageConstraint = model.modelDescription.inputDescriptionsByName["image"]?.imageConstraint,
              let maskConstraint = model.modelDescription.inputDescriptionsByName["mask"]?.imageConstraint else { throw PhotoRepairError.invalidModel }
        let width = imageConstraint.pixelsWide, height = imageConstraint.pixelsHigh, side = min(width, height)
        guard width == maskConstraint.pixelsWide, height == maskConstraint.pixelsHigh else { throw PhotoRepairError.invalidModel }
        let shape = MaskShape(strokes: strokes, extent: extent)
        // 先以小圖量出塗抹處的寬度與位置，決定要分成幾段。
        let probeScale = min(1, 384/max(painted.width, painted.height))
        let probeWidth = max(1, Int((painted.width*probeScale).rounded(.up))), probeHeight = max(1, Int((painted.height*probeScale).rounded(.up)))
        guard let probe = shape.pixels(CGRect(x: painted.minX, y: painted.maxY-CGFloat(probeHeight)/probeScale, width: CGFloat(probeWidth)/probeScale, height: CGFloat(probeHeight)/probeScale),
                                       width: probeWidth, height: probeHeight, grow: 0) else { throw PhotoRepairError.invalidMask }
        let thickness = PhotoRepairDetail.thickness(probe, width: probeWidth, height: probeHeight)/Double(probeScale)
        // 工作影像保留原尺寸；範圍極大時才縮小，避免佔用過多記憶體與紀錄空間。
        var working: CGFloat = 1, windows: [PhotoRepairDetail.Window] = [], frame = PhotoRepairDetail.Box(x: 0, y: 0, width: 0, height: 0)
        var box = frame
        for _ in 0..<4 {
            let imageWidth = max(1, Int((extent.width*working).rounded())), imageHeight = max(1, Int((extent.height*working).rounded()))
            let left = max(0, Int(((painted.minX-extent.minX)*working).rounded(.down))), top = max(0, Int(((extent.maxY-painted.maxY)*working).rounded(.down)))
            box = .init(x: left, y: top, width: max(1, min(imageWidth, Int(((painted.maxX-extent.minX)*working).rounded(.up)))-left),
                        height: max(1, min(imageHeight, Int(((extent.maxY-painted.minY)*working).rounded(.up)))-top))
            windows = PhotoRepairDetail.windows(probe: .init(hole: probe, width: probeWidth, height: probeHeight, painted: box, ratio: Double(probeScale/working)),
                                                thickness: thickness*Double(working), imageWidth: imageWidth, imageHeight: imageHeight, model: side)
            let x0 = windows.map(\.frame.x).min()!, y0 = windows.map(\.frame.y).min()!, x1 = windows.map(\.frame.maxX).max()!, y1 = windows.map(\.frame.maxY).max()!
            frame = .init(x: x0, y: y0, width: x1-x0, height: y1-y0)
            let excess = CGFloat(frame.width)*CGFloat(frame.height)/Self.maximumArea
            if excess <= 1 { break }
            working *= (1/excess).squareRoot()*0.99
        }
        for i in windows.indices {
            windows[i].frame.x -= frame.x; windows[i].frame.y -= frame.y; windows[i].core.x -= frame.x; windows[i].core.y -= frame.y
        }
        box.x -= frame.x; box.y -= frame.y
        /// 工作影像上的範圍（由上往下）換算為照片座標。
        func area(_ value: PhotoRepairDetail.Box) -> CGRect {
            CGRect(x: extent.minX+CGFloat(frame.x+value.x)/working, y: extent.maxY-CGFloat(frame.y+value.maxY)/working,
                   width: CGFloat(value.width)/working, height: CGFloat(value.height)/working)
        }
        let whole = PhotoRepairDetail.Box(x: 0, y: 0, width: frame.width, height: frame.height)
        var detail = raster(image, area: area(whole), scale: working, width: frame.width, height: frame.height)
        guard var hole = shape.pixels(area(whole), width: frame.width, height: frame.height, grow: 0) else { throw PhotoRepairError.invalidMask }
        let context = context
        try await PhotoRepairDetail.fill(&detail, hole: &hole, windows: windows, model: side) { small, mask in
            try await Self.predict(model, context, small, mask, width: width, height: height, image: imageConstraint, mask: maskConstraint)
        }
        try Task.checkCancellation()
        // 只保存塗抹處與羽化所需的範圍，讓紀錄的空間都用在看得到的地方。塗抹範圍外的貼片就是原片，
        // 遮罩向外多留一些，交界便不會殘留塗抹掉的東西。
        let softness = max(1, windows.map { CGFloat(max($0.frame.width, $0.frame.height))/CGFloat(side) }.max()!), reach = Int((softness*4).rounded(.up))
        let left = max(0, box.x-reach), top = max(0, box.y-reach)
        let region = PhotoRepairDetail.Box(x: left, y: top, width: min(frame.width, box.maxX+reach)-left, height: min(frame.height, box.maxY+reach)-top)
        let place = area(region)
        guard let sharp = shape.image(place, width: region.width, height: region.height, grow: softness*1.5),
              let visible = shape.pixels(place, width: region.width, height: region.height, grow: softness*4) else { throw PhotoRepairError.invalidMask }
        let softMask = CIImage(cgImage: sharp, options: [.colorSpace: NSNull()]).clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 0.8*softness]).cropped(to: CGRect(x: 0, y: 0, width: region.width, height: region.height))
        guard let patch = PhotoRepairDetail.patch(detail, region, visible: visible, quality: 0.95),
              let maskData = context.pngRepresentation(of: softMask, format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.linearSRGB)!) else { throw PhotoRepairError.invalidModel }
        return PhotoRepairPatch(x: (place.minX-extent.minX)/extent.width, y: (place.minY-extent.minY)/extent.height,
                                width: place.width/extent.width, height: place.height/extent.height,
                                imageData: patch.data, maskData: maskData, linearGain: patch.gain)
    }

    /// 工作影像的像素上限（約 256 MB）。
    private static let maximumArea: CGFloat = 16_000_000

    /// 以模型修補一張小圖。小圖置中，四周以邊緣延伸補滿畫布。
    private static func predict(_ model: MLModel, _ context: CIContext, _ small: PhotoRepairDetail.Raster, _ hole: [Bool], width: Int, height: Int,
                                image: MLImageConstraint, mask: MLImageConstraint) async throws -> PhotoRepairDetail.Raster {
        let left = (width-small.width)/2, top = (height-small.height)/2
        var canvas = [UInt8](repeating: 255, count: width*height*4), holes = [UInt8](repeating: 0, count: width*height)
        for y in 0..<height { for x in 0..<width {
            let row = y-top, column = x-left, v = small.pixels[min(small.height-1, max(0, row))*small.width+min(small.width-1, max(0, column))]
            for c in 0..<3 { canvas[(y*width+x)*4+c] = UInt8((min(1, max(0, v[c]))*255).rounded()) }
            if row >= 0, column >= 0, row < small.height, column < small.width, hole[row*small.width+column] { holes[y*width+x] = 255 }
        } }
        func bitmap(_ bytes: [UInt8], _ components: Int, _ space: CGColorSpace, _ info: CGBitmapInfo) -> CGImage? {
            CGDataProvider(data: Data(bytes) as CFData).flatMap {
                CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: components*8, bytesPerRow: width*components, space: space,
                        bitmapInfo: info, provider: $0, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
            }
        }
        guard let picture = bitmap(canvas, 4, CGColorSpace(name: CGColorSpace.sRGB)!, CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue)),
              let maskPicture = bitmap(holes, 1, CGColorSpaceCreateDeviceGray(), []) else { throw PhotoRepairError.invalidMask }
        let options: [MLFeatureValue.ImageOption: Any] = [.cropAndScale: VNImageCropAndScaleOption.scaleFill.rawValue]
        let input = try MLDictionaryFeatureProvider(dictionary: [
            "image": try MLFeatureValue(cgImage: picture, constraint: image, options: options),
            "mask": try MLFeatureValue(cgImage: maskPicture, constraint: mask, options: options)
        ])
        try Task.checkCancellation()
        let output = try await model.prediction(from: input)
        guard let buffer = output.featureNames.compactMap({ output.featureValue(for: $0)?.imageBufferValue }).first else { throw PhotoRepairError.invalidModel }
        var pixels = [SIMD4<Float>](repeating: .zero, count: small.width*small.height)
        context.render(CIImage(cvPixelBuffer: buffer), toBitmap: &pixels, rowBytes: small.width*16,
                       bounds: CGRect(x: left, y: height-top-small.height, width: small.width, height: small.height), format: .RGBAf, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        return .init(width: small.width, height: small.height, pixels: pixels)
    }

    /// 以線性光取出範圍內的像素；縮小時先平均。
    private func raster(_ image: CIImage, area: CGRect, scale: CGFloat, width: Int, height: Int) -> PhotoRepairDetail.Raster {
        var placed = image.clampedToExtent().transformed(by: CGAffineTransform(translationX: -area.minX, y: -area.minY))
        if scale < 1 { placed = placed.applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: scale, kCIInputAspectRatioKey: 1]) }
        var pixels = [SIMD4<Float>](repeating: .zero, count: width*height)
        // 分段取出，暫存空間不隨範圍增加。
        pixels.withUnsafeMutableBufferPointer { pixels in
            for top in stride(from: 0, to: height, by: 512) {
                let rows = min(512, height-top)
                autoreleasepool {
                    context.render(placed, toBitmap: pixels.baseAddress!+top*width, rowBytes: width*16, bounds: CGRect(x: 0, y: height-top-rows, width: width, height: rows),
                                   format: .RGBAf, colorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB))
                    context.clearCaches()
                }
            }
        }
        return .init(width: width, height: height, pixels: pixels)
    }

    /// 塗抹範圍的形狀；同一組筆畫會畫在不同尺寸上。grow 為向外多留的像素。
    private struct MaskShape {
        let strokes: [PhotoRepairStroke], extent: CGRect
        func image(_ area: CGRect, width: Int, height: Int, grow: CGFloat) -> CGImage? {
            draw(area, width: width, height: height, grow: grow, into: nil)?.makeImage()
        }
        /// 由上往下；沾到一點就算塗抹。
        func pixels(_ area: CGRect, width: Int, height: Int, grow: CGFloat) -> [Bool]? {
            var bytes = [UInt8](repeating: 0, count: width*height)
            let drawn = bytes.withUnsafeMutableBytes { draw(area, width: width, height: height, grow: grow, into: $0.baseAddress) != nil }
            return drawn ? bytes.map { $0 > 0 } : nil
        }
        private func draw(_ area: CGRect, width: Int, height: Int, grow: CGFloat, into bytes: UnsafeMutableRawPointer?) -> CGContext? {
            let sx = CGFloat(width)/area.width, sy = CGFloat(height)/area.height
            let transform = CGAffineTransform(a: sx, b: 0, c: 0, d: sy, tx: -area.minX*sx, ty: -area.minY*sy)
            guard let context = CGContext(data: bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                                          space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return nil }
            context.setFillColor(gray: 0, alpha: 1); context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            context.setStrokeColor(gray: 1, alpha: 1); context.setFillColor(gray: 1, alpha: 1)
            context.setLineCap(.round); context.setLineJoin(.round)
            for stroke in strokes {
                let radius = max(1, stroke.radius * extent.width * sx) + grow
                let points = stroke.points.map { CGPoint(x: extent.minX + $0.x*extent.width, y: extent.maxY - $0.y*extent.height).applying(transform) }
                context.setLineWidth(radius*2)
                if points.count == 1 {
                    context.fillEllipse(in: CGRect(x: points[0].x-radius, y: points[0].y-radius, width: radius*2, height: radius*2))
                } else {
                    context.beginPath(); context.move(to: points[0]); points.dropFirst().forEach { context.addLine(to: $0) }; context.strokePath()
                }
            }
            return context
        }
    }

    func prepare(downloadProgress: @escaping @Sendable (PhotoRepairModelProgress?) -> Void,
                 progress: @Sendable (String) -> Void) async throws {
        try Task.checkCancellation()
        _ = try await loadModel(progress: progress, downloadProgress: downloadProgress)
        try Task.checkCancellation()
    }

    private func loadModel(progress: @Sendable (String) -> Void, downloadProgress: @escaping @Sendable (PhotoRepairModelProgress?) -> Void) async throws -> MLModel {
        if let model { return model }
        let compiled = modelDirectory.appendingPathComponent("LaMa.mlmodelc")
        let configuration = MLModelConfiguration()
        #if arch(arm64)
        configuration.computeUnits = .cpuAndGPU
        #else
        configuration.computeUnits = .cpuOnly
        #endif
        if FileManager.default.fileExists(atPath: compiled.path), let model = try? MLModel(contentsOf: compiled, configuration: configuration) {
            self.model = model; return model
        }
        let files: [(String, String, Int64)] = [
            ("Manifest.json", "c814fff3cedf827c044094545ef80b0280b6cb8dd0e5c0bcf69fd31921191e58", 617),
            ("Data/com.apple.CoreML/model.mlmodel", "06a100ef99e0fd16326a3a8c4a687d13f7b26f544ea906a75338932d8554f953", 1101809),
            ("Data/com.apple.CoreML/weights/weight.bin", "d0541f6044a94cd4982bfdac074fc1ccfe11d8f1f590c299d6b5071b501fc184", 215544960)
        ]
        let package = modelDirectory.appendingPathComponent("LaMa.mlpackage")
        let total = files.reduce(Int64(0)) { $0 + $1.2 }
        var completed: Int64 = 0
        downloadProgress(.init(received: 0, total: total))
        for (name, digest, size) in files {
            try Task.checkCancellation()
            let target = package.appendingPathComponent(name)
            if Self.matchesDigest(target, digest) { completed += size; downloadProgress(.init(received: completed, total: total)); continue }
            #if FILMDEVELOP_GO_HOST
            throw PhotoRepairError.invalidModel
            #else
            progress("首次使用：正在下載修復模型（約 217 MB）…")
            let url = URL(string: "https://huggingface.co/mlboydaisuke/LaMa-CoreML/resolve/\(Self.revision)/LaMa.mlpackage/\(name)")!
            let previous = completed
            let transfer = PhotoRepairTransfer { received, _ in
                downloadProgress(.init(received: previous + min(received, size), total: total))
            }
            let temporary = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: temporary) }
            let response = try await transfer.download(URLRequest(url: url), to: temporary)
            guard (response as? HTTPURLResponse)?.statusCode == 200, Self.matchesDigest(temporary, digest) else { throw PhotoRepairError.downloadFailed }
            try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: target.path) { try FileManager.default.removeItem(at: target) }
            try FileManager.default.moveItem(at: temporary, to: target)
            completed += size
            downloadProgress(.init(received: completed, total: total))
            #endif
        }
        progress("正在準備本機修復工具…")
        downloadProgress(.init(received: total, total: total, preparing: true))
        let result = try await MLModel.compileModel(at: package)
        try Task.checkCancellation()
        if FileManager.default.fileExists(atPath: compiled.path) { try FileManager.default.removeItem(at: compiled) }
        try FileManager.default.copyItem(at: result, to: compiled)
        let model = try MLModel(contentsOf: compiled, configuration: configuration)
        self.model = model
        downloadProgress(nil)
        return model
    }

    private static func matchesDigest(_ url: URL, _ expected: String) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }
        var digest = SHA256()
        do {
            while let data = try handle.read(upToCount: 1_048_576), !data.isEmpty { digest.update(data: data) }
            return digest.finalize().map { String(format: "%02x", $0) }.joined() == expected
        } catch { return false }
    }
}

#if !FILMDEVELOP_GO_HOST
// 使用 session delegate 回報實際下載位元組，取消時同步結束傳輸。
final class PhotoRepairTransfer: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<URLResponse, Error>?
    private var downloadSession: URLSession?
    private var downloadTask: URLSessionDownloadTask?
    private var destination: URL?
    private var result: Result<URLResponse, Error>?
    private var cancelled = false
    private var createdDestination = false
    private var lastProgressTime = Date.distantPast
    let progress: @Sendable (Int64, Int64) -> Void
    init(progress: @escaping @Sendable (Int64, Int64) -> Void = { _, _ in }) { self.progress = progress }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        let now = Date()
        guard now.timeIntervalSince(lastProgressTime) >= 0.15 || totalBytesWritten == totalBytesExpectedToWrite else { return }
        lastProgressTime = now
        progress(totalBytesWritten, totalBytesExpectedToWrite)
    }
    // Session-level download callbacks deliver byte progress reliably; the async
    // URLSession convenience method only forwards task-level delegate events.
    func download(_ request: URLRequest, to destination: URL) async throws -> URLResponse {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                lock.lock()
                if cancelled {
                    lock.unlock()
                    continuation.resume(throwing: CancellationError())
                    return
                }
                self.continuation = continuation
                self.destination = destination
                let configuration = URLSessionConfiguration.ephemeral
                configuration.timeoutIntervalForRequest = 30
                configuration.timeoutIntervalForResource = 1800
                configuration.httpShouldSetCookies = false
                configuration.urlCache = nil
                let session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
                let task = session.downloadTask(with: request)
                downloadSession = session; downloadTask = task
                lock.unlock()
                task.resume()
            }
        } onCancel: {
            self.lock.lock()
            self.cancelled = true
            let task = self.downloadTask
            self.lock.unlock()
            task?.cancel()
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let destination, let response = downloadTask.response else { return }
        do {
            try FileManager.default.moveItem(at: location, to: destination)
            createdDestination = true
            result = .success(response)
        } catch { result = .failure(error) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        lock.lock()
        let continuation = self.continuation
        self.continuation = nil
        let outcome = cancelled ? Result<URLResponse, Error>.failure(CancellationError())
            : error.map { .failure($0) } ?? result ?? .failure(URLError(.badServerResponse))
        let downloadSession = self.downloadSession
        self.downloadSession = nil; downloadTask = nil
        lock.unlock()
        if case .failure = outcome, createdDestination, let destination {
            try? FileManager.default.removeItem(at: destination)
        }
        continuation?.resume(with: outcome)
        downloadSession?.finishTasksAndInvalidate()
    }
}

#endif
