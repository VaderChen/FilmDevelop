import CoreImage
import Foundation
import OSLog
import CryptoKit
import Metal

/// Each stage reads a completed bitmap and writes the other buffer. No stage
/// may retain an input image/graph after its closure returns. This prevents an
/// HDR/mask branch from replaying the entire history of preceding filters.
final class PhotoProcessingPipeline {
    /// 工作階段由單一原生工作者依序呼叫；只保留已完成的 FP32 階段。
    final class Cache {
        struct Entry {
            let key: String
            let image: CIImage
            let mask: CIImage?
            let bytes: Int
        }
        private var entries: [Entry] = []
        static let limit = 128 * 1024 * 1024
        private(set) var hits = 0

        func key(style: PhotoStyle, adjustment: StyleAdjustment, scope: String) throws -> String {
            let encoder = JSONEncoder()
            var fields = try JSONSerialization.jsonObject(with: encoder.encode(adjustment)) as! [String: Any]
            // 僅排除確定在 tone 階段之後讀取的欄位；新增欄位預設使快取失效。
            for field in ["brightness", "contrast", "vibrance", "saturation", "hdrAmount", "hdrToneCurve",
                          "vignette", "devignette", "backgroundBlur", "frameEnabled", "frameStyle", "dateEnabled", "dateStyle"] {
                fields.removeValue(forKey: field)
            }
            let data = try JSONSerialization.data(withJSONObject: ["style": style.rawValue,
                "adjustment": fields, "scope": scope], options: [.sortedKeys])
            return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
        func get(_ key: String) -> Entry? {
            guard let index = entries.firstIndex(where: { $0.key == key }) else { return nil }
            let entry = entries.remove(at: index)
            entries.append(entry)
            hits += 1
            return entry
        }
        func put(_ key: String, image: CIImage, mask: CIImage?) {
            let cost = image.extent.integral.width * image.extent.integral.height * 16
                + (mask.map { $0.extent.integral.width * $0.extent.integral.height * 16 } ?? 0)
            guard cost.isFinite, cost > 0, cost <= CGFloat(Self.limit) else { return }
            entries.removeAll { $0.key == key }
            entries.append(Entry(key: key, image: image, mask: mask, bytes: Int(cost)))
            while entries.count > 2 || entries.reduce(0, { $0 + $1.bytes }) > Self.limit { entries.removeFirst() }
        }
    }
    private let progress: ((String, Double) -> Void)?
    private(set) var context = PhotoImageRenderPrecision.makeContext()
    private static let device = MTLCreateSystemDefaultDevice()
    private static let scratchLimit = 512 * 1024 * 1024
    // 換掉 context 後，舊暫存要稍後才歸還；以當時的配置量為基準，避免重複更換。
    private var scratchBase = device?.currentAllocatedSize ?? 0
    private let colorSpace: CGColorSpace
    private var source: CIImage?
    private var current: Buffer?
    private var spare: Buffer?
    private static let logger = Logger(subsystem: "person.vader.PhotoStyleApp", category: "ImageProcessing")
    private static let profilesMemory = ProcessInfo.processInfo.environment["PHOTO_PROFILE_NATIVE"] == "1"
    private static let profilesTiming = ProcessInfo.processInfo.environment["PHOTO_PROFILE_TIMING"] == "1"

    init(source: CIImage, colorSpace: CGColorSpace,
         progress: ((String, Double) -> Void)? = nil) {
        self.progress = progress
        self.source = source
        self.colorSpace = colorSpace
    }

    private func inputImage() throws -> CIImage {
        if let current, let bitmap = current.image(colorSpace: colorSpace) {
            return CIImage(cgImage: bitmap).transformed(by: .init(translationX: current.bounds.minX, y: current.bounds.minY))
        }
        guard let source else { throw Failure.render }
        return source
    }

    func checkpoint() throws -> CIImage { try inputImage() }

    func restore(_ image: CIImage) {
        // CGImage provider 保有原 Buffer；後續階段的唯一持有檢查會避免覆寫快取。
        current = nil
        spare = nil
        source = image
    }

    func process(_ name: String, _ transform: (CIImage) throws -> CIImage) throws {
        try Task.checkCancellation()
        memory(name + ".begin")
        progress?(name, 0)
        let start = ProcessInfo.processInfo.systemUptime
        let result: Buffer? = try autoreleasepool {
            let input = try inputImage()
            let graph = try transform(input)
            guard graph !== input else { return nil }
            let bounds = graph.extent.integral
            // A returned CGImage retains its provider's Buffer. Reuse storage
            // only when the pipeline is its sole owner, or a later stage could
            // mutate pixels of an image that has already been handed out.
            if !isKnownUniquelyReferenced(&spare) { spare = nil }
            let destination = try spare?.resized(to: bounds) ?? Buffer(bounds: bounds)
            try render(graph, into: destination, progress: { self.progress?(name, $0) })
            return destination
        }
        if let result {
            spare = current
            current = result
            source = nil
        }
        // The graph and all temporary images above have left the pool. Complete
        // CPU readback precedes reuse of either buffer on the following stage.
        releaseScratch()
        Self.logger.debug("Stage \(name, privacy: .public): \(ProcessInfo.processInfo.systemUptime-start) seconds")
        timing(name, start: start, materialized: result != nil)
        memory(name + ".end")
        progress?(name, 1)
    }

    /// Statistics and masks must return independent values, not a graph that
    /// references a reusable input buffer.
    func inspect<T>(_ name: String, _ body: (CIImage) throws -> T) throws -> T {
        try Task.checkCancellation()
        let start = ProcessInfo.processInfo.systemUptime
        memory(name + ".begin")
        progress?(name, 0)
        let value = try autoreleasepool { try body(inputImage()) }
        releaseScratch()
        timing(name, start: start, materialized: false)
        memory(name + ".end")
        progress?(name, 1)
        return value
    }

    func finish() throws -> PhotoImage {
        defer { spare = nil; context.clearCaches() }
        if let current, let bitmap = current.image(colorSpace: colorSpace) {
            return PhotoImage(cgImage: bitmap)
        }
        guard let image = source,
              let output = PhotoImageRenderPrecision.renderedImage(from: image, context: context,
                highPrecision: false, colorSpace: colorSpace, deferred: false) else { throw Failure.render }
        return output
    }

    /// A skin mask survives several stages, but needs only one Float32 channel.
    func mask(_ image: CIImage) throws -> CIImage {
        let bounds = image.extent.integral
        _ = try Buffer.byteCount(bounds)
        let rowBytes = Int(bounds.width) * MemoryLayout<Float>.size
        var data = Data(count: rowBytes * Int(bounds.height))
        try data.withUnsafeMutableBytes { bytes in
            try render(image, bitmap: bytes.baseAddress!, rowBytes: rowBytes,
                       bounds: bounds, format: .Rf, bytesPerPixel: 4, colorSpace: nil)
        }
        return CIImage(bitmapData: data, bytesPerRow: rowBytes, size: bounds.size, format: .Rf, colorSpace: nil)
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 1, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 1, y: 0, z: 0, w: 0),
                "inputBVector": CIVector(x: 1, y: 0, z: 0, w: 0)
            ])
            .transformed(by: .init(translationX: bounds.minX, y: bounds.minY)).cropped(to: image.extent)
    }

    // Tiles bound only the scratch space within one stage. Buffer ownership and
    // stage barriers are the same whether this loop runs once or many times.
    private func render(_ image: CIImage, bitmap: UnsafeMutableRawPointer,
                        rowBytes: Int, bounds: CGRect, format: CIFormat, bytesPerPixel: Int,
                        colorSpace: CGColorSpace?,
                        progress: ((Double) -> Void)? = nil) throws {
        let width = Int(bounds.width), height = Int(bounds.height)
        let edge = 512
        let columns = (width + edge - 1) / edge
        let count = columns * ((height + edge - 1) / edge)
        func renderTile(_ index: Int) {
            let x = (index % columns) * edge, y = (index / columns) * edge
            let w = min(edge, width-x), h = min(edge, height-y)
            autoreleasepool {
                context.render(image, toBitmap: bitmap.advanced(by: y*rowBytes+x*bytesPerPixel), rowBytes: rowBytes,
                    bounds: CGRect(x: bounds.minX+CGFloat(x), y: bounds.maxY-CGFloat(y+h), width: CGFloat(w), height: CGFloat(h)),
                    format: format, colorSpace: colorSpace)
            }
        }
        // Metal parallelizes pixels within the stage. Concurrent CPU tile
        // submissions showed no speedup, so keep scratch usage bounded here.
        for index in 0..<count {
            try Task.checkCancellation()
            renderTile(index)
            limitScratch()
            progress?(Double(index + 1) / Double(count))
        }
    }

    private func render(_ image: CIImage, into buffer: Buffer, progress: ((Double) -> Void)?) throws {
        try render(image, bitmap: buffer.pixels, rowBytes: buffer.rowBytes, bounds: buffer.bounds,
                   format: .RGBAf, bytesPerPixel: 16, colorSpace: colorSpace, progress: progress)
    }

    /// Core Image 為每種圖塊取樣範圍各留一批貼圖，約一秒後才回收；大圖的單一階段可累積逾 1 GiB。
    /// 超過上限就換新的 context，讓整批暫存立即釋放。運算圖、圖塊與精度設定都不變，像素不受影響。
    private func limitScratch() {
        guard let allocated = Self.device?.currentAllocatedSize else { return }
        scratchBase = min(scratchBase, allocated)
        guard allocated - scratchBase > Self.scratchLimit else { return }
        context = PhotoImageRenderPrecision.makeContext()
        scratchBase = allocated
    }

    private func releaseScratch() {
        context.clearCaches()
        limitScratch()
        // 大型緩衝區釋放後仍留在 libmalloc 的空區塊快取；預覽尺寸很小，不必每個階段歸還。
        if let current, current.byteSize > Cache.limit { malloc_zone_pressure_relief(nil, 0) }
    }

    // 效能診斷寫入 stderr，避免污染 Go 與原生引擎之間的 JSONL 契約。
    private func timing(_ stage: String, start: TimeInterval, materialized: Bool) {
        guard Self.profilesTiming else { return }
        let row: [String: Any] = ["stage": stage,
            "milliseconds": (ProcessInfo.processInfo.systemUptime - start) * 1000,
            "materialized": materialized]
        if let data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]) {
            FileHandle.standardError.write(Data("TIMING ".utf8) + data + Data("\n".utf8))
        }
    }

    private func memory(_ stage: String) {
        guard Self.profilesMemory else { return }
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return }
        let row: [String: Any] = ["stage": stage, "uptime": ProcessInfo.processInfo.systemUptime,
            "footprint": info.phys_footprint, "resident": info.resident_size, "processPeak": info.ledger_phys_footprint_peak]
        if let data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]),
           let text = String(data: data, encoding: .utf8) { print("STAGE " + text) }
    }

    private enum Failure: Error { case render, invalidSize }

    private final class Buffer {
        fileprivate let pixels: UnsafeMutableRawPointer
        private let capacity: Int
        fileprivate var bounds: CGRect
        fileprivate var rowBytes: Int { Int(bounds.width) * 16 }
        fileprivate var byteSize: Int { capacity }

        init(bounds: CGRect) throws {
            let size = try Self.byteCount(bounds)
            guard let pixels = malloc(size) else { throw Failure.render }
            self.pixels = pixels; capacity = size; self.bounds = bounds
        }
        deinit { free(pixels) }
        fileprivate static func byteCount(_ bounds: CGRect) throws -> Int {
            guard !bounds.isEmpty, !bounds.isInfinite,
                  [bounds.minX,bounds.minY,bounds.width,bounds.height].allSatisfy(\.isFinite),
                  bounds.width < CGFloat(Int.max/16), bounds.height < CGFloat(Int.max)/bounds.width/16 else { throw Failure.invalidSize }
            return Int(bounds.width) * Int(bounds.height) * 16
        }
        func resized(to bounds: CGRect) throws -> Buffer {
            if try Self.byteCount(bounds) <= capacity { self.bounds = bounds; return self }
            return try Buffer(bounds: bounds)
        }
        func image(colorSpace: CGColorSpace) -> CGImage? {
            let owner = Unmanaged.passRetained(self).toOpaque()
            guard let provider = CGDataProvider(dataInfo: owner, data: pixels, size: rowBytes * Int(bounds.height),
                releaseData: { owner, _, _ in
                    if let owner { Unmanaged<Buffer>.fromOpaque(owner).release() }
                }) else { Unmanaged<Buffer>.fromOpaque(owner).release(); return nil }
            return CGImage(width: Int(bounds.width), height: Int(bounds.height), bitsPerComponent: 32,
                bitsPerPixel: 128, bytesPerRow: rowBytes, space: colorSpace,
                bitmapInfo: [.floatComponents, .byteOrder32Little, CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)],
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        }
    }
}
