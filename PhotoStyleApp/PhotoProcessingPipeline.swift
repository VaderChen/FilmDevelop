import CoreImage
import CoreVideo
import Foundation
import OSLog
import CryptoKit
import IOSurface
import Metal
import PhotoStyleShared

/// A stage that samples far-away pixels reads a completed bitmap and writes the
/// other buffer. No stage may retain an input image/graph after its closure
/// returns. This prevents an HDR/mask branch from replaying the entire history
/// of preceding filters.
/// 階段的結果先保留為運算圖；下一階段若只讀附近像素（local）就接在同一次算圖，
/// 省去整張 FP32 影像的讀回與上傳。其餘情況先落地成點陣，行為與逐階段算圖相同。
final class PhotoProcessingPipeline {
    /// 工作階段由單一原生工作者依序呼叫；只保留已完成的 FP32 階段。
    final class Cache {
        struct Entry {
            let key: String
            let image: CIImage
            let mask: CIImage?
            var skinMask: CIImage? = nil
            let bytes: Int
        }
        /// film：底片成像前（乳劑、顯影與藥水完成）；look：底片成像與膚色完成，進入色調之前。
        struct Keys { let film: String, look: String }
        private var entries: [Entry] = []
        private var previousFilmKey = ""
        static let limit = 128 * 1024 * 1024
        private(set) var hits = 0

        // 只在底片成像之後讀取的欄位。乳劑、顯影或曝光若開始使用其中任何一項，須先移出此清單。
        static let filmLookFields: Set<String> = ["skinWhitening", "skinSmoothing", "skinWarmth", "sourceToneZones",
            "shadowIntensity", "midtoneIntensity", "highlightIntensity", "shadowWarmth", "midtoneWarmth", "highlightWarmth"]
        // 掃描來源不在內：過期的灰霧在乳劑捕光之前加入，扣除多少取決於直接掃描或印相。
        static let filmLookEffects: Set<String> = ["layer_response", "coupler_amount", "coupler_radius", "interimage_amount", "layer_calibration", "color_revision",
            "monochrome_filter", "monochrome_filter_strength", "print_contrast", "print_illuminant", "view_illuminant",
            "scanner_profile", "scanner_illuminant", "scan_exposure", "scan_contrast", "scan_saturation",
            "scan_density_correction", "scan_dodging", "scan_balance", "scan_sharpness", "film_dust", "film_scratches", "dust_pattern", "scan_flare", "scan_midtone_warmth", "scan_highlight_warmth",
            "paper_profile", "paper_white", "paper_scatter", "paper_density_offset", "silver_retention"]

        /// adjustsSkin 決定前段是否建立膚色遮罩；膚色強度本身只影響後段。
        func keys(style: PhotoStyle, adjustment: StyleAdjustment, adjustsSkin: Bool, scope: String) throws -> Keys {
            let encoder = JSONEncoder()
            var fields = try JSONSerialization.jsonObject(with: encoder.encode(adjustment)) as! [String: Any]
            // 僅排除確定在 tone 階段之後讀取的欄位；新增欄位預設使快取失效。
            for field in ["brightness", "contrast", "vibrance", "saturation", "hdrAmount", "hdrToneCurve",
                          "vignette", "devignette", "backgroundBlur", "frameEnabled", "frameStyle", "dateEnabled", "dateStyle", "dateSource"] {
                // 修訂後的消除暗角在最前面的階段完成，改變時不能沿用快取。
                if field == "devignette", adjustment.filmEffects.revised { continue }
                fields.removeValue(forKey: field)
            }
            // 相片調色與正片染色是最後的影像階段，兩段快取都不受影響。
            if var effects = fields["filmEffects"] as? [String: Any] {
                for field in ["print_toner", "toner_amount", "base_tint", "base_tint_amount"] { effects.removeValue(forKey: field) }
                fields["filmEffects"] = effects
            }
            func digest(_ stage: String, _ fields: [String: Any]) throws -> String {
                let data = try JSONSerialization.data(withJSONObject: ["style": style.rawValue, "stage": stage,
                    "adjustsSkin": adjustsSkin, "adjustment": fields, "scope": scope], options: [.sortedKeys])
                return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            }
            let look = try digest("look", fields)
            fields = fields.filter { !Self.filmLookFields.contains($0.key) }
            if let effects = fields["filmEffects"] as? [String: Any] {
                fields["filmEffects"] = effects.filter { !Self.filmLookEffects.contains($0.key) }
            }
            return try Keys(film: digest("film", fields), look: look)
        }

        /// 拖曳大小的中間圖一律保留；較大的圖只在連續調整底片成像之後的參數時才值得多占一份。
        func putFilm(_ keys: Keys, from pipeline: PhotoProcessingPipeline, mask: CIImage?, skinMask: CIImage?) throws {
            defer { previousFilmKey = keys.film }
            let bytes = pipeline.extent.width * pipeline.extent.height * 16
            guard previousFilmKey == keys.film || bytes <= 16 * 1024 * 1024 else { return }
            try put(keys.film, from: pipeline, mask: mask, skinMask: skinMask)
        }
        func get(_ key: String) -> Entry? {
            guard let index = entries.firstIndex(where: { $0.key == key }) else { return nil }
            let entry = entries.remove(at: index)
            entries.append(entry)
            hits += 1
            return entry
        }
        /// 確定保存才建立影像；否則多出的參照會使流程無法重用整張 FP32 緩衝區。
        /// keeping 指定的項目不會被擠掉；兩者放不下時不存新的一份，因為重算底片成像遠比重算乳劑便宜。
        func put(_ key: String, from pipeline: PhotoProcessingPipeline, mask: CIImage?, skinMask: CIImage? = nil, keeping kept: String? = nil) throws {
            let cost = pipeline.extent.width * pipeline.extent.height * 16
                + (mask.map { $0.extent.integral.width * $0.extent.integral.height * 16 } ?? 0)
                + (skinMask.map { $0.extent.integral.width * $0.extent.integral.height * 4 } ?? 0)
            guard cost.isFinite, cost > 0, cost <= CGFloat(Self.limit) else { return }
            if let kept, kept != key, let entry = entries.first(where: { $0.key == kept }), entry.bytes + Int(cost) > Self.limit { return }
            entries.removeAll { $0.key == key }
            entries.append(Entry(key: key, image: try pipeline.checkpoint(), mask: mask, skinMask: skinMask, bytes: Int(cost)))
            while entries.count > 4 || entries.reduce(0, { $0 + $1.bytes }) > Self.limit {
                entries.remove(at: entries.firstIndex { $0.key != key && $0.key != kept } ?? 0)
            }
        }
    }
    private let progress: ((String, Double) -> Void)?
    private(set) var context = PhotoImageRenderPrecision.makeContext()
    private static let device = PhotoImageRenderPrecision.device
    /// 圖塊越大越快，暫存也越多；同時兩塊讓 CPU 建立下一塊時 GPU 不必等待。
    /// 6048×4032 匯出實測：512 較慢，1024 的峰值多約 270 MiB 而只快約 2%。
    static let tileEdge = 768
    /// 旋轉與液化由 GPU 硬體內插，取樣位置的進位會隨圖塊邊界改變，硬邊旁的暗部因此略有出入。
    /// 固定大小，讓既有照片的裁切結果不隨 tileEdge 調整而變。
    static let geometryTileEdge = 512
    private static let tilesInFlight = 2
    private static let scratchLimit = 512 * 1024 * 1024
    // 換掉 context 後，舊暫存要稍後才歸還；以當時的配置量為基準，避免重複更換。
    private var scratchBase = device?.currentAllocatedSize ?? 0
    /// 成品的色彩空間。中間階段一律存成線性，JPEG 等來源不必在每個階段來回換算轉換曲線。
    private let colorSpace: CGColorSpace
    private static let linearSpace = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private var source: CIImage?
    private var current: Buffer?
    private var storage: Storage?
    private var pending: (image: CIImage, name: String, tileEdge: Int)?
    private static let logger = Logger(subsystem: "person.vader.PhotoStyleApp", category: "ImageProcessing")
    private static let profilesMemory = ProcessInfo.processInfo.environment["PHOTO_PROFILE_NATIVE"] == "1"
    private static let profilesTiming = ProcessInfo.processInfo.environment["PHOTO_PROFILE_TIMING"] == "1"

    /// pixels 是 source 所指的同一份點陣；有提供時，直接計算的階段不必先複製一次。
    init(source: CIImage, colorSpace: CGColorSpace, pixels: PhotoSharedPixels? = nil,
         progress: ((String, Double) -> Void)? = nil) {
        self.progress = progress
        self.colorSpace = colorSpace
        if let pixels, CVPixelBufferGetIOSurface(pixels.buffer) != nil {
            current = Buffer(pixels: pixels.buffer, bounds: source.extent, colorSpace: pixels.colorSpace)
        } else {
            self.source = source
        }
    }

    private func inputImage() throws -> CIImage {
        if let pending { return pending.image }
        if let current, let image = current.image() {
            return image.transformed(by: .init(translationX: current.bounds.minX, y: current.bounds.minY))
        }
        guard let source else { throw Failure.render }
        return source
    }

    func checkpoint() throws -> CIImage {
        try settle()
        return try inputImage()
    }
    var extent: CGRect { (pending?.image.extent ?? current?.bounds ?? source?.extent ?? .zero).integral }

    func restore(_ image: CIImage) {
        pending = nil
        current = nil
        source = image
    }

    /// local 表示這個階段的每個輸出像素只讀取附近的輸入。標示錯誤只影響速度，不影響數值。
    func process(_ name: String, local: Bool = false, tileEdge: Int = PhotoProcessingPipeline.tileEdge, _ transform: (CIImage) throws -> CIImage) throws {
        try Task.checkCancellation()
        if !local { try settle() }
        memory(name + ".begin")
        progress?(name, 0)
        let start = ProcessInfo.processInfo.systemUptime
        try autoreleasepool {
            let input = try inputImage()
            let graph = try transform(input)
            guard graph !== input else { return }
            pending = (graph, name, tileEdge)
        }
        Self.timing(name, start: start, materialized: false)
        memory(name + ".end")
        if pending?.name != name { progress?(name, 1) }
    }

    /// 直接在點陣上計算一個階段。沒有對應的運算或計算失敗時傳回 false，影像不變，由呼叫端改用運算圖。
    func process(_ name: String, metal: PhotoFilmMetalStage.Pass?) throws -> Bool {
        guard let metal, let device = Self.device else { return false }
        try Task.checkCancellation()
        try settle()
        if current?.isLinear != true {
            pending = (try inputImage(), name, Self.tileEdge)
            try settle()
        }
        guard let input = current, input.isLinear else { return false }
        memory(name + ".begin")
        progress?(name, 0)
        let start = ProcessInfo.processInfo.systemUptime
        // 階段內建立的影像檢視要立即釋放；留到之後才釋放的話，緩衝池會以為輸入仍在使用而多配置一整張。
        let result: Buffer? = try autoreleasepool {
            let output = try buffer(for: input.bounds, colorSpace: Self.linearSpace)
            let done = try input.withMemory(device: device, readOnly: true) { source in
                try output.withMemory(device: device, readOnly: false) { metal(source, $0) }
            }
            return done == true ? output : nil
        }
        guard let result else { return false }
        current = result
        releaseScratch()
        Self.timing(name, start: start, materialized: true)
        memory(name + ".settled")
        progress?(name, 1)
        return true
    }

    /// 將尚未計算的階段算成點陣。
    private func settle(final: Bool = false) throws {
        guard let name = pending?.name else { return }
        let start = ProcessInfo.processInfo.systemUptime
        let result: Buffer = try autoreleasepool {
            let graph = pending!.image
            let bounds = graph.extent.integral
            // 緩衝池只重用已無任何影像或 GPU 工作持有的記憶體；交給快取的
            // 階段成品仍被持有，因此不會被後續階段覆寫。
            let destination = try buffer(for: bounds, colorSpace: final ? colorSpace : Self.linearSpace)
            try render(graph, into: destination, tileEdge: pending!.tileEdge, progress: { self.progress?(name, $0) })
            pending = nil
            return destination
        }
        current = result
        source = nil
        // The graph and all temporary images above have left the pool. Complete
        // CPU readback precedes reuse of either buffer on the following stage.
        releaseScratch()
        Self.logger.debug("Stage \(name, privacy: .public): \(ProcessInfo.processInfo.systemUptime-start) seconds")
        Self.timing(name, start: start, materialized: true)
        memory(name + ".settled")
        progress?(name, 1)
    }

    /// Statistics and masks must return independent values, not a graph that
    /// references a reusable input buffer.
    func inspect<T>(_ name: String, _ body: (CIImage) throws -> T) throws -> T {
        try Task.checkCancellation()
        try settle()
        let start = ProcessInfo.processInfo.systemUptime
        memory(name + ".begin")
        progress?(name, 0)
        let value = try autoreleasepool { try body(inputImage()) }
        releaseScratch()
        Self.timing(name, start: start, materialized: false)
        memory(name + ".end")
        progress?(name, 1)
        return value
    }

    func finish() throws -> PhotoImage {
        defer { storage = nil; context.clearCaches() }
        try settle(final: true)
        if let current, current.colorSpace.name != colorSpace.name {
            // 最後一個有作用的階段已存成線性，補上一次色彩空間轉換。
            pending = (try inputImage(), "output", Self.tileEdge)
            try settle(final: true)
        }
        if let current, let pixels = PhotoSharedPixels(buffer: current.pixels, colorSpace: colorSpace, shouldInterpolate: false) {
            var result = PhotoImage(cgImage: pixels.cgImage)
            result.sharedPixels = pixels
            return result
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
    private func forEachTile(in bounds: CGRect, edge: Int, progress: ((Double) -> Void)?,
                             _ body: (_ tile: CGRect, _ column: Int, _ row: Int) throws -> Void) throws {
        let width = Int(bounds.width), height = Int(bounds.height)
        let columns = (width + edge - 1) / edge
        let count = columns * ((height + edge - 1) / edge)
        for index in 0..<count {
            try Task.checkCancellation()
            let x = (index % columns) * edge, y = (index / columns) * edge
            let w = min(edge, width-x), h = min(edge, height-y)
            try autoreleasepool {
                try body(CGRect(x: bounds.minX+CGFloat(x), y: bounds.maxY-CGFloat(y+h), width: CGFloat(w), height: CGFloat(h)), x, y)
            }
            limitScratch()
            progress?(Double(index + 1) / Double(count))
        }
    }

    private func render(_ image: CIImage, bitmap: UnsafeMutableRawPointer,
                        rowBytes: Int, bounds: CGRect, format: CIFormat, bytesPerPixel: Int,
                        colorSpace: CGColorSpace?, tileEdge: Int = PhotoProcessingPipeline.tileEdge,
                        progress: ((Double) -> Void)? = nil) throws {
        try forEachTile(in: bounds, edge: tileEdge, progress: progress) { tile, x, y in
            context.render(image, toBitmap: bitmap.advanced(by: y*rowBytes+x*bytesPerPixel), rowBytes: rowBytes,
                bounds: tile, format: format, colorSpace: colorSpace)
        }
    }

    private func render(_ image: CIImage, into buffer: Buffer, tileEdge: Int, progress: ((Double) -> Void)?) throws {
        let pixels = buffer.pixels
        guard CVPixelBufferLockBaseAddress(pixels, []) == kCVReturnSuccess else { throw Failure.render }
        defer { CVPixelBufferUnlockBaseAddress(pixels, []) }
        guard let base = CVPixelBufferGetBaseAddress(pixels) else { throw Failure.render }
        let rowBytes = CVPixelBufferGetBytesPerRow(pixels)
        // 每塊各用一張只涵蓋該範圍的貼圖，指向成品記憶體的對應位置。若直接以整張成品為目標，
        // GPU 每算一塊都要載入並存回整張影像，小圖塊的時間幾乎都花在這裡。
        // 沒有 Metal 或影像超過貼圖尺寸上限時改用點陣算圖，數值相同。
        guard let surface = CVPixelBufferGetIOSurface(pixels)?.takeUnretainedValue(), let device = Self.device,
              let memory = device.makeBuffer(bytesNoCopy: base, length: IOSurfaceGetAllocSize(surface), options: .storageModeShared) else {
            return try render(image, bitmap: base, rowBytes: rowBytes, bounds: buffer.bounds,
                              format: .RGBAf, bytesPerPixel: 16, colorSpace: buffer.colorSpace, tileEdge: tileEdge, progress: progress)
        }
        var tasks: [CIRenderTask] = []
        defer { for task in tasks { _ = try? task.waitUntilCompleted() } }
        try forEachTile(in: buffer.bounds, edge: tileEdge, progress: progress) { tile, x, y in
            if tasks.count >= Self.tilesInFlight { _ = try tasks.removeFirst().waitUntilCompleted() }
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float,
                width: Int(tile.width), height: Int(tile.height), mipmapped: false)
            descriptor.storageMode = .shared
            descriptor.usage = [.renderTarget, .shaderRead, .shaderWrite]
            guard let texture = memory.makeTexture(descriptor: descriptor, offset: y * rowBytes + x * 16, bytesPerRow: rowBytes) else { throw Failure.render }
            let destination = CIRenderDestination(mtlTexture: texture, commandBuffer: nil)
            destination.colorSpace = buffer.colorSpace
            destination.alphaMode = .premultiplied
            destination.isFlipped = true
            tasks.append(try context.startTask(toRender: image, from: tile, to: destination, at: .zero))
        }
        while !tasks.isEmpty { _ = try tasks.removeFirst().waitUntilCompleted() }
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
        if extent.width * extent.height * 16 > CGFloat(Cache.limit) { malloc_zone_pressure_relief(nil, 0) }
    }

    // 效能診斷寫入 stderr，避免污染 Go 與原生引擎之間的 JSONL 契約。
    static func timing(_ stage: String, start: TimeInterval, materialized: Bool) {
        guard profilesTiming else { return }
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

    private struct Buffer {
        let pixels: CVPixelBuffer
        let bounds: CGRect
        let colorSpace: CGColorSpace
        var isShared: Bool { CVPixelBufferGetIOSurface(pixels) != nil }
        var isLinear: Bool { isShared && colorSpace.name == PhotoProcessingPipeline.linearSpace.name }

        /// 讓 Metal 直接讀寫這份點陣；不是共用記憶體時傳回 nil。
        func withMemory<T>(device: MTLDevice, readOnly: Bool, _ body: (PhotoMetalPixels) throws -> T) rethrows -> T? {
            let flags: CVPixelBufferLockFlags = readOnly ? .readOnly : []
            guard let surface = CVPixelBufferGetIOSurface(pixels)?.takeUnretainedValue(),
                  CVPixelBufferLockBaseAddress(pixels, flags) == kCVReturnSuccess else { return nil }
            defer { CVPixelBufferUnlockBaseAddress(pixels, flags) }
            guard let base = CVPixelBufferGetBaseAddress(pixels), let image = image(),
                  let memory = device.makeBuffer(bytesNoCopy: base, length: IOSurfaceGetAllocSize(surface), options: .storageModeShared) else { return nil }
            return try body(PhotoMetalPixels(memory: memory, image: image, width: Int(bounds.width), height: Int(bounds.height),
                                             rowBytes: CVPixelBufferGetBytesPerRow(pixels)))
        }

        static func byteCount(_ bounds: CGRect) throws -> Int {
            guard !bounds.isEmpty, !bounds.isInfinite,
                  [bounds.minX,bounds.minY,bounds.width,bounds.height].allSatisfy(\.isFinite),
                  bounds.width < CGFloat(Int.max/16), bounds.height < CGFloat(Int.max)/bounds.width/16 else { throw Failure.invalidSize }
            return Int(bounds.width) * Int(bounds.height) * 16
        }
        func image() -> CIImage? {
            if isShared { return CIImage(cvPixelBuffer: pixels, options: [.colorSpace: colorSpace]) }
            return PhotoSharedPixels(buffer: pixels, colorSpace: colorSpace, shouldInterpolate: false).map { CIImage(cgImage: $0.cgImage) }
        }
    }

    private struct Storage {
        let size: CGSize
        let pool: CVPixelBufferPool
    }

    private func buffer(for bounds: CGRect, colorSpace: CGColorSpace) throws -> Buffer {
        _ = try Buffer.byteCount(bounds)
        if storage?.size != bounds.size {
            var pool: CVPixelBufferPool?
            CVPixelBufferPoolCreate(nil, nil, PhotoSharedPixels.attributes(width: Int(bounds.width), height: Int(bounds.height)) as CFDictionary, &pool)
            guard let pool else { throw Failure.render }
            storage = Storage(size: bounds.size, pool: pool)
        }
        var pixels: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, storage!.pool, &pixels)
        guard let pixels else { throw Failure.render }
        return Buffer(pixels: pixels, bounds: bounds, colorSpace: colorSpace)
    }
}
