import CoreImage
import CoreImage.CIFilterBuiltins
import CoreML
import PhotoStyleShared
import AppKit
#if canImport(Vision)
import Vision
#endif

/// 一次完整渲染的來源。匯出只算一次，取用後即交出所有權，第一個階段完成時便能釋放整張解碼影像；
/// 預覽會重複使用同一張來源，維持共用持有。
final class PhotoRenderSource {
    private var image: PhotoImage?
    private let releasesAfterUse: Bool
    private var second: PhotoSecondExposure?

    init(_ image: PhotoImage, releasesAfterUse: Bool = false, second: PhotoSecondExposure? = nil) {
        self.image = image
        self.releasesAfterUse = releasesAfterUse
        self.second = second
    }

    /// 重複曝光的第二張照片，與主照片同時交出。
    fileprivate func takeSecond(isLast: Bool) -> PhotoSecondExposure? {
        defer { if releasesAfterUse && isLast { second = nil } }
        return second
    }

    /// 原片使用解碼器預設顯影；底片仍取線性 RAW。後續調整與匯出共用此入口。
    fileprivate func take(for style: PhotoStyle, isLast: Bool) -> PhotoImage {
        guard let image else { preconditionFailure("來源已交出") }
        if releasesAfterUse {
            if isLast { self.image = nil } else { self.image?.cameraOriginal = nil }
        }
        return style == .original ? image.originalRendering : image.keeping(.sceneLinear)
    }

    /// 貼片保存線性像素；「原圖」改用相機顯影時一併換算顏色。須在取用來源之前呼叫。
    fileprivate func adapted(_ patches: [PhotoRepairPatch], for style: PhotoStyle, context: CIContext) -> [PhotoRepairPatch] {
        guard style == .original, let image else { return patches }
        return PhotoStyleProcessor.adapted(patches, to: image, context: context)
    }
}

enum PhotoStyleProcessor {
    private static let context = PhotoImageRenderPrecision.makeContext()

    fileprivate static func adapted(_ patches: [PhotoRepairPatch], to image: PhotoImage, context: CIContext) -> [PhotoRepairPatch] {
        guard patches.contains(where: \.isDetailed), image.requiresRAWDisplayMapping, let display = image.cameraOriginal, let bitmap = image.cgImage, display !== bitmap,
              let linear = CIImage(image: image.keeping(.sceneLinear)), let camera = CIImage(image: image.originalRendering) else { return patches }
        return autoreleasepool {
            PhotoRepairPatch.adapted(patches, linear: linear.oriented(forExifOrientation: image.cgImageOrientation),
                display: camera.oriented(forExifOrientation: image.cgImageOrientation), context: context)
        }
    }

    static func repairedSource(_ image: PhotoImage, patches: [PhotoRepairPatch]) -> PhotoImage {
        guard !patches.isEmpty, let ci = CIImage(image: image) else { return image }
        let output = PhotoRepairPatch.applying(patches, to: ci.oriented(forExifOrientation: image.cgImageOrientation))
        var result = PhotoImageRenderPrecision.renderedImage(from: output, context: context, preserving: image) ?? image
        if image.cameraOriginal != nil {
            result.cameraOriginal = repairedSource(image.originalRendering, patches: adapted(patches, to: image, context: context)).cgImage
        }
        return result
    }

    /// 分析用的合成影像；算圖流程另在第一個階段合成。
    static func exposed(_ image: PhotoImage, with second: PhotoSecondExposure) -> PhotoImage {
        guard let ci = CIImage(image: image) else { return image }
        var result = PhotoImageRenderPrecision.renderedImage(from: second.exposing(ci.oriented(forExifOrientation: image.cgImageOrientation), sceneReferred: image.requiresRAWDisplayMapping),
            context: context, preserving: image) ?? image
        if image.cameraOriginal != nil { result.cameraOriginal = exposed(image.originalRendering, with: second).cgImage }
        return result
    }

    static var canDetectSubjectMask: Bool {
        PhotoSubjectMaskGenerator.isAvailable
    }

    static func detectSubjectMask(for image: PhotoImage) -> CIImage? {
        guard let ciImage = CIImage(image: image) else {
            return nil
        }
        let oriented = ciImage.oriented(forExifOrientation: image.cgImageOrientation)
        let prepared = image.requiresRAWDisplayMapping
            ? PhotoRAWDynamicRangeProcessor.prepareForDisplayAdjustments(oriented)
            : oriented
        return makeSubjectMask(from: prepared, extent: prepared.extent)
    }

    static func apply(
        style: PhotoStyle,
        adjustment: StyleAdjustment,
        to image: PhotoImage,
        subjectMask: CIImage? = nil,
        shouldDetectSubjectMask: Bool = true,
        repairPatches: [PhotoRepairPatch] = [],
        liquify: PhotoLiquifyMesh? = nil,
        isPreview: Bool = false,
        progress: (@Sendable (Double) -> Void)? = nil
    ) -> PhotoImage {
        (try? render(style: style, adjustment: adjustment, to: image, subjectMask: subjectMask,
            shouldDetectSubjectMask: shouldDetectSubjectMask, repairPatches: repairPatches, liquify: liquify,
            isPreview: isPreview, progress: progress, compute: PhotoNativeComputeProvider())) ?? image
    }

    /// 低於基準強度的底片由原片與底片混合而成，須同時具備兩份顯影。
    private static func blendsWithOriginal(style: PhotoStyle, adjustment: StyleAdjustment) -> Bool {
        style.filmStock.map { adjustment.intensity < $0.strengthAnchor } ?? false
    }

    /// 單次渲染實際會讀取的 RAW 顯影；條件與 render 的分支一致。
    static func requiredRendition(style: PhotoStyle, adjustment: StyleAdjustment, repaired: Bool) -> PhotoRAWRendition {
        // 修補貼片保存線性像素，要換算成相機顯影須同時具備兩份。
        if style == .original { return repaired ? .all : .cameraDisplay }
        return blendsWithOriginal(style: style, adjustment: adjustment) ? .all : .sceneLinear
    }

    static func render(
        style: PhotoStyle,
        adjustment: StyleAdjustment,
        to image: PhotoImage,
        subjectMask: CIImage? = nil,
        shouldDetectSubjectMask: Bool = true,
        repairPatches: [PhotoRepairPatch] = [],
        liquify: PhotoLiquifyMesh? = nil,
        isPreview: Bool = false,
        isLive: Bool = false,
        progress: (@Sendable (Double) -> Void)? = nil,
        compute: any PhotoComputeProvider,
        cache: PhotoProcessingPipeline.Cache? = nil,
        cacheScope: String = ""
    ) throws -> PhotoImage {
        try render(style: style, adjustment: adjustment, from: PhotoRenderSource(image), subjectMask: subjectMask,
            shouldDetectSubjectMask: shouldDetectSubjectMask, repairPatches: repairPatches, liquify: liquify,
            isPreview: isPreview, isLive: isLive, progress: progress, compute: compute, cache: cache, cacheScope: cacheScope)
    }

    static func render(
        style: PhotoStyle,
        adjustment: StyleAdjustment,
        from source: PhotoRenderSource,
        subjectMask: CIImage? = nil,
        shouldDetectSubjectMask: Bool = true,
        repairPatches: [PhotoRepairPatch] = [],
        liquify: PhotoLiquifyMesh? = nil,
        isPreview: Bool = false,
        isLive: Bool = false,
        progress: (@Sendable (Double) -> Void)? = nil,
        compute: any PhotoComputeProvider,
        cache: PhotoProcessingPipeline.Cache? = nil,
        cacheScope: String = ""
    ) throws -> PhotoImage {
        guard blendsWithOriginal(style: style, adjustment: adjustment) else {
            return try applyPipeline(style: style, adjustment: adjustment, from: source, isLastUse: true,
                subjectMask: subjectMask, shouldDetectSubjectMask: shouldDetectSubjectMask,
                repairPatches: repairPatches, liquify: liquify, isPreview: isPreview, isLive: isLive, progress: progress, compute: compute, cache: cache, cacheScope: cacheScope)
        }

        // Re-anchor only the lower part of film strength. The stock's anchor
        // and every value above it still run the identical pipeline above.
        let anchor = style.filmStock?.strengthAnchor ?? 50
        let amount = max(0, adjustment.intensity) / anchor
        var originalAdjustment = StyleAdjustment.default(for: .original)
        originalAdjustment.cropAspectRatio = adjustment.cropAspectRatio
        originalAdjustment.cropRotation = adjustment.cropRotation
        originalAdjustment.cropScale = adjustment.cropScale
        originalAdjustment.cropWidth = adjustment.cropWidth
        originalAdjustment.cropHeight = adjustment.cropHeight
        originalAdjustment.cropHorizontalPosition = adjustment.cropHorizontalPosition
        originalAdjustment.cropVerticalPosition = adjustment.cropVerticalPosition
        originalAdjustment.frameEnabled = false
        originalAdjustment.dateEnabled = false
        // 修訂後的風格強度只淡化底片；使用者的曝光、白平衡等修正在原片上同樣完整保留。
        if adjustment.filmEffects.revised { originalAdjustment.copyCorrections(from: adjustment) }
        let locatesSubject = adjustment.filmEffects.revised && shouldDetectSubjectMask
            && [adjustment.skinWhitening, adjustment.skinSmoothing, abs(adjustment.skinWarmth), adjustment.backgroundBlur].contains { $0 > 0.5 }
        let original = try applyPipeline(style: .original, adjustment: originalAdjustment, from: source, isLastUse: amount <= 0,
            subjectMask: subjectMask, shouldDetectSubjectMask: locatesSubject,
            repairPatches: repairPatches, liquify: liquify, isPreview: isPreview, isLive: isLive,
            progress: progress.map { report in
                { @Sendable fraction in report(fraction * (amount > 0 ? 0.15 : 0.99)) }
            }, compute: compute, cache: cache, cacheScope: cacheScope)
        guard amount > 0 else {
            let output = renderDecorations(on: original, adjustment: adjustment)
            progress?(1)
            return output
        }

        var filmAdjustment = adjustment
        filmAdjustment.intensity = anchor
        filmAdjustment.frameEnabled = false
        filmAdjustment.dateEnabled = false
        let film = try applyPipeline(style: style, adjustment: filmAdjustment, from: source, isLastUse: true,
            subjectMask: subjectMask, shouldDetectSubjectMask: shouldDetectSubjectMask,
            repairPatches: repairPatches, liquify: liquify, isPreview: isPreview, isLive: isLive,
            progress: progress.map { report in
                { @Sendable fraction in report(0.15 + fraction * 0.84) }
            }, compute: compute, cache: cache, cacheScope: cacheScope)
        guard let originalCI = CIImage(image: original), let filmCI = CIImage(image: film),
              let mixed = PhotoImageRenderPrecision.renderedImage(
                from: PhotoImageEffectsProcessor.blend(filmCI, with: originalCI, opacity: amount, exact: adjustment.filmEffects.revised)
                    .cropped(to: filmCI.extent), context: context,
                highPrecision: false, colorSpace: film.cgImage?.colorSpace, deferred: false) else { return renderDecorations(on: film, adjustment: adjustment) }
        // Both renders share original-image crop/repair coordinates. Decorations
        // are applied once after blending so the frame and date do not fade.
        let output = renderDecorations(on: mixed, adjustment: adjustment)
        progress?(1)
        return output
    }

    /// 後段只需要的來源資訊。整張來源交給流程，第一個階段完成即可釋放。
    private struct PipelineInput {
        let extent: CGRect
        let requiresRAWDisplayMapping: Bool
        let depth: DepthSource?
    }

    /// 背景模糊以原始座標的來源推論深度。推論完成便放開來源，不必讓整張原圖留到最後的模糊階段。
    private final class DepthSource {
        private var source: (image: CIImage, bitmap: CGImage?)?
        private var resolved: (depth: CIImage?, mask: CIImage?)?
        init(image: CIImage, bitmap: CGImage?) { source = (image, bitmap) }

        func resolve(_ body: (CIImage, CGImage?) throws -> (depth: CIImage?, mask: CIImage?)) throws -> (depth: CIImage?, mask: CIImage?) {
            if let resolved { return resolved }
            guard let source else { return (nil, nil) }
            let value = try autoreleasepool { try body(source.image, source.bitmap) }
            resolved = value
            self.source = nil
            return value
        }
    }

    private static func applyPipeline(
        style: PhotoStyle,
        adjustment: StyleAdjustment,
        from renderSource: PhotoRenderSource,
        isLastUse: Bool,
        subjectMask: CIImage? = nil,
        shouldDetectSubjectMask: Bool = true,
        repairPatches: [PhotoRepairPatch] = [],
        liquify: PhotoLiquifyMesh? = nil,
        isPreview: Bool = false,
        isLive: Bool = false,
        progress: (@Sendable (Double) -> Void)? = nil,
        compute: any PhotoComputeProvider,
        cache: PhotoProcessingPipeline.Cache? = nil,
        cacheScope: String = ""
    ) throws -> PhotoImage {
        let stages = ["physical-input", "input-calibration", "subject-mask", "skin-mask",
                      "skin-white-balance", "white-balance", "sensor-denoise", "digital-exposure", "luminance-exposure", "emulsion-blur", "light-scatter", "emulsion",
                      "development", "developer-chemistry", "raw-display-mapping", "film-look", "film-dust", "lab-scan", "scan-sharpness", "skin-enhancement", "tone",
                      "tone-zones", "hdr", "crop-vignette", "depth-blur", "monochrome", "output-tone", "scanner", "print-toning"]
        var prepared: (pipeline: PhotoProcessingPipeline, input: PipelineInput)?
        // 「自然色彩」依原圖自動修正曝光與白平衡，換算成既有的調整。AI 分析過的照片由 AI 決定，不再疊加。
        var automatic: PhotoAutoCorrection?
        let correctsAutomatically = style == .autoDetection && adjustment.filmEffects.refined && adjustment.sourceToneZones == nil
            && effectiveStyleIntensity(from: adjustment.intensity) > 0
        // Core Image 的 autorelease 物件也會持有整張來源；此範圍結束後只剩流程持有，第一個階段完成即釋放。
        let repairPatches = renderSource.adapted(repairPatches, for: style, context: context)
        var second = renderSource.takeSecond(isLast: isLastUse)
        let unusable: PhotoImage? = autoreleasepool {
            let image = renderSource.take(for: style, isLast: isLastUse)
            guard let ciImage = CIImage(image: image) else { return image }
            let source = ciImage.oriented(forExifOrientation: image.cgImageOrientation)
            let input = PipelineInput(extent: source.extent,
                requiresRAWDisplayMapping: image.requiresRAWDisplayMapping,
                // 只有預覽會重複使用同一張來源；匯出不登記深度快取。
                depth: adjustment.backgroundBlur / 100 > 0.005 ? DepthSource(image: source, bitmap: isPreview ? image.cgImage : nil) : nil)
            let pixels = image.cgImageOrientation == 1 ? image.sharedPixels.flatMap { pixels in image.cgImage.flatMap { pixels.isFor($0) ? pixels : nil } } : nil
            if correctsAutomatically {
                let sampled = second.map { $0.exposing(source, sceneReferred: image.requiresRAWDisplayMapping) } ?? pixels?.cellMeans() ?? source
                automatic = PhotoAutoCorrection.measure(image.requiresRAWDisplayMapping
                    ? PhotoRAWDynamicRangeProcessor.prepareForDisplayAdjustments(sampled) : sampled, context: context)
            }
            let pipeline = PhotoProcessingPipeline(source: source,
                colorSpace: image.cgImage?.colorSpace ?? CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!,
                pixels: pixels,
                progress: progress.map { report in
                    var reported = -1.0
                    return { name, fraction in
                        guard let index = stages.firstIndex(of: name) else { return }
                        let value = (Double(index) + fraction) / Double(stages.count)
                        if value - reported >= 0.01 { reported = value; report(value) }
                    }
                })
            prepared = (pipeline, input)
            return nil
        }
        guard let (pipeline, source) = prepared else { return unusable! }
        let geometry = (adjustment.cropRect(in: source.extent, verticalAxisInverted: true),
                        PhotoCropCalculator.rotationTransform(in: source.extent, clockwiseDegrees: adjustment.cropRotation))
        let strength = effectiveStyleIntensity(from: adjustment.intensity)
        // 裁切等於只放大底片的一部分；顆粒與光學的尺寸依剩下的底片計算。
        var adjustment = adjustment
        if let automatic { adjustment.apply(automatic, strength: strength) }
        if adjustment.filmEffects.effectsRevision != nil, geometry.0.size != source.extent.size {
            adjustment.filmEffects.frameFraction = Double(max(geometry.0.width, geometry.0.height) / max(source.extent.width, source.extent.height))
        }
        let effects = adjustment.filmEffects.clamped()
        // 風格強度只控制風格；曝光、白平衡、降噪、暗角與膚色等修正在修訂後不再跟著打折。
        let correction = effects.revised ? 1 : strength
        let exposedGrain = PhotoFilmShootingExposure.grain(style.filmStock, effects: effects)
        let amounts = PhotoToneZoneProcessor.resolvedGrainAmounts(
            globalAmount: min(1, adjustment.grain / 100 * strength * exposedGrain), highlightAmount: adjustment.highlightGrain / 100 * strength,
            midtoneAmount: adjustment.midtoneGrain / 100 * strength, shadowAmount: adjustment.shadowGrain / 100 * strength,
            silver: PhotoFilmGrain.silver(effects: effects, stock: style.filmStock), graduated: effects.graduated)
        let whitening = adjustment.skinWhitening / 100 * correction
        let smoothing = adjustment.skinSmoothing / 100 * correction
        let warmth = adjustment.skinWarmth / 100 * correction
        let adjustsSkin = whitening > 0.005 || smoothing > 0.005 || abs(warmth) > 0.001
        let cacheKeys = try cache?.keys(style: style, adjustment: adjustment, adjustsSkin: adjustsSkin, scope: cacheScope)
        var resolvedSubjectMask: CIImage?
        func resolveDepth(_ depth: DepthSource) throws -> (depth: CIImage?, mask: CIImage?) {
            try depth.resolve { image, bitmap in
                let repaired = PhotoRepairPatch.applying(repairPatches, to: image, exactTransfer: effects.revised)
                return try depthInput(for: source.requiresRAWDisplayMapping
                        ? PhotoRAWDynamicRangeProcessor.prepareForDisplayAdjustments(repaired) : repaired,
                    sourceImage: bitmap, subjectMask: resolvedSubjectMask, allowSubjectDetection: shouldDetectSubjectMask,
                    geometryTransform: geometry.1, depthRevision: repairPatches.map { $0.id.uuidString }.joined(), liquify: liquify)
            }
        }
        do {
            if let cacheKeys, let entry = cache?.get(cacheKeys.look) {
                pipeline.restore(entry.image)
                resolvedSubjectMask = entry.mask
            } else {
                var skinMask: CIImage?
                // GPU 常駐計畫把底片成像併在顯影階段，沒有可重用的中間圖。
                if !compute.supportsResidentPlan, let cacheKeys, let entry = cache?.get(cacheKeys.film) {
                    pipeline.restore(entry.image)
                    resolvedSubjectMask = entry.mask
                    skinMask = entry.skinMask
                } else {
                    try pipeline.process("physical-input", tileEdge: PhotoProcessingPipeline.geometryTileEdge) {
                        // Patches stay in their saved original-image coordinates. Composite
                        // first, then crop/rotate the whole image once; never remap patches.
                        let single = PhotoRepairPatch.applying(repairPatches, to: $0, exactTransfer: effects.revised)
                        // 第二次曝光落在整格底片上，之後才有鏡頭補償、變形與裁切；修復只屬於原本的照片。
                        let repaired = second?.exposing(single, sceneReferred: source.requiresRAWDisplayMapping) ?? single
                        // 鏡頭的暗角以原片中心為準；修訂後在裁切、變形與底片階調之前補回。
                        let lens = effects.revised ? PhotoVignetteProcessor.applyDevignette(to: repaired, amount: adjustment.devignette / 100 * correction, profile: .app) : repaired
                        let warped = try liquify?.applying(to: lens, detailed: effects.refined) ?? lens
                        let placed = (effects.refined ? PhotoDetailSampler.transformed(warped, by: geometry.1) : warped.transformed(by: geometry.1)).cropped(to: geometry.0)
                        return automatic?.protectingClipped(placed, strength: strength) ?? placed
                    }
                    second = nil
                    try pipeline.process("input-calibration") {
                        PhotoColorCalibrationProcessor.apply(to: $0,
                            calibration: adjustment.colorCalibration?.stage == .input ? adjustment.colorCalibration : nil)
                    }
                    resolvedSubjectMask = try pipeline.inspect("subject-mask") { input in
                        try subjectMask.map {
                            let fitted = $0.extent == source.extent ? $0 : PhotoSubjectMaskGenerator.fitMask($0, to: source.extent)
                            let warped = try liquify?.applying(to: fitted) ?? fitted
                            return warped.transformed(by: geometry.1).cropped(to: input.extent)
                        }
                            ?? (shouldDetectSubjectMask ? makeSubjectMask(from: input, extent: input.extent) : nil)
                    }
                    if let depth = source.depth { _ = try resolveDepth(depth) }
                    // 舊版一偵測到人物就把皮膚拉向固定比例，連帶影響整張照片；只調背景虛化或磨皮也會改變膚色，新版不再這麼做。
                    let adjustsSkinWB = !effects.refined && strength > 0 && !style.isMonochrome && style != .original && resolvedSubjectMask != nil
                    if adjustsSkin || adjustsSkinWB {
                        // Both skin operations use the same pre-WB mask. Store just its
                        // scalar samples; retaining its lazy graph would retain an old buffer.
                        skinMask = try pipeline.inspect("skin-mask") {
                            try pipeline.mask(PhotoSkinMaskGenerator.make(from: $0, personMask: resolvedSubjectMask, profile: .app, revised: effects.revised, refined: effects.refined))
                        }
                        if adjustsSkinWB, let skinMask {
                            try pipeline.process("skin-white-balance") {
                                blend(applySkinWhiteBalance(to: $0, skinMask: skinMask, context: pipeline.context), with: $0, intensity: strength, exact: effects.revised)
                            }
                        }
                    }
                    try pipeline.process("white-balance") {
                        effects.revised
                            ? PhotoWhiteBalance.apply(to: $0, warmth: adjustment.whiteBalanceWarmth, tint: adjustment.whiteBalanceTint)
                            : applyWhiteBalanceAdjustment(to: $0, warmth: adjustment.whiteBalanceWarmth * strength,
                                                          tint: adjustment.whiteBalanceTint * strength)
                    }
                    try pipeline.process("sensor-denoise") {
                        PhotoNoiseProcessor.denoise($0, amount: adjustment.denoise / 100 * correction, revised: effects.revised, frame: effects.frame)
                    }
                    // User EV acts on scene light, before film curves or SDR companding.
                    // All four digital exposure controls share a chromaticity-preserving gain.
                    try pipeline.process("digital-exposure") { input in
                        if effects.refined {
                            // 底片本身有肩部，RAW 之後另有顯示映射；只有直接成像的照片才在此收住亮部。
                            func ev(_ slider: Double) -> Double { PhotoExposureScale.ev(fromSlider: slider) }
                            return PhotoTonalCurveProcessor.applyExposure(to: input, global: ev(adjustment.exposure),
                                highlights: ev(adjustment.highlightExposure), midtones: ev(adjustment.midtoneExposure), shadows: ev(adjustment.shadowExposure),
                                displayReferred: !source.requiresRAWDisplayMapping,
                                shoulder: !source.requiresRAWDisplayMapping && style.filmStock == nil, renderContext: pipeline.context)
                        }
                        let global = applyExposure(to: input, amount: adjustment.exposure * correction, renderContext: pipeline.context)
                        return PhotoExposureProcessor.apply(to: global,
                            highlightsEV: PhotoExposureScale.ev(fromSlider: adjustment.highlightExposure * correction),
                            midtonesEV: PhotoExposureScale.ev(fromSlider: adjustment.midtoneExposure * correction),
                            shadowsEV: PhotoExposureScale.ev(fromSlider: adjustment.shadowExposure * correction))
                    }
                    try pipeline.process("luminance-exposure") {
                        PhotoFilmEffectsProcessor.applyExposure(to: $0, effects: effects, renderContext: pipeline.context)
                    }
                    try pipeline.process("infrared-exposure", local: true) {
                        PhotoFilmInfraredExposure.apply(to: $0, effects: effects, strength: strength, stock: style.filmStock)
                    }
                    if try !pipeline.process("emulsion-blur", metal: PhotoFilmMetalStage.emulsionBlur(effects: effects, strength: strength, stock: style.filmStock)) {
                        try pipeline.process("emulsion-blur") {
                            PhotoFilmMaterialProcessor.emulsion(to: $0, effects: effects, strength: strength, stock: style.filmStock)
                        }
                    }
                    if try !pipeline.process("emulsion-sharpness", metal: PhotoFilmMetalStage.sharpness(effects: effects, strength: strength, stock: style.filmStock)) {
                        try pipeline.process("emulsion-sharpness") {
                            PhotoFilmMaterialProcessor.sharpness(to: $0, effects: effects, strength: strength, stock: style.filmStock)
                        }
                    }
                    if try !pipeline.process("light-scatter", metal: PhotoFilmMetalStage.bloom(effects: effects, strength: strength)) {
                        try pipeline.process("light-scatter") {
                            PhotoFilmEffectsProcessor.applyBloom(to: $0, effects: effects, strength: strength)
                        }
                    }
                    try pipeline.process("storage-fog", local: true) {
                        PhotoFilmExpiry.expose($0, effects: effects, strength: strength, stock: style.filmStock)
                    }
                    try pipeline.process("light-leak", local: true) {
                        PhotoFilmLightLeak.expose($0, frame: source.extent, effects: effects, strength: strength, stock: style.filmStock)
                    }
                    let sampling: PhotoEmulsionExposureProcessor.Sampling = isPreview ? (isLive ? .live : .preview) : .reference
                    if try !pipeline.process("emulsion", metal: PhotoFilmMetalStage.emulsion(effects: effects, amounts: amounts,
                        strength: strength, monochrome: style.isMonochrome, stock: style.filmStock, sampling: sampling, context: pipeline.context)) {
                        try pipeline.process("emulsion") {
                            PhotoEmulsionExposureProcessor.apply(to: $0, effects: effects, amounts: amounts,
                                strength: strength, monochrome: style.isMonochrome, renderContext: pipeline.context, sampling: sampling, stock: style.filmStock)
                        }
                    }
                    try pipeline.process("storage-fog-balance", local: true) {
                        PhotoFilmExpiry.balance($0, effects: effects, strength: strength, stock: style.filmStock)
                    }
                    try pipeline.process("second-exposure") {
                        PhotoFilmSecondExposure.apply(to: $0, effects: effects, strength: strength, stock: style.filmStock)
                    }
                    if compute.supportsResidentPlan {
                        try pipeline.process("development") { input in
                            var plan = PhotoComputePlan()
                            let origin = input.extent.integral.origin
                            var current = plan.append(.development, source: 0, effects: effects,
                                strength: strength, monochrome: style.isMonochrome, stock: style.filmStock, origin: origin)
                            if style.filmStock != nil || style == .original || effects.revised {
                                current = plan.append(.chemistry, source: current, effects: effects,
                                    strength: strength, monochrome: style.isMonochrome, stock: style.filmStock, origin: origin)
                            }
                            if let stock = style.filmStock {
                                let base = current
                                var filmEffects = effects
                                filmEffects.clearPrintExposure()
                                // 曝光已由共用階段完成，清除後為精確 identity。
                                filmEffects.modernFilmExposureEnabled = false
                                if filmEffects.scannerProfile == .off { filmEffects.scannerProfile = .neutral }
                                current = plan.append(.spectral, source: current, effects: filmEffects,
                                    strength: strength, monochrome: style.isMonochrome, stock: stock, origin: origin)
                                current = plan.append(.character, source: current, effects: filmEffects,
                                    strength: strength, monochrome: style.isMonochrome, stock: stock, origin: origin)
                                if strength < 1 {
                                    var neutral = base
                                    if effects.revised, style.isMonochrome, effects.monochromeFilter != .none {
                                        neutral = plan.append(.monochromeFilter, source: neutral, effects: effects, monochrome: true, stock: stock, origin: origin)
                                    }
                                    if source.requiresRAWDisplayMapping { neutral = plan.append(.rawMapping, source: neutral) }
                                    if style.isMonochrome { neutral = plan.append(.monochrome, source: neutral) }
                                    plan.append(.blend, source: neutral, secondary: current, strength: strength)
                                }
                            }
                            return try compute.apply(plan, to: input)
                        }
                    } else {
                        // 舊版的藥水只作用在底片與原片；修訂後所有風格都先經過同一段顯影。
                        let responds = style.filmStock != nil || style == .original || effects.revised
                        // 兩者併成一個直接計算的階段；無法使用時才各自建立運算圖。
                        if try !pipeline.process("development", metal: PhotoFilmMetalStage.development(effects: effects,
                            chemistry: responds ? effects.developer(stock: style.filmStock) : nil, strength: strength, monochrome: style.isMonochrome)) {
                            try pipeline.process("development") { input in
                                try compute.apply(.development, to: input, effects: effects, strength: strength,
                                    monochrome: style.isMonochrome, stock: style.filmStock) {
                                    PhotoFilmDevelopmentProcessor.apply(to: input, effects: effects, strength: strength,
                                        renderContext: pipeline.context)
                                }
                            }
                            // 銳邊效應同時讀取原值與模糊後的密度；接在同一次算圖會讓顯影重算一遍。
                            try pipeline.process("developer-chemistry", local: effects.developerChemistry.acutance == 0) { input in
                                guard responds else { return input }
                                return try compute.apply(.chemistry, to: input, effects: effects, strength: strength,
                                    monochrome: style.isMonochrome, stock: style.filmStock) {
                                    PhotoDeveloperChemistryProcessor.apply(to: input, settings: effects.developer(stock: style.filmStock),
                                        strength: strength, monochrome: style.isMonochrome, revised: effects.revised, frame: effects.frame, gridStart: effects.gridStart)
                                }
                            }
                        }
                    }
                    if !compute.supportsResidentPlan, let cacheKeys {
                        try cache?.putFilm(cacheKeys, from: pipeline, mask: resolvedSubjectMask, skinMask: skinMask)
                    }
                }
                try pipeline.process("raw-display-mapping", local: true) {
                    source.requiresRAWDisplayMapping && style.filmStock == nil && style != .original
                        ? PhotoRAWDynamicRangeProcessor.prepareForDisplayAdjustments($0) : $0
                }
                // 成色劑與層間抑制另外讀取模糊後的影像，理由同顯影。
                let sharesInput = effects.couplerAmount == 0 && (effects.interimageAmount ?? 0) == 0
                try pipeline.process("film-look", local: style == .original || (style.filmStock != nil && sharesInput)) {
                    if compute.supportsResidentPlan && style.filmStock != nil {
                        // 底片與強度混合已在 GPU 圖完成；此處只執行尚未移植的輸出校色。
                        return PhotoColorCalibrationProcessor.apply(to: $0,
                            calibration: adjustment.colorCalibration?.stage == .output ? adjustment.colorCalibration : nil)
                    }
                    return try applyLook(to: $0, style: style, adjustment: adjustment, strength: strength, isRAW: source.requiresRAWDisplayMapping, compute: compute, renderContext: pipeline.context)
                }
                // 灰塵在掃描之前就在底片上，要先於沖掃的加減光與銳化。
                if PhotoFilmDust.isActive(effects, strength: strength, stock: style.filmStock),
                   try !pipeline.process("film-dust", metal: PhotoFilmDust.pass(effects: effects, strength: strength, stock: style.filmStock, frame: source.extent, extent: pipeline.extent)) {
                    try pipeline.process("film-dust") {
                        PhotoFilmDust.apply(to: $0, effects: effects, strength: strength, stock: style.filmStock, frame: source.extent)
                    }
                }
                if PhotoFilmLabScan.isActive(effects, strength: strength, stock: style.filmStock) {
                    // 壓縮量由整張成品決定，先完成底片成像再讀回小圖。
                    let lab = try autoreleasepool {
                        PhotoFilmLabScan.measure(try pipeline.checkpoint(), effects: effects, strength: strength, stock: style.filmStock, context: pipeline.context)
                    }
                    if let lab { try pipeline.process("lab-scan", local: true) { lab.apply(to: $0) } }
                }
                if PhotoFilmScanSharpness.isActive(effects, strength: strength, stock: style.filmStock),
                   try !pipeline.process("scan-sharpness", metal: PhotoFilmScanSharpness.pass(effects: effects, strength: strength, stock: style.filmStock)) {
                    try pipeline.process("scan-sharpness") {
                        PhotoFilmScanSharpness.apply(to: $0, effects: effects, strength: strength, stock: style.filmStock)
                    }
                }
                if adjustsSkin, let skinMask {
                    try pipeline.process("skin-enhancement") {
                        PhotoSkinEnhancementProcessor.apply(to: $0, skinMask: skinMask, whitening: whitening,
                            smoothing: smoothing, profile: .app, warmth: warmth, revised: effects.revised, refined: effects.refined, renderContext: pipeline.context)
                    }
                }
                if let cacheKeys {
                    try cache?.put(cacheKeys.look, from: pipeline, mask: resolvedSubjectMask, keeping: cacheKeys.film)
                }
            }
            try pipeline.process("tone", local: adjustment.sourceToneZones == nil
                && adjustment.contrast == 0 && adjustment.brightness == 50) {
                let planned = applyPlanToneSemantics(to: $0, style: style, toneZones: adjustment.sourceToneZones, strength: strength, renderContext: pipeline.context)
                let toned = applyGlobalToneAdjustment(to: planned,
                                                 adjustment: adjustment, strength: correction, renderContext: pipeline.context)
                return PhotoLabAdjustmentProcessor.apply(to: toned, vibrance: adjustment.vibrance, saturation: adjustment.saturation, refined: effects.refined)
            }
            try pipeline.process("tone-zones", local: [adjustment.shadowIntensity, adjustment.midtoneIntensity,
                adjustment.highlightIntensity, adjustment.shadowWarmth, adjustment.midtoneWarmth, adjustment.highlightWarmth].allSatisfy { $0 == 0 }) {
                applyToneZoneAdjustments(to: $0, style: style, adjustment: adjustment, strength: strength, renderContext: pipeline.context)
            }
            try pipeline.process("hdr", local: adjustment.hdrAmount == 0) {
                if effects.refined {
                    return PhotoTonalCurveProcessor.applyHDR(to: $0, curve: adjustment.hdrToneCurve ?? PhotoHDRProcessor.manualCurve,
                        amount: adjustment.hdrAmount / 100, renderContext: pipeline.context)
                }
                return PhotoLabAdjustmentProcessor.replacingLightness(of: $0, with:
                    PhotoHDRProcessor.apply(to: $0, curve: adjustment.hdrToneCurve ?? PhotoHDRProcessor.manualCurve,
                                        amount: adjustment.hdrAmount / 100, renderContext: pipeline.context))
            }
            try pipeline.process("crop-vignette", local: true) {
                let devignetted = effects.revised ? $0 : PhotoVignetteProcessor.applyDevignette(to: $0, amount: adjustment.devignette / 100 * strength, profile: .app)
                return PhotoVignetteProcessor.applyVignette(to: devignetted, amount: adjustment.vignette / 100 * correction, profile: .app, revised: effects.revised)
            }
            if let depth = source.depth {
                try pipeline.process("depth-blur") {
                    let input = try resolveDepth(depth)
                    return try applyDepthLensBlur(to: $0, depthMap: input.depth, subjectMask: input.mask,
                        amount: adjustment.backgroundBlur / 100, geometryTransform: geometry.1, liquify: liquify, revised: effects.revised, refined: effects.refined)
                }
            }
            if style.isMonochrome {
                try pipeline.process("monochrome", local: true) { PhotoImageEffectsProcessor.monochrome($0, profile: .desaturate) }
            }
            try pipeline.process("output-tone", local: true) {
                // Original RAW has no film/camera display curve. Map its retained
                // headroom once, after every exposure adjustment and before the
                // SDR scanner grade can collapse colored HDR pixels to gray.
                source.requiresRAWDisplayMapping && style == .original
                    ? PhotoRAWDynamicRangeProcessor.prepareForDisplayAdjustments($0) : $0
            }
            if style.filmStock != nil || style == .original {
                try pipeline.process("scanner", local: true) { input in
                    var scanning = effects
                    if scanning.scannerProfile == .off { scanning.scannerProfile = .neutral }
                    // Negative sensor flare is part of dye reconstruction; do not apply it twice.
                    if let stock = style.filmStock, scanning.scannerSource == .film || (stock.isReversal && !scanning.printsTransparency(stock)) {
                        scanning.scanFlare = 0
                    }
                    let scanned = try compute.apply(.scanner, to: input, effects: scanning, strength: strength,
                        monochrome: false, stock: style.filmStock) {
                        PhotoPositiveScannerProcessor.apply(to: input, effects: scanning)
                    }
                    let toned = style.isMonochrome ? PhotoImageEffectsProcessor.monochrome(scanned, profile: .desaturate) : scanned
                    return blend(toned, with: input, intensity: strength, exact: effects.revised)
                }
            }
            if style.isMonochrome, PhotoPrintTonerProcessor.isActive(effects) {
                try pipeline.process("print-toning", local: true) {
                    PhotoPrintTonerProcessor.apply(to: $0, effects: effects, strength: strength)
                }
            }
            if style.isMonochrome, PhotoBaseTintProcessor.isActive(effects) {
                try pipeline.process("base-tint", local: true) {
                    PhotoBaseTintProcessor.apply(to: $0, effects: effects, strength: strength)
                }
            }
            let output = renderDecorations(on: try pipeline.finish(), adjustment: adjustment)
            progress?(1)
            return output
        } catch {
            // 失敗必須傳回呼叫端；預覽保留上一張成品，匯出不得誤存原片。
            throw error
        }
    }

    private static func applyLook(to correctedBaseImage: CIImage, style: PhotoStyle,
                                  adjustment: StyleAdjustment, strength: Double, isRAW: Bool,
                                  compute: any PhotoComputeProvider, renderContext: CIContext) throws -> CIImage {
        // 曝光已在底片前的亮度階段套用，所有底片／相機／原片分支皆避免重複曝光。
        var adjustment = adjustment
        adjustment.filmEffects.clearPrintExposure()
        if style.cameraProfile != nil { adjustment.filmEffects.scannerProfile = .off }
        if (style.filmStock != nil || style == .original) && adjustment.filmEffects.scannerProfile == .off {
            adjustment.filmEffects.scannerProfile = .neutral
        }
        let monochromeSource = style.isMonochrome && style.filmStock == nil
            ? PhotoFilmEffectsProcessor.applyMonochromeFilter(to: correctedBaseImage, effects: adjustment.filmEffects, strength: adjustment.filmEffects.revised ? 1 : strength)
            : correctedBaseImage
        let styleBaseImage = style.isMonochrome
            ? applyMonochrome(to: monochromeSource, style: style)
            : correctedBaseImage
        let filtered: CIImage, revised = adjustment.filmEffects.revised, refined = adjustment.filmEffects.refined

        switch style {
        case .original:
            filtered = correctedBaseImage
        case .autoDetection:
            filtered = correctedBaseImage
        case .japaneseColor1:
            filtered = applyJapaneseColor1Signature(to: correctedBaseImage, renderContext: renderContext)
        case .japaneseColor2:
            filtered = applyJapaneseColor2Signature(to: correctedBaseImage, renderContext: renderContext)
        case .japaneseBWStrong:
            func strongContrast(_ image: CIImage) -> CIImage {
                (revised ? PhotoImageEffectsProcessor.toeContrast(image, contrast: 1.24, brightness: 0, toe: 0.12)
                    : image.applyingFilter("CIColorControls", parameters: [kCIInputContrastKey: 1.24]))
                .applyingFilter("CIToneCurve", parameters: [
                    "inputPoint0": CIVector(x: 0.00, y: 0.000),
                    "inputPoint1": CIVector(x: 0.24, y: 0.175),
                    "inputPoint2": CIVector(x: 0.50, y: 0.490),
                    "inputPoint3": CIVector(x: 0.78, y: 0.840),
                    "inputPoint4": CIVector(x: 1.00, y: 1.000)
                ])
            }
            let look = adjustment.filmEffects, amount = look.filterAmount(strength: strength)
            if look.revised, look.monochromeFilter != .none, amount > 0, amount < 1 {
                // 這款風格自帶濃重的混色；濾鏡先把影像轉成灰階，混色便完全失效，濃度 0 與 1 因此跳到不同的影調。
                // 改為在兩種完成的影調之間依濃度過渡。
                var full = look
                full.monochromeFilterStrength = 100
                filtered = PhotoImageEffectsProcessor.blend(
                    strongContrast(applyMonochrome(to: PhotoFilmEffectsProcessor.applyMonochromeFilter(to: correctedBaseImage, effects: full), style: style)),
                    with: strongContrast(applyMonochrome(to: correctedBaseImage, style: style)), opacity: amount, exact: true)
            } else {
                filtered = strongContrast(styleBaseImage)
            }
        case .japaneseBWStandard:
            // styleBaseImage 已是灰階，修訂後的反差不必再處理彩度。
            filtered = (revised ? PhotoImageEffectsProcessor.toeContrast(styleBaseImage, contrast: 1.08, brightness: 0.002, toe: 0.05)
                : applyColorControls(to: styleBaseImage, saturation: 0, brightness: 0.002, contrast: 1.08))
                .applyingFilter("CIHighlightShadowAdjust", parameters: [
                    "inputHighlightAmount": 0.84,
                    "inputShadowAmount": 0.08
                ])
                .applyingFilter("CIToneCurve", parameters: [
                    "inputPoint0": CIVector(x: 0.00, y: 0.008),
                    "inputPoint1": CIVector(x: 0.22, y: 0.190),
                    "inputPoint2": CIVector(x: 0.50, y: 0.500),
                    "inputPoint3": CIVector(x: 0.78, y: 0.805),
                    "inputPoint4": CIVector(x: 1.00, y: 0.990)
                ])
        case .japaneseBWSoft:
            filtered = applyColorControls(to: styleBaseImage, saturation: 0, brightness: 0.008, contrast: 0.94)
                .applyingFilter("CIHighlightShadowAdjust", parameters: [
                    "inputHighlightAmount": 0.72,
                    "inputShadowAmount": 0.22
                ])
                .applyingFilter("CIToneCurve", parameters: [
                    "inputPoint0": CIVector(x: 0.00, y: 0.018),
                    "inputPoint1": CIVector(x: 0.22, y: 0.205),
                    "inputPoint2": CIVector(x: 0.50, y: 0.495),
                    "inputPoint3": CIVector(x: 0.80, y: 0.805),
                    "inputPoint4": CIVector(x: 1.00, y: 0.982)
                ])
        case .fujiProvia:
            let toned = applyColorControls(to: correctedBaseImage, saturation: 1.16, brightness: 0, contrast: 1)
                .applyingFilter("CITemperatureAndTint", parameters: [
                    "inputNeutral": CIVector(x: 6500, y: 0),
                    "inputTargetNeutral": CIVector(x: 6600, y: 4)
                ])
            let contrasted = PhotoImageEffectsProcessor.toeContrast(toned, contrast: 1.09, brightness: 0.004, toe: 0.06)
            filtered = PhotoImageEffectsProcessor.sharpenLuminance(contrasted, sharpness: 0.24)
        case .fujiClassicChrome:
            filtered = refined ? PhotoMeasuredLookProcessor.apply(to: correctedBaseImage, id: "fujiClassicChrome")
                : applyFujiClassicChromeSignature(to: correctedBaseImage, renderContext: renderContext, revised: revised)
        case .fujiClassicNeg:
            filtered = refined ? PhotoMeasuredLookProcessor.apply(to: correctedBaseImage, id: "fujiClassicNeg")
                : applyFujiClassicNegSignature(to: correctedBaseImage, renderContext: renderContext, revised: revised)
        default:
            if let stock = style.filmStock {
                // Sensitivity weights must see RGB before any grayscale conversion.
                let developed = try compute.apply(.spectral, to: monochromeSource, effects: adjustment.filmEffects,
                    strength: strength, monochrome: style.isMonochrome, stock: stock) {
                    PhotoFilmStockProcessor.apply(to: monochromeSource, stock: stock,
                        effects: adjustment.filmEffects, strength: strength, deferScannerRendering: true)
                }
                filtered = try compute.apply(.character, to: developed, effects: adjustment.filmEffects,
                    strength: strength, monochrome: style.isMonochrome, stock: stock) {
                    PhotoFilmCharacterProcessor.apply(to: developed, stock: stock,
                        calibration: adjustment.filmEffects.layerCalibration ?? 0)
                }
            } else if let camera = style.cameraProfile {
                filtered = PhotoCameraProcessor.apply(to: monochromeSource, profile: camera)
            } else {
                filtered = correctedBaseImage
            }
        }

        // Strength adjusts the monochrome look against a neutral grayscale base,
        // so reducing it never restores source color or retains the noir signature.
        // 濾鏡裝在鏡頭前，底片以外的那份灰階同樣透過它；原本只有底片那一半有濾鏡，預設強度下效果減半。
        let neutralBase = revised && style.isMonochrome && style.filmStock != nil
            ? PhotoFilmEffectsProcessor.applyMonochromeFilter(to: monochromeSource, effects: adjustment.filmEffects, strength: 1)
            : monochromeSource
        let neutralSource = isRAW && style.filmStock != nil
            ? PhotoRAWDynamicRangeProcessor.prepareForDisplayAdjustments(neutralBase)
            : neutralBase
        let blendBaseImage = style.isMonochrome
            ? PhotoImageEffectsProcessor.monochrome(neutralSource, profile: .desaturate)
            : neutralSource
        // 一般風格共用中性印相處理；底片已在光譜成像中完成印相。
        let printed = style.filmStock == nil
            ? PhotoFilmEffectsProcessor.applyPrint(to: filtered, effects: adjustment.filmEffects, monochrome: style.isMonochrome)
            : filtered
        let blended = PhotoColorCalibrationProcessor.apply(to: blend(printed, with: blendBaseImage, intensity: strength, exact: revised),
            calibration: adjustment.colorCalibration?.stage == .output ? adjustment.colorCalibration : nil)
        return blended
    }

    private static func applyColorControls(
        to image: CIImage,
        saturation: Double,
        brightness: Double,
        contrast: Double
    ) -> CIImage {
        PhotoImageEffectsProcessor.colorControls(
            image,
            saturation: saturation,
            brightness: brightness,
            contrast: contrast
        )
    }

    private static func applyJapaneseColor1Signature(to image: CIImage, renderContext: CIContext) -> CIImage {
        let masks = PhotoToneMasks(input: image, profile: .layered, renderContext: renderContext)
        var output = applyColorControls(to: image, saturation: 0.90, brightness: 0.006, contrast: 0.95)
            .applyingFilter("CIHighlightShadowAdjust", parameters: [
                "inputHighlightAmount": 0.94,
                "inputShadowAmount": 0.22
            ])
            .applyingFilter("CITemperatureAndTint", parameters: [
                "inputNeutral": CIVector(x: 6500, y: 0),
                "inputTargetNeutral": CIVector(x: 6700, y: -4)
            ])
            .applyingFilter("CIToneCurve", parameters: [
                "inputPoint0": CIVector(x: 0.00, y: 0.022),
                "inputPoint1": CIVector(x: 0.22, y: 0.245),
                "inputPoint2": CIVector(x: 0.50, y: 0.520),
                "inputPoint3": CIVector(x: 0.80, y: 0.840),
                "inputPoint4": CIVector(x: 1.00, y: 0.995)
            ])

        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .shadows,
            redBias: -0.010,
            greenBias: 0.006,
            blueBias: 0.014,
            opacity: 0.36
        )
        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .midtones,
            redBias: -0.002,
            greenBias: 0.004,
            blueBias: 0.006,
            opacity: 0.22
        )
        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .highlights,
            redBias: 0.010,
            greenBias: 0.006,
            blueBias: -0.004,
            opacity: 0.20
        )
        return output
    }

    private static func applyJapaneseColor2Signature(to image: CIImage, renderContext: CIContext) -> CIImage {
        let masks = PhotoToneMasks(input: image, profile: .layered, renderContext: renderContext)
        var output = applyColorControls(to: image, saturation: 0.82, brightness: 0.008, contrast: 0.91)
            .applyingFilter("CIHighlightShadowAdjust", parameters: [
                "inputHighlightAmount": 0.98,
                "inputShadowAmount": 0.28
            ])
            .applyingFilter("CITemperatureAndTint", parameters: [
                "inputNeutral": CIVector(x: 6500, y: 0),
                "inputTargetNeutral": CIVector(x: 6250, y: 2)
            ])
            .applyingFilter("CIToneCurve", parameters: [
                "inputPoint0": CIVector(x: 0.00, y: 0.035),
                "inputPoint1": CIVector(x: 0.22, y: 0.260),
                "inputPoint2": CIVector(x: 0.50, y: 0.530),
                "inputPoint3": CIVector(x: 0.80, y: 0.860),
                "inputPoint4": CIVector(x: 1.00, y: 1.000)
            ])

        output = output.applyingFilter("CIBloom", parameters: [
            kCIInputRadiusKey: 7.0,
            kCIInputIntensityKey: 0.18
        ]).cropped(to: image.extent)

        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .shadows,
            redBias: 0.004,
            greenBias: -0.006,
            blueBias: 0.018,
            opacity: 0.28
        )
        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .midtones,
            redBias: 0.008,
            greenBias: -0.004,
            blueBias: 0.008,
            opacity: 0.22
        )
        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .highlights,
            redBias: 0.016,
            greenBias: 0.010,
            blueBias: -0.004,
            opacity: 0.22
        )
        return output
    }

    private static func applyFujiClassicChromeSignature(to image: CIImage, renderContext: CIContext, revised: Bool) -> CIImage {
        let masks = PhotoToneMasks(input: image, profile: .layered, renderContext: renderContext)
        // 修訂後反差的位移與色偏都由零漸入，暗部保留階調，不再整段塌成固定的青藍色。
        let toe = revised ? 0.05 : 0
        let toned = revised ? PhotoImageEffectsProcessor.toeContrast(applyColorControls(to: image, saturation: 0.72, brightness: 0, contrast: 1),
                                                                     contrast: 1.03, brightness: 0, toe: 0.03)
            : applyColorControls(to: image, saturation: 0.72, brightness: 0.000, contrast: 1.03)
        var output = toned
            .applyingFilter("CIHighlightShadowAdjust", parameters: [
                "inputHighlightAmount": 0.84,
                "inputShadowAmount": 0.06
            ])
            .applyingFilter("CITemperatureAndTint", parameters: [
                "inputNeutral": CIVector(x: 6500, y: 0),
                "inputTargetNeutral": CIVector(x: 6500, y: -2)
            ])
            .applyingFilter("CIToneCurve", parameters: [
                "inputPoint0": CIVector(x: 0.00, y: 0.010),
                "inputPoint1": CIVector(x: 0.22, y: 0.185),
                "inputPoint2": CIVector(x: 0.50, y: 0.495),
                "inputPoint3": CIVector(x: 0.80, y: 0.820),
                "inputPoint4": CIVector(x: 1.00, y: 0.985)
            ])

        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .shadows,
            redBias: -0.020,
            greenBias: 0.004,
            blueBias: 0.024,
            opacity: 0.48,
            toe: toe
        )
        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .highlights,
            redBias: -0.004,
            greenBias: 0.006,
            blueBias: 0.002,
            opacity: 0.20,
            toe: toe
        )
        return output
    }

    private static func applyFujiClassicNegSignature(to image: CIImage, renderContext: CIContext, revised: Bool) -> CIImage {
        let masks = PhotoToneMasks(input: image, profile: .layered, renderContext: renderContext)
        // 修訂後反差的位移與色偏都由零漸入，理由同 Classic Chrome；矩陣的固定偏移移到反差之後，同樣漸入。
        let toe = revised ? 0.08 : 0, bias = revised ? 0.0 : 1.0
        let toned = revised ? PhotoImageEffectsProcessor.toeCast(PhotoImageEffectsProcessor.toeContrast(
                applyColorControls(to: image, saturation: 1.02, brightness: 0, contrast: 1), contrast: 1.10, brightness: 0, toe: 0.07),
                bias: CIVector(x: -0.006, y: 0.004, z: 0.010), toe: toe)
            : applyColorControls(to: image, saturation: 1.02, brightness: 0.000, contrast: 1.10)
        var output = toned
            .applyingFilter("CIHighlightShadowAdjust", parameters: [
                "inputHighlightAmount": 0.78,
                "inputShadowAmount": 0.02
            ])
            .applyingFilter("CITemperatureAndTint", parameters: [
                "inputNeutral": CIVector(x: 6500, y: 0),
                "inputTargetNeutral": CIVector(x: 6500, y: 0)
            ])
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 0.96, y: 0.018, z: 0.000, w: 0),
                "inputGVector": CIVector(x: 0.012, y: 1.010, z: 0.010, w: 0),
                "inputBVector": CIVector(x: 0.000, y: 0.022, z: 1.035, w: 0),
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
                "inputBiasVector": CIVector(x: -0.006 * bias, y: 0.004 * bias, z: 0.010 * bias, w: 0)
            ])
            .applyingFilter("CIToneCurve", parameters: [
                "inputPoint0": CIVector(x: 0.00, y: 0.005),
                "inputPoint1": CIVector(x: 0.23, y: 0.170),
                "inputPoint2": CIVector(x: 0.50, y: 0.500),
                "inputPoint3": CIVector(x: 0.80, y: 0.840),
                "inputPoint4": CIVector(x: 1.00, y: 0.995)
            ])

        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .shadows,
            redBias: -0.028,
            greenBias: 0.016,
            blueBias: 0.030,
            opacity: 0.58,
            toe: toe
        )
        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .midtones,
            redBias: 0.002,
            greenBias: 0.000,
            blueBias: 0.002,
            opacity: 0.24,
            toe: toe
        )
        output = applyToneRegionColorCast(
            to: output,
            masks: masks,
            region: .highlights,
            redBias: 0.018,
            greenBias: -0.012,
            blueBias: 0.016,
            opacity: 0.35,
            toe: toe
        )
        return output
    }

    private static func applyMonochrome(to image: CIImage, style: PhotoStyle) -> CIImage {
        PhotoImageEffectsProcessor.monochrome(
            image,
            profile: style == .japaneseBWStrong ? .noir : .desaturate
        )
    }

    private static func applyWhiteBalanceAdjustment(to image: CIImage, warmth: Double, tint: Double) -> CIImage {
        PhotoToneProcessor.applyTemperatureAndTint(
            to: image,
            warmth: warmth,
            tint: tint,
            profile: .app
        )
    }

    private static func blend(_ filtered: CIImage, with original: CIImage, intensity: Double, exact: Bool = false) -> CIImage {
        PhotoImageEffectsProcessor.blend(filtered, with: original, opacity: intensity, exact: exact)
    }

    private static func applyExposure(to image: CIImage, amount: Double, renderContext: CIContext? = nil) -> CIImage {
        PhotoToneProcessor.applyExposure(to: image, ev: PhotoExposureScale.ev(fromSlider: amount), renderContext: renderContext)
    }

    private static func applyGlobalToneAdjustment(
        to image: CIImage,
        adjustment: StyleAdjustment,
        strength: Double,
        renderContext: CIContext? = nil
    ) -> CIImage {
        let contrastOffset = adjustment.contrast.clamped(to: -100...100) / 100 * strength
        let brightnessOffset = (adjustment.brightness.clamped(to: 0...100) - 50) / 50 * strength
        guard abs(contrastOffset) > 0.001 || abs(brightnessOffset) > 0.001 else {
            return image
        }
        if adjustment.filmEffects.refined {
            return PhotoTonalCurveProcessor.applyTone(to: image, contrast: contrastOffset, brightness: brightnessOffset, renderContext: renderContext)
        }

        let brightnessAdjusted = abs(brightnessOffset) > 0.001
            ? image.applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: 1.0,
                kCIInputBrightnessKey: brightnessOffset * 0.06,
                kCIInputContrastKey: 1.0
            ])
            : image
        return PhotoLabAdjustmentProcessor.replacingLightness(of: image, with: PhotoToneProcessor.applyContrast(
            to: brightnessAdjusted,
            amount: contrastOffset,
            renderContext: renderContext
        ))
    }

    private static func applyPlanToneSemantics(
        to image: CIImage,
        style: PhotoStyle,
        toneZones: PhotoStylePlan.ToneZones?,
        strength: Double,
        renderContext: CIContext
    ) -> CIImage {
        guard let toneZones else { return image }
        let components: PhotoPlanToneComponents
        if style.isMonochrome {
            components = .appMonochromeSupplement
        } else if style == .autoDetection {
            components = .appAutoSupplement
        } else {
            components = .appSupplement
        }
        return PhotoPlanToneProcessor.apply(
            to: image,
            toneZones: toneZones,
            masks: PhotoToneMasks(input: image, profile: .layered, renderContext: renderContext),
            strength: strength,
            components: components
        )
    }

    private static func effectiveStyleIntensity(from sliderValue: Double) -> Double {
        sliderValue.clamped(to: 0...100) / 100
    }

    private typealias ToneRegion = PhotoToneRegion

    private struct ToneColorMapping {
        var saturation: Double
        var contrast: Double
        var brightness: Double
        var redBias: Double
        var greenBias: Double
        var blueBias: Double
        var blackLift: Double
        var whitePull: Double
    }

    private static func applyToneZoneAdjustments(
        to image: CIImage,
        style: PhotoStyle,
        adjustment: StyleAdjustment,
        strength: Double,
        renderContext: CIContext
    ) -> CIImage {
        let revised = adjustment.filmEffects.revised, warmthScale = style.isMonochrome ? 0 : revised ? 1 : strength
        let shadowAdjusted = applyToneRegionAdjustment(
            to: image,
            style: style,
            region: .shadows,
            intensity: adjustment.shadowIntensity * strength,
            warmth: adjustment.shadowWarmth * warmthScale, revised: revised
        )
        let midtoneAdjusted = applyToneRegionAdjustment(
            to: image,
            style: style,
            region: .midtones,
            intensity: adjustment.midtoneIntensity * strength,
            warmth: adjustment.midtoneWarmth * warmthScale, revised: revised
        )
        let highlightAdjusted = applyToneRegionAdjustment(
            to: image,
            style: style,
            region: .highlights,
            intensity: adjustment.highlightIntensity * strength,
            warmth: adjustment.highlightWarmth * warmthScale, revised: revised
        )
        guard shadowAdjusted !== image || midtoneAdjusted !== image || highlightAdjusted !== image else { return image }
        return PhotoToneZoneProcessor.composite(
            base: image,
            shadows: shadowAdjusted,
            midtones: midtoneAdjusted,
            highlights: highlightAdjusted,
            masks: PhotoToneMasks(input: image, profile: .layered, renderContext: renderContext)
        )
    }

    private static func applyToneRegionAdjustment(
        to image: CIImage,
        style: PhotoStyle,
        region: ToneRegion,
        intensity: Double,
        warmth: Double,
        revised: Bool
    ) -> CIImage {
        let intensity = intensity.clamped(to: 0...100)
        guard intensity > 0.001 || abs(warmth) > 0.001 else {
            return image
        }

        var adjusted = revised ? PhotoWhiteBalance.apply(to: image, warmth: warmth, tint: 0) : applyWhiteBalanceAdjustment(to: image, warmth: warmth, tint: 0)
        adjusted = applyToneRegionColorMapping(to: adjusted, style: style, region: region, intensity: intensity)
        return adjusted
    }

    private static func applyToneRegionColorMapping(
        to image: CIImage,
        style: PhotoStyle,
        region: ToneRegion,
        intensity: Double
    ) -> CIImage {
        let amount = (intensity.clamped(to: 0...100) / 100).clamped(to: 0...1)
        guard amount > 0.001 else { return image }

        let mapping = toneColorMapping(for: style, region: region)
        var mapped = image
            .applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: mapping.saturation,
                kCIInputBrightnessKey: mapping.brightness,
                kCIInputContrastKey: mapping.contrast
            ])
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: 1, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: 1, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: 1, w: 0),
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
                "inputBiasVector": CIVector(x: mapping.redBias, y: mapping.greenBias, z: mapping.blueBias, w: 0)
            ])

        if mapping.blackLift > 0.001 || mapping.whitePull > 0.001 {
            mapped = mapped.applyingFilter("CIToneCurve", parameters: [
                "inputPoint0": CIVector(x: 0.00, y: mapping.blackLift),
                "inputPoint1": CIVector(x: 0.25, y: 0.25 + mapping.blackLift * 0.45),
                "inputPoint2": CIVector(x: 0.50, y: 0.50),
                "inputPoint3": CIVector(x: 0.78, y: 0.78 - mapping.whitePull * 0.35),
                "inputPoint4": CIVector(x: 1.00, y: 1.00 - mapping.whitePull)
            ])
        }

        return blend(mapped, with: image, intensity: amount)
    }

    private static func toneColorMapping(for style: PhotoStyle, region: ToneRegion) -> ToneColorMapping {
        switch style {
        case .japaneseColor1:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 0.76, contrast: 1.04, brightness: 0.002, redBias: -0.026, greenBias: 0.012, blueBias: 0.028, blackLift: 0.014, whitePull: 0.004)
            case .midtones:
                return ToneColorMapping(saturation: 0.78, contrast: 1.03, brightness: 0.001, redBias: -0.012, greenBias: 0.012, blueBias: 0.006, blackLift: 0.010, whitePull: 0.004)
            case .highlights:
                return ToneColorMapping(saturation: 0.74, contrast: 1.01, brightness: 0.002, redBias: 0.012, greenBias: 0.006, blueBias: -0.010, blackLift: 0.000, whitePull: 0.014)
            }
        case .japaneseColor2:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 0.82, contrast: 1.01, brightness: 0.000, redBias: -0.006, greenBias: 0.000, blueBias: 0.008, blackLift: 0.008, whitePull: 0.002)
            case .midtones:
                return ToneColorMapping(saturation: 0.84, contrast: 1.01, brightness: 0.002, redBias: 0.014, greenBias: 0.003, blueBias: 0.010, blackLift: 0.004, whitePull: 0.004)
            case .highlights:
                return ToneColorMapping(saturation: 0.80, contrast: 0.99, brightness: 0.003, redBias: 0.018, greenBias: 0.008, blueBias: 0.002, blackLift: 0.000, whitePull: 0.010)
            }
        case .fujiProvia:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 1.10, contrast: 1.08, brightness: -0.004, redBias: -0.008, greenBias: 0.012, blueBias: 0.018, blackLift: 0.008, whitePull: 0.000)
            case .midtones:
                return ToneColorMapping(saturation: 1.16, contrast: 1.10, brightness: 0.002, redBias: 0.004, greenBias: 0.010, blueBias: 0.004, blackLift: 0.000, whitePull: 0.000)
            case .highlights:
                return ToneColorMapping(saturation: 1.06, contrast: 1.04, brightness: 0.006, redBias: 0.002, greenBias: 0.004, blueBias: 0.006, blackLift: 0.000, whitePull: 0.018)
            }
        case .fujiClassicChrome:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 0.74, contrast: 0.98, brightness: 0.002, redBias: -0.018, greenBias: 0.002, blueBias: 0.022, blackLift: 0.034, whitePull: 0.008)
            case .midtones:
                return ToneColorMapping(saturation: 0.70, contrast: 0.96, brightness: 0.000, redBias: -0.010, greenBias: 0.002, blueBias: 0.008, blackLift: 0.020, whitePull: 0.012)
            case .highlights:
                return ToneColorMapping(saturation: 0.70, contrast: 0.96, brightness: 0.002, redBias: -0.004, greenBias: 0.004, blueBias: 0.002, blackLift: 0.004, whitePull: 0.018)
            }
        case .fujiClassicNeg:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 0.94, contrast: 1.12, brightness: -0.006, redBias: -0.030, greenBias: 0.018, blueBias: 0.030, blackLift: 0.005, whitePull: 0.002)
            case .midtones:
                return ToneColorMapping(saturation: 1.06, contrast: 1.10, brightness: 0.000, redBias: 0.002, greenBias: 0.000, blueBias: 0.002, blackLift: 0.000, whitePull: 0.002)
            case .highlights:
                return ToneColorMapping(saturation: 0.96, contrast: 1.08, brightness: 0.002, redBias: 0.016, greenBias: -0.012, blueBias: 0.014, blackLift: 0.000, whitePull: 0.008)
            }
        case .japaneseBWStrong:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 0.00, contrast: 1.24, brightness: -0.010, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.000, whitePull: 0.000)
            case .midtones:
                return ToneColorMapping(saturation: 0.00, contrast: 1.18, brightness: 0.000, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.000, whitePull: 0.000)
            case .highlights:
                return ToneColorMapping(saturation: 0.00, contrast: 1.12, brightness: 0.008, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.000, whitePull: 0.006)
            }
        case .japaneseBWStandard:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 0.00, contrast: 0.98, brightness: 0.004, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.015, whitePull: 0.000)
            case .midtones:
                return ToneColorMapping(saturation: 0.00, contrast: 1.04, brightness: 0.002, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.012, whitePull: 0.004)
            case .highlights:
                return ToneColorMapping(saturation: 0.00, contrast: 1.02, brightness: 0.004, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.000, whitePull: 0.016)
            }
        case .japaneseBWSoft:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 0.00, contrast: 0.92, brightness: 0.004, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.025, whitePull: 0.006)
            case .midtones:
                return ToneColorMapping(saturation: 0.00, contrast: 0.90, brightness: 0.004, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.015, whitePull: 0.010)
            case .highlights:
                return ToneColorMapping(saturation: 0.00, contrast: 0.90, brightness: 0.004, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.005, whitePull: 0.022)
            }
        case .autoDetection:
            switch region {
            case .shadows:
                return ToneColorMapping(saturation: 0.98, contrast: 0.96, brightness: 0.004, redBias: -0.006, greenBias: 0.004, blueBias: 0.006, blackLift: 0.018, whitePull: 0.000)
            case .midtones:
                return ToneColorMapping(saturation: 1.00, contrast: 1.00, brightness: 0.000, redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0.000, whitePull: 0.000)
            case .highlights:
                return ToneColorMapping(saturation: 0.98, contrast: 0.96, brightness: 0.002, redBias: 0.004, greenBias: 0.002, blueBias: -0.004, blackLift: 0.000, whitePull: 0.012)
            }
        default:
            // Optional local print trim; stock defaults keep mapping at zero.
            // Do not run the stock density curve a second time or add a new cast.
            let family = style.filmStock?.family ?? "negative"
            let contrast = family == "creative" ? 1.10 : (family == "monochrome" ? 1.06 : 1.04)
            let saturation = style.isMonochrome ? 0.0 : (family == "reversal" ? 1.06 : 1.02)
            return ToneColorMapping(saturation: saturation, contrast: contrast, brightness: 0,
                                    redBias: 0, greenBias: 0, blueBias: 0, blackLift: 0, whitePull: 0)
        }
    }

    private static func applyToneRegionColorCast(
        to image: CIImage,
        masks: PhotoToneMasks,
        region: ToneRegion,
        redBias: Double,
        greenBias: Double,
        blueBias: Double,
        opacity: Double,
        toe: Double = 0
    ) -> CIImage {
        let colorCasted = toe > 0 ? PhotoImageEffectsProcessor.toeCast(image, bias: CIVector(x: redBias, y: greenBias, z: blueBias), toe: toe)
            : image.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: 1, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: 1, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: 1, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
            "inputBiasVector": CIVector(x: redBias, y: greenBias, z: blueBias, w: 0)
        ])

        let mask = applyMaskOpacity(
            to: masks.mask(for: region),
            opacity: opacity
        )
        return PhotoToneZoneProcessor.blend(colorCasted, over: image, mask: mask)
    }

    private static func applySkinWhiteBalance(
        to image: CIImage,
        skinMask: CIImage,
        context: CIContext
    ) -> CIImage {
        let extent = image.extent
        guard let average = maskedAverageRGB(of: image, mask: skinMask, extent: extent, context: context) else {
            return image
        }

        let lowerConfidence = ((average.coverage - 0.02) / 0.08).clamped(to: 0...1)
        let upperConfidence = ((0.55 - average.coverage) / 0.15).clamped(to: 0...1)
        let confidence = min(lowerConfidence, upperConfidence)
        guard confidence > 0.05 else { return image }

        let green = max(average.g, 0.001)
        let redRatio = average.r / green
        let blueRatio = average.b / green

        let targetRedRatio = 1.18
        let targetBlueRatio = 0.82
        let correctionStrength = 0.55 * confidence
        var redGain = (1 + (targetRedRatio / max(redRatio, 0.001) - 1) * correctionStrength).clamped(to: 0.88...1.12)
        var greenGain = 1.0
        var blueGain = (1 + (targetBlueRatio / max(blueRatio, 0.001) - 1) * correctionStrength).clamped(to: 0.88...1.12)

        let sourceLuma = max(0.001, 0.2126 * average.r + 0.7152 * average.g + 0.0722 * average.b)
        let correctedLuma = max(0.001, 0.2126 * average.r * redGain + 0.7152 * average.g + 0.0722 * average.b * blueGain)
        let lumaScale = (sourceLuma / correctedLuma).clamped(to: 0.92...1.08)
        redGain = (redGain * lumaScale).clamped(to: 0.86...1.14)
        greenGain = (greenGain * lumaScale).clamped(to: 0.86...1.14)
        blueGain = (blueGain * lumaScale).clamped(to: 0.86...1.14)

        guard max(abs(redGain - 1), abs(greenGain - 1), abs(blueGain - 1)) > 0.012 else {
            return image
        }

        let corrected = applyChannelGains(to: image, red: redGain, green: greenGain, blue: blueGain)
        let global = blend(corrected, with: image, intensity: 0.16 * confidence)
        return corrected.applyingFilter("CIBlendWithMask", parameters: [
            kCIInputBackgroundImageKey: global,
            kCIInputMaskImageKey: applyMaskOpacity(to: skinMask, opacity: 0.58 * confidence)
        ])
    }

    private static func applyChannelGains(to image: CIImage, red: Double, green: Double, blue: Double) -> CIImage {
        image.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: red, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: green, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: blue, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
            "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 0)
        ])
    }

    private static func maskedAverageRGB(
        of image: CIImage,
        mask: CIImage,
        extent: CGRect,
        context: CIContext
    ) -> (r: Double, g: Double, b: Double, coverage: Double)? {
        guard let sums = PhotoMaskedAverage.measure(image, mask: mask, extent: extent, context: context),
              let weightedAverage = deviceRGB(sums.weighted, context: context),
              let maskAverage = deviceRGB(sums.mask, context: context),
              maskAverage.r > 0.02,
              maskAverage.r < 0.55 else {
            return nil
        }

        return (
            r: (weightedAverage.r / maskAverage.r).clamped(to: 0...1),
            g: (weightedAverage.g / maskAverage.r).clamped(to: 0...1),
            b: (weightedAverage.b / maskAverage.r).clamped(to: 0...1),
            coverage: maskAverage.r
        )
    }

    /// 門檻與校正比例都以裝置 RGB 的編碼值訂定，因此平均後仍須轉換。
    private static func deviceRGB(_ average: SIMD4<Double>, context: CIContext) -> (r: Double, g: Double, b: Double)? {
        let floats = SIMD4<Float>(average)
        let pixel = CIImage(bitmapData: withUnsafeBytes(of: floats) { Data($0) }, bytesPerRow: 16,
            size: CGSize(width: 1, height: 1), format: .RGBAf,
            colorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!)
        var converted = [Float](repeating: 0, count: 4)
        context.render(pixel, toBitmap: &converted, rowBytes: 16, bounds: pixel.extent, format: .RGBAf,
            colorSpace: CGColorSpaceCreateDeviceRGB())
        return (Double(converted[0]), Double(converted[1]), Double(converted[2]))
    }

    private static func makeSubjectMask(from image: CIImage, extent: CGRect) -> CIImage? {
        PhotoSubjectMaskGenerator.makeMask(from: image)
    }

    private static func applyMaskOpacity(to mask: CIImage, opacity: Double) -> CIImage {
        PhotoMaskProcessor.opacity(mask, value: opacity)
    }


    /// 沒有主體遮罩或深度模型時，改以遮罩決定模糊範圍。
    private static func depthInput(
        for source: CIImage,
        sourceImage: CGImage?,
        subjectMask: CIImage?,
        allowSubjectDetection: Bool,
        geometryTransform: CGAffineTransform,
        depthRevision: String,
        liquify: PhotoLiquifyMesh?
    ) throws -> (depth: CIImage?, mask: CIImage?) {
        if let subjectMask {
            return (DepthAnythingV2DepthEstimator.shared.depthMap(for: source, sourceImage: sourceImage, revision: depthRevision), subjectMask)
        }
        guard allowSubjectDetection, let mask = PhotoSubjectMaskGenerator.makeMask(from: source) else { return (nil, nil) }
        return (nil, (try liquify?.applying(to: mask) ?? mask).transformed(by: geometryTransform))
    }

    private static func applyDepthLensBlur(
        to image: CIImage,
        depthMap: CIImage?,
        subjectMask: CIImage?,
        amount: Double,
        geometryTransform: CGAffineTransform = .identity,
        liquify: PhotoLiquifyMesh? = nil,
        revised: Bool = false,
        refined: Bool = false
    ) throws -> CIImage {
        let amount = amount.clamped(to: 0...1)
        guard amount > 0.005, let subjectMask else { return image }
        guard let depthMap else {
            return PhotoBackgroundBlurProcessor.apply(to: image, personMask: subjectMask, amount: amount, revised: revised, refined: refined)
        }
        let warpedDepth = try liquify?.applying(to: depthMap) ?? depthMap
        let croppedDepthMap = warpedDepth.transformed(by: geometryTransform).cropped(to: image.extent)
        guard let plan = depthBlurPlan(for: croppedDepthMap, subjectMask: subjectMask, extent: image.extent),
              let blurMask = depthBlurMask(from: croppedDepthMap, plan: plan, amount: amount) else {
            return PhotoBackgroundBlurProcessor.apply(
                to: image,
                personMask: subjectMask,
                amount: amount,
                revised: revised,
                refined: refined
            )
        }

        return PhotoBackgroundBlurProcessor.apply(
            to: image, personMask: subjectMask, amount: amount, depthMask: blurMask, revised: revised, refined: refined
        )
    }

    static func depthBlurPlan(for depthMap: CIImage, subjectMask: CIImage, extent: CGRect) -> PhotoDepthBlurPlan? {
        let maxSide = 96.0
        let scale = min(1.0, maxSide / max(extent.width, extent.height))
        let width = max(1, Int((extent.width * scale).rounded()))
        let height = max(1, Int((extent.height * scale).rounded()))
        let sampleBounds = CGRect(x: 0, y: 0, width: width, height: height)
        let toSampleSpace = CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale,
            tx: -extent.minX * scale, ty: -extent.minY * scale
        )
        let sampledDepth = depthMap
            .transformed(by: toSampleSpace)
            .cropped(to: sampleBounds)

        guard let depthPixels = renderFloatPixels(sampledDepth, bounds: sampleBounds) else {
            return nil
        }
        let sampledMask = subjectMask
            .transformed(by: toSampleSpace)
            .cropped(to: sampleBounds)
        guard let maskPixels = renderFloatPixels(sampledMask, bounds: sampleBounds) else {
            return nil
        }

        return PhotoDepthBlurPlanner.makePlan(
            depthPixels: depthPixels,
            maskPixels: maskPixels,
            width: width,
            height: height
        )
    }

    private static func renderFloatPixels(_ image: CIImage, bounds: CGRect) -> [Float]? {
        let width = max(1, Int(bounds.width.rounded()))
        let height = max(1, Int(bounds.height.rounded()))
        var pixels = [Float](repeating: 0, count: width * height * 4)
        let rowBytes = width * 4 * MemoryLayout<Float>.size
        context.render(
            image,
            toBitmap: &pixels,
            rowBytes: rowBytes,
            bounds: bounds,
            format: .RGBAf,
            colorSpace: nil
        )
        return pixels
    }

    static func depthBlurMask(from depthMap: CIImage, plan: PhotoDepthBlurPlan, amount: Double) -> CIImage? {
        let range = max(plan.maxDepth - plan.minDepth, 0.0001)
        let focusDepth = ((plan.focusDepth - plan.minDepth) / range).clamped(to: 0...1)
        let deadZone = max(0.035, 0.13 - amount * 0.055)
        let gain = 1.35 + amount * 1.65

        // Keep the two clamps separate so outliers cannot change the
        // foreground/background boundary.
        // Built-in filters run through Core Image's current rendering backend
        // without compiling the deprecated Core Image Kernel Language at runtime.
        func remap(_ image: CIImage, scale: Double, bias: Double) -> CIImage? {
            let matrix = CIFilter.colorMatrix()
            matrix.inputImage = image
            let vector = CIVector(x: scale, y: 0, z: 0, w: 0)
            matrix.rVector = vector
            matrix.gVector = vector
            matrix.bVector = vector
            matrix.aVector = CIVector(x: 0, y: 0, z: 0, w: 0)
            matrix.biasVector = CIVector(x: bias, y: bias, z: bias, w: 1)
            guard let mapped = matrix.outputImage else { return nil }

            let clamp = CIFilter.colorClamp()
            clamp.inputImage = mapped
            clamp.minComponents = CIVector(x: 0, y: 0, z: 0, w: 1)
            clamp.maxComponents = CIVector(x: 1, y: 1, z: 1, w: 1)
            return clamp.outputImage
        }

        let distanceScale = gain / max(0.001, 1.0 - deadZone)
        // CIColorMatrix unpremultiplies its input. Compensate so it reads the
        // original red sample even if a supplied depth map has partial alpha.
        guard let normalized = remap(depthMap.premultiplyingAlpha(), scale: 1.0 / range, bias: -plan.minDepth / range),
              let distance = remap(
                normalized,
                scale: plan.backgroundDirection * distanceScale,
                bias: (-focusDepth * plan.backgroundDirection - deadZone) * distanceScale
              ) else { return nil }

        let gamma = CIFilter.gammaAdjust()
        gamma.inputImage = distance
        gamma.power = 0.72
        return gamma.outputImage?.cropped(to: depthMap.extent)
    }

    final class DepthAnythingV2DepthEstimator {
        static let shared = DepthAnythingV2DepthEstimator()

        private let lock = NSLock()
        private var model: MLModel?
        private var unavailable = false
        /// 弱參考會在來源釋放時清空，不會因位址重用而誤認新照片，也不會讓整張來源留在記憶體。
        private struct Source { weak var image: CGImage? }
        private var cachedDepthMaps: [(source: Source, extent: CGRect, revision: String, depth: CIImage)] = []

        func depthMap(for image: CIImage, sourceImage: CGImage?, revision: String = "") -> CIImage? {
            lock.lock()
            defer { lock.unlock() }
            guard !unavailable else { return nil }
            if let sourceImage, let cached = cachedDepthMaps.first(where: {
                $0.source.image === sourceImage && $0.extent == image.extent && $0.revision == revision
            }) {
                return cached.depth
            }

            do {
                let model = try loadModel()
                guard let constraint = model.modelDescription.inputDescriptionsByName["image"]?.imageConstraint else {
                    return nil
                }
                // 保持照片直立，等比例縮放後補邊；推論完成再去除補邊。
                let bounds = image.extent
                let scale = min(CGFloat(constraint.pixelsWide) / bounds.width,
                                CGFloat(constraint.pixelsHigh) / bounds.height)
                let fittedSize = CGSize(width: bounds.width * scale, height: bounds.height * scale)
                let fitRect = CGRect(x: (CGFloat(constraint.pixelsWide) - fittedSize.width) / 2,
                                     y: (CGFloat(constraint.pixelsHigh) - fittedSize.height) / 2,
                                     width: fittedSize.width, height: fittedSize.height)
                let transform = CGAffineTransform(a: scale, b: 0, c: 0, d: scale,
                    tx: fitRect.minX - bounds.minX * scale, ty: fitRect.minY - bounds.minY * scale)
                let inferenceImage = image.transformed(by: transform).clampedToExtent().cropped(to:
                    CGRect(x: 0, y: 0, width: constraint.pixelsWide, height: constraint.pixelsHigh))
                guard let cgImage = context.createCGImage(inferenceImage, from: inferenceImage.extent) else { return nil }
                let inputImage = try MLFeatureValue(cgImage: cgImage, constraint: constraint,
                    options: [.cropAndScale: VNImageCropAndScaleOption.scaleFill.rawValue])
                let input = try MLDictionaryFeatureProvider(dictionary: ["image": inputImage])
                let output = try model.prediction(from: input)
                guard let depthBuffer = output.featureValue(for: "depth")?.imageBufferValue else {
                    return nil
                }

                let depth = PhotoSubjectMaskGenerator.fitMask(
                    CIImage(cvPixelBuffer: depthBuffer), to: inferenceImage.extent
                ).cropped(to: fitRect)
                let fittedDepth = PhotoSubjectMaskGenerator.fitMask(depth, to: image.extent)
                if let sourceImage {
                    cachedDepthMaps.insert((Source(image: sourceImage), image.extent, revision, fittedDepth), at: 0)
                    // 拖曳預覽與處理圖各留一份，避免切換解析度就重新推論。
                    if cachedDepthMaps.count > 2 { cachedDepthMaps.removeLast() }
                }
                return fittedDepth
            } catch {
                // 單張照片或暫時的推論失敗不應永久停用整個工作階段。
                return nil
            }
        }

        private func loadModel() throws -> MLModel {
            if let model { return model }

            let configuration = MLModelConfiguration()
            #if arch(arm64)
            configuration.computeUnits = .all
            #else
            configuration.computeUnits = .cpuOnly
            #endif

            if let compiledURL = Bundle.main.url(
                forResource: "DepthAnythingV2SmallF16P6",
                withExtension: "mlmodelc",
                subdirectory: "Models"
            ) {
                let loaded = try MLModel(contentsOf: compiledURL, configuration: configuration)
                model = loaded
                return loaded
            }

            guard let packageURL = Bundle.main.url(
                forResource: "DepthAnythingV2SmallF16P6",
                withExtension: "mlpackage",
                subdirectory: "Models"
            ) else {
                unavailable = true
                throw PhotoStyleDepthError.modelNotFound
            }

            let compiledURL = try MLModel.compileModel(at: packageURL)
            let loaded = try MLModel(contentsOf: compiledURL, configuration: configuration)
            model = loaded
            return loaded
        }
    }

    private enum PhotoStyleDepthError: Error {
        case modelNotFound
    }

    static func renderedOutputSize(for sourceSize: CGSize, adjustment: StyleAdjustment) -> CGSize {
        let cropped = adjustment.cropRect(in: CGRect(origin: .zero, size: sourceSize)).integral.size
        return decoratedOutputSize(for: cropped, adjustment: adjustment)
    }

    private static func decoratedOutputSize(for imageSize: CGSize, adjustment: StyleAdjustment) -> CGSize {
        guard adjustment.frameEnabled else { return imageSize }
        let config = frameRenderConfig(for: adjustment, imageSize: imageSize)
        return CGSize(
            width: (imageSize.width + config.insets.left + config.insets.right).rounded(),
            height: (imageSize.height + config.insets.top + config.insets.bottom).rounded()
        )
    }

    private static func renderDecorations(on image: PhotoImage, adjustment: StyleAdjustment) -> PhotoImage {
        guard adjustment.frameEnabled || adjustment.dateEnabled else {
            return image
        }

        let sourceRect = CGRect(origin: .zero, size: image.size)
        let frameConfig = adjustment.frameEnabled ? frameRenderConfig(for: adjustment, imageSize: image.size) : nil
        let contentRect: CGRect
        let canvasSize: CGSize

        if let frameConfig {
            contentRect = CGRect(
                x: frameConfig.insets.left,
                y: frameConfig.insets.top,
                width: image.size.width,
                height: image.size.height
            )
            canvasSize = decoratedOutputSize(for: image.size, adjustment: adjustment)
        } else {
            contentRect = sourceRect
            canvasSize = image.size
        }

        return image.renderedCanvas(size: canvasSize) { context in
            let canvasRect = CGRect(origin: .zero, size: canvasSize)

            if let frameConfig {
                frameConfig.backgroundColor.setFill()
                context.fill(canvasRect)
                drawFrame(adjustment.frameStyle, canvas: canvasRect, content: contentRect, context: context)
            }

            image.draw(in: contentRect)

            if adjustment.dateEnabled {
                PhotoDateStampRenderer.draw(adjustment.dateStyle, in: contentRect, context: context, date: adjustment.stampDate ?? Date())
            }
        }
    }

    private struct FrameRenderConfig {
        var insets: NSEdgeInsets
        var backgroundColor: NSColor
    }

    private static func frameRenderConfig(for adjustment: StyleAdjustment, imageSize: CGSize) -> FrameRenderConfig {
        var config = frameRenderConfig(for: adjustment.frameStyle, imageSize: imageSize)
        // 外框寬度帶小數時，照片會落在像素之間而整張重新取樣變糊；新計算一律取整數像素。
        if adjustment.filmEffects.refined {
            config.insets = NSEdgeInsets(top: config.insets.top.rounded(), left: config.insets.left.rounded(),
                                         bottom: config.insets.bottom.rounded(), right: config.insets.right.rounded())
        }
        return config
    }

    private static func frameRenderConfig(for style: FrameStyle, imageSize: CGSize) -> FrameRenderConfig {
        let shortSide = min(imageSize.width, imageSize.height)
        let thin = max(shortSide * 0.035, 14)
        let wide = max(shortSide * 0.085, 32)
        let polaroidSide = max(shortSide * 0.060, 24)
        let polaroidTop = max(shortSide * 0.060, 24)
        let polaroidBottom = max(shortSide * 0.220, 86)
        let filmSide = max(shortSide * 0.090, 34)

        switch style {
        case .whitePaperThin:
            return FrameRenderConfig(
                insets: NSEdgeInsets(top: thin, left: thin, bottom: thin, right: thin),
                backgroundColor: NSColor(white: 0.965, alpha: 1)
            )
        case .whitePaperWide:
            return FrameRenderConfig(
                insets: NSEdgeInsets(top: wide, left: wide, bottom: wide, right: wide),
                backgroundColor: NSColor(white: 0.965, alpha: 1)
            )
        case .whitePaperPolaroid:
            return FrameRenderConfig(
                insets: NSEdgeInsets(top: polaroidTop, left: polaroidSide, bottom: polaroidBottom, right: polaroidSide),
                backgroundColor: NSColor(white: 0.970, alpha: 1)
            )
        case .blackLine:
            let margin = max(shortSide * 0.030, 12)
            return FrameRenderConfig(
                insets: NSEdgeInsets(top: margin, left: margin, bottom: margin, right: margin),
                backgroundColor: NSColor(white: 0.035, alpha: 1)
            )
        case .filmStrip:
            let margin = max(shortSide * 0.025, 10)
            return FrameRenderConfig(
                insets: NSEdgeInsets(top: margin, left: filmSide, bottom: margin, right: filmSide),
                backgroundColor: NSColor(white: 0.030, alpha: 1)
            )
        case .cleanInset:
            let margin = max(shortSide * 0.055, 22)
            return FrameRenderConfig(
                insets: NSEdgeInsets(top: margin, left: margin, bottom: margin, right: margin),
                backgroundColor: NSColor(white: 0.955, alpha: 1)
            )
        case .film35:
            // 畫面短邊 24 mm、片寬 35 mm；相鄰兩格相距 2 mm，這裡各留一半。
            let unit = max(shortSide / 24, 1), edge = unit * 5.5, gap = unit
            let sideways = imageSize.height > imageSize.width
            return FrameRenderConfig(
                insets: sideways ? NSEdgeInsets(top: gap, left: edge, bottom: gap, right: edge)
                    : NSEdgeInsets(top: edge, left: gap, bottom: edge, right: gap),
                backgroundColor: NSColor(white: 0.030, alpha: 1)
            )
        }
    }

    private static func drawFrame(_ style: FrameStyle, canvas: CGRect, content: CGRect, context: CGContext) {
        let shortSide = min(content.width, content.height)
        let fine = max(shortSide * 0.004, 1.5)
        let medium = max(shortSide * 0.010, 3)

        switch style {
        case .whitePaperThin, .whitePaperWide, .whitePaperPolaroid:
            NSColor(white: 0.82, alpha: 0.28).setStroke()
            context.setLineWidth(fine)
            context.stroke(content.insetBy(dx: -fine * 0.5, dy: -fine * 0.5))
        case .blackLine:
            NSColor.black.withAlphaComponent(0.9).setStroke()
            context.setLineWidth(medium)
            context.stroke(content.insetBy(dx: -medium * 0.5, dy: -medium * 0.5))
        case .filmStrip:
            NSColor.white.withAlphaComponent(0.65).setFill()
            let stripWidth = max(content.minX, canvas.maxX - content.maxX)
            let perforationSize = CGSize(width: stripWidth * 0.34, height: stripWidth * 0.24)
            let gap = stripWidth * 0.62
            var y = canvas.minY + gap * 0.7
            while y < canvas.maxY - gap * 0.4 {
                context.fill(CGRect(
                    x: canvas.minX + stripWidth * 0.33,
                    y: y,
                    width: perforationSize.width,
                    height: perforationSize.height
                ))
                context.fill(CGRect(
                    x: canvas.maxX - stripWidth * 0.67,
                    y: y,
                    width: perforationSize.width,
                    height: perforationSize.height
                ))
                y += gap
            }
        case .cleanInset:
            NSColor(white: 0.72, alpha: 0.55).setStroke()
            context.setLineWidth(fine)
            context.stroke(content.insetBy(dx: -medium * 1.4, dy: -medium * 1.4))
        case .film35:
            // KS 齒孔：沿片長 1.981 mm、跨片寬 2.794 mm、間距 4.75 mm，外緣距片邊 2.01 mm。
            let unit = max(shortSide / 24, 1), pitch = unit * 4.75
            let sideways = content.height > content.width
            let length = sideways ? canvas.height : canvas.width, across = sideways ? canvas.width : canvas.height
            NSColor(white: 0.93, alpha: 1).setFill()
            // 每格 8 孔，孔列與畫面中心對齊；裁成其他比例時只畫完整的孔。
            for index in 0..<max(Int(length / pitch / 2 + 1), 1) {
                let offset = pitch * (CGFloat(index) + 0.5)
                guard offset + unit * 0.9905 <= length / 2 else { break }
                for center in [length / 2 - offset, length / 2 + offset] {
                    for edge in [unit * 2.01, across - unit * (2.01 + 2.794)] {
                        let hole = sideways
                            ? CGRect(x: edge, y: center - unit * 0.9905, width: unit * 2.794, height: unit * 1.981)
                            : CGRect(x: center - unit * 0.9905, y: edge, width: unit * 1.981, height: unit * 2.794)
                        context.addPath(CGPath(roundedRect: hole, cornerWidth: unit * 0.5, cornerHeight: unit * 0.5, transform: nil))
                    }
                }
            }
            context.fillPath()
        }
    }

}

extension PhotoImage {
    var cgImageOrientation: Int32 {
        switch imageOrientation {
        case .up:
            return 1
        case .down:
            return 3
        case .left:
            return 8
        case .right:
            return 6
        case .upMirrored:
            return 2
        case .downMirrored:
            return 4
        case .leftMirrored:
            return 5
        case .rightMirrored:
            return 7
        @unknown default:
            return 1
        }
    }
}
