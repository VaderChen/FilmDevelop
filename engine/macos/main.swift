import Foundation
import AppKit
import CoreImage
import ImageIO
import PhotoStyleShared
import CryptoKit
import SQLite3

struct WorkerFailure: Error {
    let code: String
    let message: String
}

/// Go 排程、取消與發布；預覽工作階段只保留目前照片的原生影像資源。
@main enum NativeWorker {
    final class PreviewCache {
        // 解碼後長期需要的只有這些資訊；一般編輯不必繼續持有原尺寸像素。
        struct SourceInfo {
            let size: CGSize
            let backend: PhotoRAWBackend?
            let softwareFallback: Bool
            let embeddedPreview: Bool
            init(_ image: PhotoImage) {
                size = image.decodedSourceSize ?? image.size
                backend = image.rawDecoderBackend
                softwareFallback = image.softwareRAWFallback
                embeddedPreview = image.usesEmbeddedRAWPreview
            }
        }
        var key = ""
        var info: SourceInfo?
        // 原尺寸編輯才保留整張 FP32 來源；一般預覽建好處理圖便釋放。
        var source: PhotoImage?
        // 同時保留編輯縮圖與清晰處理圖；切換手勢不用反覆縮放同一張 RAW。
        // 每張照片至多兩份，來源或 RAW 設定改變時整個快取一起替換。
        var processing: [(size: Int, image: PhotoImage)] = []
        // 重複曝光的第二張照片，已縮小到預覽用得到的大小。
        var second: (key: String, size: CGSize, image: CIImage)?
        var mask: CIImage?
        var maskKey: String?
        var comparisons: [(key: String, image: String)] = []
        var editors: [(key: String, image: String)] = []
        let stages = PhotoProcessingPipeline.Cache()
    }
    // 不含裁切與裝飾，但保留所有會改變來源編輯圖的運算條件。
    struct EditorCacheKey: Encodable {
        let style: String
        let adjustment: StyleAdjustment
        let repairs: JSONValue
        let liquify: JSONValue?
        let maskKey: String?
        let detectSubject: Bool
        let computeBackend: String
        let policy: RenderPolicy?
        let maxPixel: Int
        var second: SecondExposure? = nil
    }
    static var previewCache = PreviewCache()
    final class Completion: @unchecked Sendable {
        private let lock = NSLock()
        private var value = false
        func update(_ progress: Double) { lock.lock(); defer { lock.unlock() }; if progress == 1 { value = true } }
        var finished: Bool { lock.lock(); defer { lock.unlock() }; return value }
    }
    static let outputLock = NSLock()
    static func emit(_ response: Response) throws {
        var data = try JSONEncoder().encode(response)
        guard data.count < EngineProtocol.maxMessageBytes else {
            throw WorkerFailure(code: "responseTooLarge", message: "引擎回覆超過大小限制")
        }
        data.append(10)
        outputLock.lock(); defer { outputLock.unlock() }
        try FileHandle.standardOutput.write(contentsOf: data)
    }
    static func payload(_ value: Any) throws -> JSONValue {
        try JSONValue(foundation: value)
            ?? JSONDecoder().decode(JSONValue.self, from: JSONSerialization.data(withJSONObject: value))
    }
    static func main() async {
        var id = ""
        do {
            var input = Data()
            // 工作階段連續處理同一種工作，不必為每張照片重新載入相機資料庫、GPU 裝置與著色器。
            let sessionMethod = ["--preview-session": "preview", "--export-session": "render"][CommandLine.arguments.dropFirst().joined(separator: " ")]
            let session = sessionMethod != nil
            while true {
                // 工作階段不能等待讀滿 64 KiB 或 EOF，須立即處理目前管線資料。
                let chunk = session ? FileHandle.standardInput.availableData
                    : (try FileHandle.standardInput.read(upToCount: 65536) ?? Data())
                if chunk.isEmpty { break }
                input.append(chunk)
                if session {
                    while let end = input.firstIndex(of: 10) {
                        let line = Data(input[..<end])
                        input.removeSubrange(...end)
                        guard line.count < EngineProtocol.maxMessageBytes else {
                            throw WorkerFailure(code: "requestTooLarge", message: "引擎請求超過大小限制")
                        }
                        let request = try readRequest(line, id: &id)
                        guard request.method == sessionMethod else {
                            throw WorkerFailure(code: "invalidRequest", message: "工作階段不接受此種工作")
                        }
                        let result = try await execute(request)
                        try emit(Response(version: EngineProtocol.version, id: id, kind: "result", payload: result, error: nil))
                    }
                }
                guard input.count <= EngineProtocol.maxMessageBytes else {
                    throw WorkerFailure(code: "requestTooLarge", message: "引擎請求超過大小限制")
                }
            }
            if session {
                guard input.isEmpty else { throw WorkerFailure(code: "invalidRequest", message: "預覽請求未完整結束") }
                return
            }
            let request = try readRequest(input, id: &id)
            let result = try await execute(request)
            try emit(Response(version: EngineProtocol.version, id: id, kind: "result", payload: result, error: nil))
        } catch {
            let failure = error as? WorkerFailure ?? (isDiskFull(error)
                ? WorkerFailure(code: "diskFull", message: "磁碟空間不足。請清出空間，或改用其他位置。")
                : WorkerFailure(code: "nativeFailure", message: error.localizedDescription))
            try? emit(Response(version: EngineProtocol.version, id: id, kind: "error", payload: .null,
                               error: EngineError(code: failure.code, message: failure.message)))
            exit(1)
        }
    }
    static func isDiskFull(_ error: Error) -> Bool {
        let error = error as NSError
        if error.domain == NSCocoaErrorDomain, error.code == CocoaError.fileWriteOutOfSpace.rawValue { return true }
        if error.domain == NSPOSIXErrorDomain, error.code == Int(ENOSPC) || error.code == Int(EDQUOT) { return true }
        return (error.userInfo[NSUnderlyingErrorKey] as? NSError).map { isDiskFull($0) } ?? false
    }
    static func readRequest(_ input: Data, id: inout String) throws -> Request {
        let request = try JSONDecoder().decode(Request.self, from: input)
        id = request.id
        guard try JSONDecoder().decode(JSONValue.self, from: input) == .from(request) else {
            throw WorkerFailure(code: "invalidRequest", message: "請求包含未知欄位")
        }
        guard request.version == EngineProtocol.version else {
            throw WorkerFailure(code: "unsupportedVersion", message: "不支援此引擎契約版本")
        }
        return request
    }
    static func execute(_ request: Request) async throws -> JSONValue {
        switch request.method {
        case "capabilities":
            var compute = ["system"]
            if (try? PhotoBackendRouter.validate(.vulkan)) != nil { compute.append("vulkan") }
            return try payload([
                "platform": "darwin-arm64", "engine": "swift-native", "protocolVersion": 1,
                "recipeVersion": 1, "adjustmentVersion": 12,
                "methods": ["capabilities", "render", "preview", "thumbnail", "whiteBalance", "metadata", "rawProbe", "reveal", "trash", "analysis", "infer", "prepareRepair", "repair"],
                "mlx": FileManager.default.isExecutableFile(atPath: Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/MLX/photostyle-mlx").path),
                "computeBackends": compute, "rawDecoders": ["system", "software"],
                "formats": PhotoExportFormat.allCases.map { ["id": $0.rawValue, "bitDepths": $0.supportedBitDepths] },
                "features": ["full-render-pipeline", "subject-mask", "saved-repair-patches", "liquify", "color-managed-export"],
                "limitations": ["預覽快取只保留目前照片；取消或閒置回收後重新建立"]
            ])
        case "analysis":
            let value = try strictPayload(request.payload, as: AnalysisRequest.self)
            let image = try sourceImage(value.input)
            let patches = try value.recipe.repairPatches.decoded([PhotoRepairPatch].self)
            var repaired = PhotoStyleProcessor.repairedSource(image, patches: patches)
            // 重複曝光時，AI 看到的是兩張相加後的影像。
            if let second = try secondExposure(value.input, processing: true, frame: image.size, cache: nil, exactTransfer: false)?.exposure {
                repaired = PhotoStyleProcessor.exposed(repaired, with: second)
            }
            let prepared = repaired.resizedForWebPreview(maxPixel: 800)
            guard let data = prepared.jpegData(compressionQuality: 0.88) else { throw WorkerFailure(code: "analysisFailed", message: "無法準備分析照片") }
            return try payload(["imageData": data.base64EncodedString(), "analysis": PhotoStyleAdjustmentMapper.imageAnalysisSummary(for: prepared) ?? ""])
        case "infer":
            let value = try strictPayload(request.payload, as: InferenceRequest.self)
            guard value.format == "gguf", (1...4096).contains(value.maxTokens), (4096...16384).contains(value.contextLimit),
                  let data = Data(base64Encoded: value.imageData) else { throw WorkerFailure(code: "invalidRequest", message: "推論參數無效") }
            let text = try await PhotoStyleLLMRuntime().generateText(imageData: data, modelPath: value.modelPath,
                projectorPath: value.projectorPath, systemPrompt: value.systemPrompt, userPrompt: value.userPrompt,
                grammar: value.grammar, maxTokens: value.maxTokens, contextLimit: value.contextLimit, progress: { progress in
                    try? emit(Response(version: 1, id: request.id, kind: "progress", payload: .number(Double(progress.rawValue) / 7), error: nil))
                })
            return try payload(["text": text])
        case "prepareRepair":
            let value = try strictPayload(request.payload, as: FileRequest.self)
            try await PhotoRepairService(directory: URL(fileURLWithPath: value.path)).prepare(downloadProgress: { _ in }, progress: { _ in })
            return try payload(["ready": true])
        case "repair":
            let value = try strictPayload(request.payload, as: RepairRequest.self)
            let patches = try value.recipe.repairPatches.decoded([PhotoRepairPatch].self)
            guard patches.count < 32 else { throw PhotoRepairError.tooManyRepairs }
            let patch = try await PhotoRepairService(directory: URL(fileURLWithPath: value.modelDirectory)).repair(
                source: sourceImage(value.input), patches: patches, strokes: value.strokes.decoded([PhotoRepairStroke].self), progress: { _ in })
            return try .from(patch)
        case "render":
            return try autoreleasepool { try render(strictPayload(request.payload, as: RenderJob.self), id: request.id) }
        case "preview":
            let job = try strictPayload(request.payload, as: RenderJob.self)
            guard job.preview else { throw WorkerFailure(code: "invalidRequest", message: "預覽工作不得用於匯出") }
            return try autoreleasepool { try render(job, id: request.id, useCache: true) }
        case "thumbnail":
            return try thumbnail(strictPayload(request.payload, as: ThumbnailRequest.self))
        case "legacySettings":
            let defaults = UserDefaults(suiteName: "person.vader.PhotoStyleApp")!
            let prefixes = ["photoStyle.ai.", "photoExport", "showAllFilms.", "exposureExpansionEnabled.",
                "modernFilmExposureEnabled.", "highlightProtectionEnabled.", "lensCorrectionEnabled.",
                "hdrFeatureEnabled.", "originalResolutionEditing.", "computeBackend.", "rawDecoderBackend.",
                "styleAdjustments.", "interfaceLanguage.", "mcpEnabled.", "lastSourceImage", "stylePrompts.", "promptLanguage.", "defaultExportDirectory.path.", "lastPhotoDirectoryPath.", "lastImageImportFilePath.", "recentPhotoDirectories."]
            var values: [String: Any] = [:]
            for (key, value) in defaults.dictionaryRepresentation() where prefixes.contains(where: key.hasPrefix) {
                if let bytes = value as? Data {
                    if let json = try? JSONSerialization.jsonObject(with: bytes) { values[key] = json }
                } else if JSONSerialization.isValidJSONObject([key: value]) { values[key] = value }
            }
            let bookmarks = ["lastImageImportFileBookmark.v1": "lastImageImportFilePath.v1",
                "lastPhotoDirectoryBookmark.v1": "lastPhotoDirectoryPath.v1",
                "photoStyle.ai.modelDirectory.bookmark": "photoStyle.ai.modelDirectory.path",
                "defaultExportDirectory.bookmark.v1": "defaultExportDirectory.path.v1"]
            var resolvedPaths:[[String:Any]] = []
            for (bookmark, path) in bookmarks {
                if let bytes = defaults.data(forKey: bookmark), let url = resolveLegacyBookmark(bytes) {
                    if let previous = values[path] as? String, previous != url.path { resolvedPaths.append(["from":previous,"to":url.path,"directory":bookmark != "lastImageImportFileBookmark.v1"]) }
                    values[path] = url.path
                }
            }
            if let entries = values["recentPhotoDirectories.v1"] as? [[String:Any]] {
                values["recentPhotoDirectories.v1"] = entries.map { entry -> [String:Any] in
                    var result: [String:Any] = [:]
                    result["path"] = entry["path"]
                    if let text = entry["bookmark"] as? String, let bytes = Data(base64Encoded:text), let url = resolveLegacyBookmark(bytes) {
                        if let previous = entry["path"] as? String, previous != url.path { resolvedPaths.append(["from":previous,"to":url.path,"directory":true]) }
                        result["path"] = url.path
                    }
                    return result
                }
            }
            // 僅在確有舊版設定時沿用 Swift 的預設值。
            if defaults.persistentDomain(forName: "person.vader.PhotoStyleApp") != nil {
                if values["interfaceLanguage.v1"] == nil { values["interfaceLanguage.v1"] = "automatic" }
                if values["mcpEnabled.v1"] == nil { values["mcpEnabled.v1"] = true }
            }
            values["resolvedPaths"] = resolvedPaths
            values["webPreferences"] = legacyWebPreferences()
            return try payload(values)
        case "rawProbe":
            let value = try strictPayload(request.payload, as: FileRequest.self)
            let url = URL(fileURLWithPath: value.path)
            let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
            guard values.isRegularFile == true, let size = values.fileSize, size > 0, size <= 1_073_741_824 else {
                throw WorkerFailure(code: "invalidRequest", message: "RAW 來源無法讀取或過大")
            }
            return try payload(PhotoSoftwareRAWDecoder.probe(data: Data(contentsOf: url, options: .mappedIfSafe)))
        case "metadata":
            let value = try strictPayload(request.payload, as: FileRequest.self)
            let url = URL(fileURLWithPath: value.path)
            var properties: [String: Any] = [:]
            if let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) {
                properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] ?? [:]
            }
            // ImageIO 對部分舊 RAW 沒有完整拍攝欄位；以解碼器資料補齊，不把修改時間當拍攝時間。
            let exif = properties["{Exif}"] as? [String: Any] ?? [:]
            if exif["DateTimeOriginal"] == nil,
               let data = try? Data(contentsOf: url, options: .mappedIfSafe), data.count <= 1_073_741_824,
               let raw = PhotoSoftwareRAWDecoder.metadata(data: data) {
                // 共用的拍攝欄位優先採 LibRaw，避免兩平台對 CIFF 曝光值的換算不同。
                for (key, field) in raw { properties[key] = field }
            }
            guard !properties.isEmpty else {
                throw WorkerFailure(code: "metadataFailed", message: "無法讀取照片資訊")
            }
            return try payload(jsonProperties(properties))
        case "reveal", "trash":
            let value = try strictPayload(request.payload, as: FileRequest.self)
            let url = URL(fileURLWithPath: value.path)
            if request.method == "reveal" { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            else { try FileManager.default.trashItem(at: url, resultingItemURL: nil) }
            return try payload(["success": true])
        case "whiteBalance":
            let value = try strictPayload(request.payload, as: WhiteBalanceRequest.self)
            guard let result = PhotoToneProcessor.neutralBalance(sRGB: [value.red, value.green, value.blue],
                warmth: value.warmth, tint: value.tint, strength: value.strength,
                revised: (value.effectsRevision ?? 0) >= 1) else {
                throw WorkerFailure(code: "invalidSample", message: "此處過暗或已過曝，請改選灰色或白色區域。")
            }
            return try payload(["warmth": result.warmth, "tint": result.tint, "reached": result.reached])
        default:
            throw WorkerFailure(code: "unsupportedMethod", message: "不支援的引擎操作：\(request.method)")
        }
    }

    // 平台層只解析原生容器；取捨、版本及保存由 Go 決定。
    static func resolveLegacyBookmark(_ data: Data) -> URL? {
        var stale = false
        return try? URL(resolvingBookmarkData:data, options:[.withoutUI, .withoutMounting], relativeTo:nil, bookmarkDataIsStale:&stale)
    }
    static func legacyWebPreferences() -> [String:String] {
        let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/WebKit/person.vader.PhotoStyleApp/WebsiteData")
        guard let enumerator = FileManager.default.enumerator(at:root, includingPropertiesForKeys:[.contentModificationDateKey], options:[.skipsHiddenFiles]) else { return [:] }
        var files:[URL] = []
        for case let url as URL in enumerator where url.lastPathComponent == "localstorage.sqlite3" { files.append(url) }
        files.sort { ((try? $0.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate) ?? .distantPast) < ((try? $1.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate) ?? .distantPast) }
        var result:[String:String] = [:]
        for file in files {
            var db:OpaquePointer?
            guard sqlite3_open_v2(file.path, &db, SQLITE_OPEN_READONLY|SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else { if let db { sqlite3_close(db) }; continue }
            defer { sqlite3_close(db) }
            sqlite3_busy_timeout(db, 500)
            var statement:OpaquePointer?
            guard sqlite3_prepare_v2(db, "SELECT key,value FROM ItemTable LIMIT 256", -1, &statement, nil) == SQLITE_OK else { continue }
            defer { sqlite3_finalize(statement) }
            while sqlite3_step(statement) == SQLITE_ROW {
                guard let rawKey = sqlite3_column_text(statement,0) else { continue }
                let key = String(cString:rawKey), count = Int(sqlite3_column_bytes(statement,1))
                guard key.hasPrefix("photoStyle."), count <= 131072, let bytes = sqlite3_column_blob(statement,1) else { continue }
                let data = Data(bytes:bytes,count:count)
                if let value = String(data:data,encoding:.utf16LittleEndian) { result[key] = value }
            }
        }
        return result
    }
    static func savedSubjectMask(_ input: SubjectMaskInput) throws -> CIImage {
        let data = try Data(contentsOf:URL(fileURLWithPath:input.path), options:.mappedIfSafe)
        guard data.count >= 16, data.count <= 268435472, data.prefix(8) == Data("FYPMASK1".utf8),
              SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined() == input.sha256 else { throw WorkerFailure(code:"invalidMask", message:"主體遮罩完整性檢查失敗") }
        func dimension(_ start:Int) -> Int { data[start..<start+4].enumerated().reduce(0) { $0 | Int($1.element) << ($1.offset*8) } }
        let width = dimension(8), height = dimension(12)
        guard width > 0, height > 0, width <= 4096, height <= 4096, data.count == 16+width*height*16 else { throw WorkerFailure(code:"invalidMask", message:"主體遮罩尺寸錯誤") }
        let finite = data.withUnsafeBytes { bytes in
            stride(from:16,to:data.count,by:4).allSatisfy { offset in Float(bitPattern:UInt32(littleEndian:bytes.loadUnaligned(fromByteOffset:offset,as:UInt32.self))).isFinite }
        }
        guard finite else { throw WorkerFailure(code:"invalidMask",message:"主體遮罩含非有限權重") }
        return CIImage(bitmapData:data.subdata(in:16..<data.count),bytesPerRow:width*16,size:CGSize(width:width,height:height),format:.RGBAf,colorSpace:CGColorSpace(name:CGColorSpace.extendedLinearSRGB)!)
    }

    static func sourceImage(_ input: ImageInput) throws -> PhotoImage {
        let url = URL(fileURLWithPath: input.path)
        return try decodeSource(input, data: Data(contentsOf: url, options: .mappedIfSafe), url: url, purpose: .completeWithPreview)
    }

    static func decodeSource(_ input: ImageInput, data: Data, url: URL, purpose: PhotoRAWDecodePurpose,
                             rendition: PhotoRAWRendition = .all, processingSizes: [CGFloat] = [], exactTransfer: Bool = false) throws -> PhotoImage {
        guard let backend = PhotoRAWBackend(rawValue: input.rawDecoder) else {
            throw WorkerFailure(code: "invalidRequest", message: "RAW 解析設定不符")
        }
        let rendering = input.rawRendering ?? 0
        guard (0...3).contains(rendering) else { throw WorkerFailure(code: "invalidRequest", message: "RAW 顯影版本不符") }
        // 明確選擇 LibRaw 時，由 Go 補足缺少的感光解碼器，避免悄悄改用另一套色彩處理。
        if backend == .software, PhotoSoftwareRAWDecoder.probe(data: data)["supported"] as? Bool == false {
            throw WorkerFailure(code: "rawConversionRequired", message: "此 RAW 壓縮方式需要補充解碼器")
        }
        guard let image = PhotoBackendRouter.decode(data: data, url: url, backend: backend,
                                                   lensCorrection: input.lensCorrection, purpose: purpose, rendition: rendition,
                                                   processingSizes: processingSizes, rawRendering: rendering, exactTransfer: exactTransfer) else {
            if PhotoSoftwareRAWDecoder.probe(data: data)["supported"] as? Bool == false {
                throw WorkerFailure(code: "rawConversionRequired", message: "此 RAW 壓縮方式需要補充解碼器")
            }
            throw WorkerFailure(code: "decodeFailed", message: "無法解碼來源照片")
        }
        // 縮小的處理圖已只含要求的顯影；改走軟體解碼時兩份都在，必須一起保留。
        return processingSizes.isEmpty ? image.keeping(rendition) : image
    }

    /// 重複曝光的第二張照片。一律取顯示影像：兩張可能一張是 RAW、一張是圖檔，也可能來自不同相機。
    /// 預覽先縮到用得到的大小並保留在快取；匯出使用完整解析度，算完即釋放。
    static func secondExposure(_ source: ImageInput, processing: Bool, frame: CGSize, cache: PreviewCache?, exactTransfer: Bool) throws -> (exposure: PhotoSecondExposure, size: CGSize)? {
        guard let value = source.secondExposure else { return nil }
        guard [value.share, value.scale, value.x, value.y].allSatisfy(\.isFinite), (0...100).contains(value.share),
              (100...200).contains(value.scale), (-100...100).contains(value.x), (-100...100).contains(value.y) else {
            throw WorkerFailure(code: "invalidRequest", message: "重複曝光的設定不符")
        }
        func exposure(_ image: CIImage) -> PhotoSecondExposure {
            PhotoSecondExposure(image: image, share: value.share / 100, scale: value.scale / 100, x: value.x / 100, y: value.y / 100, mirror: value.mirror)
        }
        let url = URL(fileURLWithPath: value.path).standardizedFileURL.resolvingSymlinksInPath()
        let failure = WorkerFailure(code: "secondExposureFailed", message: "無法讀取重複曝光的第二張照片，請改選其他照片或移除。")
        var info = stat()
        guard stat(url.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG, PhotoSecondExposure.isAvailable else { throw failure }
        // 拖曳與靜止預覽共用同一份；放大超過 100% 才需要兩倍的像素。
        let target: CGSize? = !processing ? nil : {
            let long = max(frame.width, frame.height), ratio = max(1, 2048 / long) * (value.scale > 100 ? 2 : 1)
            return CGSize(width: (frame.width * ratio).rounded(), height: (frame.height * ratio).rounded())
        }()
        let exact = exactTransfer && !PhotoImageDecoder.hasRAWExtension(url)
        let key = [url.path, "\(info.st_dev):\(info.st_ino):\(info.st_size):\(info.st_mtimespec.tv_sec).\(info.st_mtimespec.tv_nsec)",
                   target.map { "\($0.width)x\($0.height)" } ?? "full", source.rawDecoder, String(source.lensCorrection),
                   String(source.rawRendering ?? 0), String(exact)].joined(separator: "|")
        if let held = cache?.second, held.key == key { return (exposure(held.image), held.size) }
        cache?.second = nil
        return try autoreleasepool {
            var input = source
            input.path = url.path; input.secondExposure = nil
            let decoded: PhotoImage
            do {
                decoded = try decodeSource(input, data: Data(contentsOf: url, options: .mappedIfSafe), url: url, purpose: processing ? .preview : .complete,
                                           rendition: .cameraDisplay, exactTransfer: exact).originalRendering
            } catch let error as WorkerFailure where error.code == "rawConversionRequired" {
                // 與主照片分開回報，宿主才知道要轉換的是第二張。
                throw WorkerFailure(code: "secondConversionRequired", message: error.message)
            } catch { throw failure }
            guard let picture = CIImage(image: decoded) else { throw failure }
            var image = picture.oriented(forExifOrientation: decoded.cgImageOrientation)
            let size = image.extent.size
            if let target {
                let fitted = PhotoSecondExposure.fittedSize(of: size, in: target, scale: 1)
                if fitted.width < size.width && fitted.height < size.height {
                    // 先畫成實際像素，原尺寸的解碼影像才能釋放。
                    let origin = image.transformed(by: .init(translationX: -image.extent.minX, y: -image.extent.minY))
                    guard let pixels = PhotoImageRenderPrecision.renderedImage(from: PhotoDetailSampler.reduced(origin, to: fitted), context: PhotoImageRenderPrecision.makeContext(),
                              highPrecision: false, colorSpace: decoded.cgImage?.colorSpace, deferred: false), let reduced = CIImage(image: pixels) else { throw failure }
                    image = reduced
                }
            }
            if processing { cache?.second = (key, size, image) }
            return (exposure(image), size)
        }
    }

    // Go 管理目錄與快取；此入口只解碼小型顯示影像，RAW 優先讀取相機內嵌預覽。
    static func thumbnail(_ request: ThumbnailRequest) throws -> JSONValue {
        guard (32...512).contains(request.maxPixel) else {
            throw WorkerFailure(code: "invalidRequest", message: "縮圖大小不符")
        }
        let url = URL(fileURLWithPath: request.path)
        guard (try url.resourceValues(forKeys: [.isRegularFileKey])).isRegularFile == true else {
            throw WorkerFailure(code: "invalidRequest", message: "縮圖來源必須是一般影像檔案")
        }
        var bitmap = PhotoRAWThumbnail.make(from: url, maxPixel: request.maxPixel)
        if bitmap == nil, let source = CGImageSourceCreateWithURL(url as CFURL,
            [kCGImageSourceShouldCache: false] as CFDictionary) {
            var options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageIfAbsent: false,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: request.maxPixel,
                kCGImageSourceShouldCacheImmediately: true
            ]
            bitmap = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
            if bitmap == nil {
                options[kCGImageSourceCreateThumbnailFromImageIfAbsent] = true
                bitmap = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
            }
        }
        let data = NSMutableData()
        guard let bitmap,
              let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else {
            throw WorkerFailure(code: "decodeFailed", message: "無法讀取此照片的縮圖")
        }
        CGImageDestinationAddImage(destination, bitmap, [kCGImageDestinationLossyCompressionQuality: 0.72] as CFDictionary)
        guard CGImageDestinationFinalize(destination), data.length <= 2 * 1024 * 1024 else {
            throw WorkerFailure(code: "encodeFailed", message: "無法產生照片縮圖")
        }
        return try .from(ThumbnailResult(imageData: (data as Data).base64EncodedString(), width: bitmap.width, height: bitmap.height))
    }

    static func jsonProperties(_ value: Any) -> Any {
        if let fields = value as? [String: Any] { return fields.compactMapValues { item in
            item is Data ? nil : jsonProperties(item)
        } }
        if let values = value as? [Any] { return values.filter { !($0 is Data) }.map(jsonProperties) }
        if value is String || value is NSNumber { return value }
        return NSNull()
    }

    static func strictPayload<T: Codable>(_ value: JSONValue, as type: T.Type) throws -> T {
        let decoded = try value.decoded(type)
        guard try JSONValue.from(decoded) == value else {
            throw WorkerFailure(code: "invalidRequest", message: "請求缺少必要欄位或包含未知欄位")
        }
        return decoded
    }

    // Go 傳入完整的 schema 12 配方；引擎在跨程序邊界仍驗證欄位及安全範圍。
    static func decodeRecipe(_ recipe: Recipe) throws -> (PhotoStyle, StyleAdjustment) {
        guard recipe.version == 1, let style = PhotoStyle(rawValue: recipe.style),
              case .object(let fields) = recipe.adjustment, fields["schemaVersion"] == .number(12) else {
            throw WorkerFailure(code: "invalidRecipe", message: "引擎只接受已正規化的 schema 12 配方")
        }
        let wrapped = JSONValue.object([style.rawValue: recipe.adjustment])
        guard let adjustment = try wrapped.decoded([String: StyleAdjustment].self)[style.rawValue],
              adjustment == adjustment.clamped(), try JSONValue.from(adjustment) == recipe.adjustment else {
            throw WorkerFailure(code: "invalidRecipe", message: "配方缺少欄位、包含未知值或尚未正規化")
        }
        return (style, adjustment)
    }

    // 同一份來源快照在連續預覽中不會改變，核心維護的變更時間相同就沿用雜湊，不必每次讀完整個 RAW。
    // 剛寫入的檔案可能在同一時間刻度內再次變更，靜置兩秒後算出的結果才保留。
    struct SourceStamp: Equatable { let device, inode, size, modified, modifiedNanoseconds, changed, changedNanoseconds: Int }
    static var knownSource: (stamp: SourceStamp, hash: String)?
    static func sourceHash(_ bytes: Data, url: URL) -> String {
        func stamp() -> SourceStamp? {
            var info = stat(), volume = statfs()
            guard stat(url.path, &info) == 0, statfs(url.path, &volume) == 0, volume.f_flags & UInt32(MNT_LOCAL) != 0 else { return nil }
            let kind = withUnsafeBytes(of: &volume.f_fstypename) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            guard kind == "apfs" || kind == "hfs" else { return nil }
            return SourceStamp(device: Int(info.st_dev), inode: Int(truncatingIfNeeded: info.st_ino), size: Int(info.st_size),
                modified: info.st_mtimespec.tv_sec, modifiedNanoseconds: info.st_mtimespec.tv_nsec,
                changed: info.st_ctimespec.tv_sec, changedNanoseconds: info.st_ctimespec.tv_nsec)
        }
        let started = Date().timeIntervalSince1970, before = stamp()
        if let knownSource, let before, knownSource.stamp == before { return knownSource.hash }
        let hash = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
        knownSource = nil
        if let before, started - Double(before.changed) - Double(before.changedNanoseconds) / 1e9 > 2, stamp() == before {
            knownSource = (before, hash)
        }
        return hash
    }
    /// 宿主只傳年月日；取當地正午，避免日光節約時間換日。
    static func stampDate(_ text: String) -> Date? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false).compactMap { Int($0) }
        guard text.count == 10, parts.count == 3 else { return nil }
        let calendar = Calendar(identifier: .gregorian)
        let fields = DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12)
        guard let date = calendar.date(from: fields), calendar.dateComponents([.year, .month, .day], from: date)
            == DateComponents(year: parts[0], month: parts[1], day: parts[2]) else { return nil }
        return date
    }
    static func render(_ job: RenderJob, id: String, useCache: Bool = false) throws -> JSONValue {
        let started = ProcessInfo.processInfo.systemUptime
        let (style, storedAdjustment) = try decodeRecipe(job.recipe)
        var adjustment = storedAdjustment
        if let policy = job.policy {
            adjustment.filmEffects.highlightProtectionEnabled = policy.highlightProtection
            adjustment.filmEffects.modernFilmExposureEnabled = policy.modernExposure
            if !policy.hdr { adjustment.hdrAmount = 0 }
        }
        // omit：未裁切編輯圖有現成才附上；only：只算編輯圖；source：只補齊略過的 RAW 顯影與原圖比較。
        // 後兩者供宿主在成品顯示後補上。
        guard job.editorImage == nil || (job.preview && ["omit", "only", "source"].contains(job.editorImage)) else {
            throw WorkerFailure(code: "invalidRequest", message: "編輯圖設定不符")
        }
        if let text = job.input.stampDate {
            guard let date = stampDate(text) else { throw WorkerFailure(code: "invalidRequest", message: "印字日期不符") }
            adjustment.stampDate = date
        }
        if let seed = job.input.frameSeed {
            guard let seed = UInt32(exactly: seed) else { throw WorkerFailure(code: "invalidRequest", message: "照片編號不符") }
            if (adjustment.filmEffects.frameVariation ?? 0) > 0 { adjustment.filmEffects.frameSeed = seed }
        }
        if job.editorImage == "only" { adjustment = adjustment.forSourceEditingPreview }
        guard let raw = PhotoRAWBackend(rawValue: job.input.rawDecoder),
              let compute = PhotoComputeBackend(rawValue: job.computeBackend),
              let format = PhotoExportFormat(rawValue: job.output.format),
              let colorSpace = PhotoExportColorSpace(rawValue: job.output.colorSpace),
              format.supportedBitDepths.contains(job.output.bitDepth),
              job.output.quality.isFinite, (0...1).contains(job.output.quality),
              job.output.maxPixel >= 0, job.output.maxPixel <= 65536,
              (1...8192).contains(job.previewMaxPixel), [1, 5].contains(job.output.tiffCompression) else {
            throw WorkerFailure(code: "invalidRequest", message: "解析、運算或匯出設定不符")
        }
        let inputURL = URL(fileURLWithPath: job.input.path).standardizedFileURL.resolvingSymlinksInPath()
        let outputURL = URL(fileURLWithPath: job.output.path).standardizedFileURL.resolvingSymlinksInPath()
        guard inputURL.path != outputURL.path, !FileManager.default.fileExists(atPath: outputURL.path) else {
            throw WorkerFailure(code: "outputExists", message: "引擎只接受尚不存在的工作暫存成品")
        }
        let patches = try job.recipe.repairPatches.decoded([PhotoRepairPatch].self)
        let liquify = try job.recipe.liquify.flatMap { $0 == .null ? nil : try $0.decoded(PhotoLiquifyMesh.self) }
        guard patches.allSatisfy({ patch in
            [patch.x, patch.y, patch.width, patch.height, patch.linearGain].allSatisfy(\.isFinite)
                && patch.width > 0 && patch.height > 0 && patch.linearGain > 0
                && CIImage(data: patch.imageData) != nil && CIImage(data: patch.maskData) != nil
        }) else { throw WorkerFailure(code: "invalidRepair", message: "修復紀錄不完整或影像無法解碼") }
        let usesProcessing = job.preview && job.policy?.fullResolution != true
        // 只有拖曳會要求 1024；小照片放開後仍以 2048 送出，不會停在較低的顆粒取樣。
        let live = usesProcessing && CGFloat(job.previewMaxPixel) <= PhotoImage.previewMaxPixel
        // 兩種互動尺寸一起備妥，之後切換拖曳與靜止預覽都不再需要原圖。
        let processingSizes = !usesProcessing ? []
            : (PhotoImage.processingSizes.contains(CGFloat(job.previewMaxPixel)) ? PhotoImage.processingSizes : [CGFloat(job.previewMaxPixel)])
        let decodePurpose: PhotoRAWDecodePurpose = usesProcessing ? .preview
            : (job.preview && job.recipe.detectSubject && job.subjectMask == nil ? .completeWithPreview : .complete)
        let bytes = try Data(contentsOf: inputURL, options: .mappedIfSafe)
        // RAW 不經過 8 位元轉換；切換計算版本時不必重新解碼。
        let exactTransfer = adjustment.filmEffects.revised && !PhotoImageDecoder.hasRAWExtension(inputURL)
        let key = useCache ? sourceHash(bytes, url: inputURL) + ":" + raw.rawValue + ":" + String(job.input.lensCorrection) + ":" + String(job.input.rawRendering ?? 0) + ":" + inputURL.pathExtension.lowercased() + (exactTransfer ? ":exact" : "") : ""
        let cache: PreviewCache
        if useCache {
            if previewCache.key != key { previewCache = PreviewCache(); previewCache.key = key }
            cache = previewCache
        } else { cache = PreviewCache() }
        var sourceCacheHit = true
        // 宿主會在成品顯示後補齊時，RAW 先只解出這次成品需要的一份顯影。
        // 偵測主體固定使用線性顯影，不能由較早取得的相機顯影代替。
        let required: PhotoRAWRendition
        if !job.preview || (usesProcessing && useCache && job.knownImages != nil && !job.recipe.detectSubject
                            && ["omit", "only"].contains(job.editorImage)) {
            required = PhotoStyleProcessor.requiredRendition(style: style, adjustment: adjustment, repaired: patches.contains(where: \.isDetailed))
        } else { required = .all }
        func decode(_ rendition: PhotoRAWRendition, sizes: [CGFloat]) throws -> PhotoImage {
            sourceCacheHit = false
            if let stock = style.filmStock { DispatchQueue.global(qos: .userInitiated).async { PhotoFilmSpectralProcessor.prepare(stock, effects: adjustment.filmEffects) } }
            let decoded = try decodeSource(job.input, data: bytes, url: inputURL, purpose: decodePurpose,
                rendition: rendition, processingSizes: sizes, exactTransfer: exactTransfer)
            cache.info = PreviewCache.SourceInfo(decoded)
            return decoded
        }
        /// 補上先前略過的另一份顯影。解碼器改走其他路徑時整組替換，不混用兩種來源。
        func completeRenditions(of partial: PhotoRAWRendition) throws {
            let sizes = cache.processing.filter { $0.image.decodedRendition == partial }.map { CGFloat($0.size) }
            let missing: PhotoRAWRendition = partial == .sceneLinear ? .cameraDisplay : .sceneLinear
            let other = try decode(missing, sizes: sizes)
            for index in cache.processing.indices where cache.processing[index].image.decodedRendition == partial {
                let current = cache.processing[index].image, added = other.processingPreview(maxPixel: CGFloat(cache.processing[index].size))
                guard added.decodedRendition == missing else { cache.processing[index].image = added; continue }
                var merged = partial == .sceneLinear ? current : added
                merged.cameraOriginal = (partial == .sceneLinear ? added : current).cgImage
                merged.decodedRendition = .all
                cache.processing[index].image = merged
            }
        }
        var image: PhotoImage!
        var processingCacheHit = false
        if usesProcessing {
            if let index = cache.processing.firstIndex(where: { $0.size == job.previewMaxPixel }) {
                let partial = cache.processing[index].image.decodedRendition
                if partial != .all && partial != required { try completeRenditions(of: partial) }
                let entry = cache.processing.remove(at: index)
                cache.processing.append(entry)
                image = entry.image
                processingCacheHit = true
            } else {
                // LibRaw 預覽另有半尺寸解碼，不能由完整解碼代替；其餘可直接縮小現有來源。
                let source = try cache.source.flatMap { $0.rawDecoderBackend == .software ? nil : $0 } ?? decode(required, sizes: processingSizes)
                for size in processingSizes.map({ Int($0) }) where !cache.processing.contains(where: { $0.size == size }) {
                    cache.processing.append((size: size, image: source.processingPreview(maxPixel: CGFloat(size))))
                }
                while cache.processing.count > 2 { cache.processing.removeFirst() }
                image = cache.processing.first { $0.size == job.previewMaxPixel }!.image
            }
            // 原尺寸編輯的拖曳縮圖仍保留來源；放開後的一般預覽代表已離開該模式。
            if CGFloat(job.previewMaxPixel) > PhotoImage.previewMaxPixel { cache.source = nil }
        } else {
            if cache.source == nil { cache.source = try decode(required, sizes: []) }
            image = cache.source
        }
        // 匯出算圖途中會釋放來源；回報用的解碼結果先行取出。
        let decoder = cache.info!
        let sourceSize = decoder.size
        let decodedAt = ProcessInfo.processInfo.systemUptime
        PhotoProcessingPipeline.timing("decode", start: started, materialized: true)
        // 宿主附上已持有的圖片識別時，不重送相同的原圖比較，與成品相同的編輯圖也只回報記號。
        func knownImages() throws -> [String]? {
            try !useCache ? nil : job.knownImages.flatMap { $0 == .null ? nil : try $0.decoded([String].self) }
        }
        /// 宿主已持有，或這份預覽還沒有相機顯影時，不附影像。
        func sourceComparison(of image: PhotoImage, known: [String]?) throws -> (image: String?, key: String, cacheHit: Bool) {
            let base = key + ":\(job.policy?.fullResolution == true):"
                + "\(adjustment.cropAspectRatio):\(adjustment.cropRotation):\(adjustment.cropScale):"
                + "\(adjustment.cropWidth):\(adjustment.cropHeight):\(adjustment.cropHorizontalPosition):\(adjustment.cropVerticalPosition):"
            let current = base + String(job.previewMaxPixel)
            // 宿主已有相同或更清晰的同一張原圖就沿用；拖曳與放開之間不必來回更換。
            let heldSize = (known ?? []).compactMap { $0.hasPrefix(base) ? Int($0.dropFirst(base.count)) : nil }.max() ?? 0
            if heldSize >= job.previewMaxPixel {
                // 宿主自行保存，不再占用引擎的記憶體。
                let held = base + String(heldSize)
                cache.comparisons.removeAll { $0.key == held }
                return (nil, held, true)
            }
            if let index = cache.comparisons.firstIndex(where: { $0.key == current }) {
                let entry = cache.comparisons.remove(at: index)
                cache.comparisons.append(entry)
                return (entry.image, current, true)
            }
            if image.decodedRendition == .sceneLinear { return (nil, current, false) }
            let rotated = image.originalRendering.rotatedForCrop(degrees: adjustment.cropRotation)
            let rect = adjustment.cropRect(in: CGRect(origin: .zero, size: rotated.size))
            let cropped = rect == CGRect(origin: .zero, size: rotated.size) ? rotated : rotated.cropped(to: rect)
            guard let data = cropped.resizedForWebPreview(maxPixel: CGFloat(job.previewMaxPixel)).jpegData(compressionQuality: 0.88) else {
                throw WorkerFailure(code: "renderFailed", message: "無法產生原圖比較")
            }
            let encoded = "data:image/jpeg;base64," + data.base64EncodedString()
            if known == nil { cache.comparisons.append((key: current, image: encoded)) }
            // 拖曳、靜止及未裁切編輯圖各一份顯示用 JPEG。
            if cache.comparisons.count > 3 { cache.comparisons.removeFirst() }
            return (encoded, current, false)
        }
        if job.editorImage == "source" {
            let source = try sourceComparison(of: image, known: knownImages())
            // 引擎契約要求每件工作都留下成品；此模式的成品只是完成記號，宿主不使用。
            try Data("source".utf8).write(to: outputURL, options: .withoutOverwriting)
            var fields: [String: Any] = ["sourceImageKey": source.key]
            fields["sourceImage"] = source.image
            return try payload(fields)
        }
        var subjectMask: CIImage?
        var maskCacheHit = false
        if job.recipe.detectSubject && (job.preview || job.subjectMask != nil) {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            let repairData = try encoder.encode(job.recipe.repairPatches)
            let maskKey = SHA256.hash(data: repairData).map { String(format: "%02x", $0) }.joined() + (job.subjectMask?.sha256 ?? "")
            maskCacheHit = cache.maskKey == maskKey
            if !maskCacheHit {
                // 與原 Swift UI 相同，以編輯縮圖偵測一次，重用於成品及裁切預覽。
                if let saved = job.subjectMask { cache.mask = try savedSubjectMask(saved) }
                else { cache.mask = PhotoStyleProcessor.detectSubjectMask(for:
                    PhotoStyleProcessor.repairedSource(
                        (cache.source ?? cache.processing.first { $0.size == Int(PhotoImage.previewMaxPixel) }?.image ?? image).editingWebPreview(),
                        patches: patches)) }
                cache.maskKey = maskKey
            }
            subjectMask = cache.mask
        }
        let stageEncoder = JSONEncoder()
        stageEncoder.outputFormatting = [.sortedKeys]
        func scopeKey(_ value: JSONValue?) throws -> String {
            let scope = try stageEncoder.encode(EditorCacheKey(style: job.recipe.style,
                adjustment: StyleAdjustment.default(for: .original), repairs: job.recipe.repairPatches, liquify: value,
                maskKey: job.recipe.detectSubject ? cache.maskKey : nil, detectSubject: job.recipe.detectSubject,
                computeBackend: job.computeBackend, policy: job.policy, maxPixel: job.previewMaxPixel, second: job.input.secondExposure))
            return SHA256.hash(data: scope).map { String(format: "%02x", $0) }.joined()
        }
        let stageScopeKey = try scopeKey(job.recipe.liquify)
        let stageCache = useCache && job.preview ? cache.stages : nil
        let previousStageHits = cache.stages.hits
        let completion = Completion()
        // 匯出只渲染一次：此後只由 renderSource 持有來源，第一個階段完成便釋放整張解碼影像。
        var second = try secondExposure(job.input, processing: usesProcessing, frame: image.size, cache: useCache ? cache : nil, exactTransfer: adjustment.filmEffects.revised)
        let secondSize = second?.size
        let renderSource = PhotoRenderSource(image, releasesAfterUse: !job.preview, second: second?.exposure)
        if !job.preview { second = nil }
        if !job.preview { image = nil; cache.source = nil }
        let rendered = try PhotoStyleProcessor.render(style: style, adjustment: adjustment, from: renderSource,
            subjectMask: subjectMask, shouldDetectSubjectMask: !job.preview && job.recipe.detectSubject, repairPatches: patches, liquify: liquify, isPreview: job.preview, isLive: live,
            progress: { value in
                completion.update(value)
                try? emit(Response(version: 1, id: id, kind: "progress", payload: .number(value), error: nil))
            }, compute: PhotoBackendRouter.compute(compute), cache: stageCache, cacheScope: stageScopeKey)
        if job.preview, job.subjectMask == nil, let path = job.subjectMaskOutputPath, let mask = subjectMask {
            let width = Int(mask.extent.width), height = Int(mask.extent.height)
            guard mask.extent.origin == .zero, width > 0, height > 0, width <= 4096, height <= 4096 else { throw WorkerFailure(code:"invalidMask",message:"主體遮罩尺寸不符") }
            var data = Data("FYPMASK1".utf8)
            for value in [UInt32(width).littleEndian, UInt32(height).littleEndian] { withUnsafeBytes(of:value) { data.append(contentsOf:$0) } }
            data.append(Data(count:width*height*16))
            data.withUnsafeMutableBytes { bytes in
                CIContext(options:[.workingColorSpace:CGColorSpace(name:CGColorSpace.extendedLinearSRGB)!]).render(mask,toBitmap:bytes.baseAddress!.advanced(by:16),rowBytes:width*16,bounds:mask.extent,format:.RGBAf,colorSpace:CGColorSpace(name:CGColorSpace.extendedLinearSRGB)!)
            }
            try data.write(to:URL(fileURLWithPath:path),options:.withoutOverwriting)
        }
        let renderedAt = ProcessInfo.processInfo.systemUptime
        guard completion.finished, let resized = rendered.resizedForExport(maxPixel: job.output.maxPixel),
              let output = resized.encodedData(format: format, bitDepth: job.output.bitDepth,
                quality: job.output.quality, webPLossless: job.output.webPLossless,
                tiffCompression: job.output.tiffCompression, exportColorSpace: colorSpace) else {
            throw WorkerFailure(code: "renderFailed", message: "完整渲染或成品編碼未完成")
        }
        PhotoProcessingPipeline.timing("encode", start: renderedAt, materialized: true)
        try output.write(to: outputURL, options: .withoutOverwriting)
        var previewFields: [String: Any] = [:]
        if job.preview, let image {
            let editing = adjustment.forSourceEditingPreview
            let known = try knownImages()
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            func editorPayload(mesh: PhotoLiquifyMesh?, value: JSONValue?, canReuseRendered: Bool) throws -> (String,Bool)? {
                let settings = EditorCacheKey(style: job.recipe.style, adjustment: editing,
                    repairs: job.recipe.repairPatches, liquify: value, maskKey: job.recipe.detectSubject ? cache.maskKey : nil,
                    detectSubject: job.recipe.detectSubject, computeBackend: job.computeBackend,
                    policy: job.policy, maxPixel: job.previewMaxPixel, second: job.input.secondExposure)
                let key = SHA256.hash(data: try encoder.encode(settings)).map { String(format: "%02x", $0) }.joined()
                let reuse = canReuseRendered && editing == adjustment
                let outputIsEditor = reuse && format == .jpeg && job.output.quality == 0.88
                    && job.output.maxPixel == job.previewMaxPixel && colorSpace == .sRGB
                if known != nil && outputIsEditor { return ("output",false) }
                if let index = cache.editors.firstIndex(where: { $0.key == key }) {
                    let entry = cache.editors.remove(at: index); cache.editors.append(entry)
                    return (entry.image,true)
                }
                if !reuse && job.editorImage == "omit" { return nil }
                let editor = reuse ? rendered : try PhotoStyleProcessor.render(style: style,
                    adjustment: editing, from: PhotoRenderSource(image, second: second?.exposure), subjectMask: subjectMask, shouldDetectSubjectMask: false,
                    repairPatches: patches, liquify: mesh, isPreview: true, isLive: live, compute: PhotoBackendRouter.compute(compute),
                    cache: stageCache, cacheScope: try scopeKey(value))
                let data: Data
                if outputIsEditor {
                    data = output
                } else {
                    guard let encoded = editor.resizedForWebPreview(maxPixel: CGFloat(job.previewMaxPixel)).jpegData(compressionQuality: 0.88) else {
                        throw WorkerFailure(code: "renderFailed", message: "無法產生來源編輯圖")
                    }
                    data = encoded
                }
                let payload = "data:image/jpeg;base64," + data.base64EncodedString()
                cache.editors.removeAll { $0.key == key }
                // 只保存顯示用 JPEG，避免持有額外的原尺寸 Float32 影像。
                if payload.utf8.count <= 16 * 1024 * 1024 {
                    cache.editors.append((key: key, image: payload))
                    while cache.editors.count > 2 || cache.editors.reduce(0, { $0 + $1.image.utf8.count }) > 16 * 1024 * 1024 {
                        cache.editors.removeFirst()
                    }
                }
                return (payload,false)
            }
            let crop = try editorPayload(mesh: liquify,value: job.recipe.liquify,canReuseRendered: true)
            let editorCacheHit = crop?.1 ?? false
            let unwarped = liquify.map { !$0.isIdentity } == true
                ? try editorPayload(mesh: nil,value: nil,canReuseRendered: false) : crop
            previewFields["cropImage"] = crop?.0
            previewFields["liquifyImage"] = unwarped?.0
            if crop == nil || unwarped == nil { previewFields["editorSkipped"] = true }
            var comparisonCacheHit = true
            // 只補編輯圖時宿主沿用原有的原圖比較；尚未解出相機顯影時由宿主稍後補上。
            if job.editorImage != "only" {
                let source = try sourceComparison(of: image, known: known)
                previewFields["sourceImage"] = source.image
                if known != nil { previewFields["sourceImageKey"] = source.key }
                comparisonCacheHit = source.cacheHit
            }
            if image.decodedRendition != .all { previewFields["sourcePending"] = true }
            previewFields["timing"] = ["decodeMilliseconds": (decodedAt - started) * 1000,
                "renderMilliseconds": (renderedAt - decodedAt) * 1000,
                "encodeMilliseconds": (ProcessInfo.processInfo.systemUptime - renderedAt) * 1000,
                "sourceCacheHit": sourceCacheHit, "processingCacheHit": processingCacheHit,
                "maskCacheHit": maskCacheHit, "comparisonCacheHit": comparisonCacheHit,
                "editorCacheHit": editorCacheHit, "stageCacheHits": cache.stages.hits - previousStageHits] as [String: Any]
        }
        let cropSize = adjustment.cropRect(in: CGRect(origin: .zero, size: sourceSize)).size
        let outputSize = PhotoStyleProcessor.renderedOutputSize(for: sourceSize, adjustment: adjustment)
        if let secondSize { previewFields["secondWidth"] = Int(secondSize.width); previewFields["secondHeight"] = Int(secondSize.height) }
        previewFields["cropWidth"] = Int(cropSize.width); previewFields["cropHeight"] = Int(cropSize.height)
        previewFields["outputWidth"] = Int(outputSize.width); previewFields["outputHeight"] = Int(outputSize.height)
        return try payload(previewFields.merging(["width": Int(resized.size.width), "height": Int(resized.size.height),
                            "sourceWidth": Int(sourceSize.width), "sourceHeight": Int(sourceSize.height),
                            "bytes": output.count, "computeBackend": compute.rawValue,
                            "rawDecoder": decoder.backend?.rawValue ?? "not-raw",
                            "softwareRAWFallback": decoder.softwareFallback,
                            "systemRAWFallback": raw == .system && decoder.backend == .software,
                            "embeddedRAWPreview": decoder.embeddedPreview]) { a, _ in a })
    }
}
