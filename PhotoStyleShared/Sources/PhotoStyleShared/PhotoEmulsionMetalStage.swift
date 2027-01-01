import CoreImage
import Metal
import simd

/// 乳劑顆粒與紅暈直接在點陣上合成的版本，公式與 PhotoEmulsionExposureProcessor.apply 相同。
///
/// 運算圖為了取得一張約 384×256 的明暗遮罩，會先算出整張原尺寸權重；放大捕獲場與細化遮罩也各需要中間貼圖。
/// 這裡只讀取遮罩用得到的像素，最後一次走訪就寫出成品。捕獲場與紅暈的模糊沿用原本的實作。
extension PhotoFilmMetalStage {
    /// 先編譯各階段的函式；第一張照片解碼時就能完成，不必等到需要時才開始。
    static func prepare() {
        _ = isAvailable
        _ = PhotoEmulsionMetalResources.shared
    }

    /// 不需要計算時為 nil。
    public static func emulsion(effects: PhotoFilmEffects, amounts: PhotoToneZoneGrainAmounts, strength: Double, monochrome: Bool, stock: PhotoFilmStock? = nil,
                                sampling: PhotoEmulsionExposureProcessor.Sampling, context: CIContext) -> Pass? {
        let e = effects.clamped(), unit = PhotoEmulsionExposureProcessor.unit
        guard e.grainMode == .emulsion,
              max(amounts.shadows, max(amounts.midtones, amounts.highlights)) > 0 || e.halationAmount * strength > 0,
              let resources = PhotoEmulsionMetalResources.shared else { return nil }
        let layers = PhotoFilmGrain.active(effects: e, monochrome: monochrome, stock: stock)
        return { source, destination in
            let size = CGSize(width: source.width, height: source.height)
            guard let plan = PhotoEmulsionExposureProcessor.Plan(size: size, effects: e, monochrome: monochrome, seed: e.frameSeed ?? 0, sampling: sampling,
                                                                       separation: layers?.separation ?? 0) else { return false }
            let extent = CGRect(origin: .zero, size: plan.fieldSize), bounds = extent.integral
            let halo = unit(strength) * PhotoFilmEffects.effectAmount(e.halationAmount), ring = unit((e.halationRing ?? 0) / 100)
            let reduced = PhotoFilmHalation.edgeExtended(source.image, ring: halo > 0 ? ring : 0)
                .transformed(by: .init(scaleX: 1 / plan.scale, y: 1 / plan.scale))
            return autoreleasepool {
                guard let captured = PhotoEmulsionField.pixels(reduced, extent: extent, settings: plan.settings, context: context, tileEdge: plan.tileEdge) else { return false }
                var bounced: MTLBuffer?
                let sigma = Double(plan.fieldLongEdge) * e.halationRadius / 100 * 36 / e.relativeWidthMM(stock)
                let returning = halo > 0 && ring == 0 && sigma <= 24 ? PhotoEmulsionMetalResources.Halation(sigma: sigma, amount: Float(halo),
                    threshold: Float(PhotoFilmEffects.linearLightThreshold(e.halationThreshold)), base: Float(e.halationBase / 100),
                    single: PhotoFilmHalation.isSingleLayer(effects: e, monochrome: monochrome, stock: stock)) : nil
                if halo > 0, returning == nil {
                    let field = PhotoEmulsionField.image(captured, size: bounds.size)
                    guard let spread = PhotoEmulsionExposureProcessor.halation(reduced, captured: field, extent: ring > 0 ? bounds : extent, fieldLongEdge: plan.fieldLongEdge, effects: e, halo: halo, monochrome: monochrome, stock: stock),
                          let pixels = resources.device.makeBuffer(length: Int(bounds.width) * Int(bounds.height) * 16, options: .storageModeShared) else { return false }
                    context.render(spread.clampedToExtent(), toBitmap: pixels.contents(), rowBytes: Int(bounds.width) * 16, bounds: bounds, format: .RGBAf, colorSpace: nil)
                    bounced = pixels
                }
                let chroma = plan.settings.chroma, clumping = plan.settings.clumping
                return resources.composite(source, destination, captured: captured, bounced: bounced, halation: returning, field: bounds.size, scale: Double(plan.scale),
                    amounts: .init(Float(unit(amounts.shadows)), Float(unit(amounts.midtones)), Float(unit(amounts.highlights))),
                    chroma: chroma, clumping: clumping, ring: halo > 0 ? unit(PhotoFilmHalation.evenness(effects: e)) : 0, layers: layers)
            }
        }
    }
}

private struct PhotoEmulsionMetalResources: @unchecked Sendable {
    let device: MTLDevice, queue: MTLCommandQueue
    let sample, rows, columns, coefficients, reflect, reflectSingle, compose: MTLComputePipelineState

    /// 單一高斯的紅暈；光環由多個寬高斯組成，仍交給 Core Image。
    struct Halation { let sigma: Double, amount: Float, threshold: Float, base: Float, single: Bool }

    private struct Parameters {
        var image: SIMD2<Int32>, field: SIMD2<Int32>, grid: SIMD2<Int32>
        var sourceTexels: Int32, destinationTexels: Int32, radius: Int32
        var fieldScale: Float, absorption: Float, ring: Float, chroma: Float, clumping: Float
        var halo: Float = 0, threshold: Float = 0, base: Float = 0
        var amounts: SIMD3<Float>
        var tones: (SIMD4<Float>, SIMD4<Float>)
        /// 三層顆粒獨立時為各色的顆粒對比與獨立程度，否則為零。
        var layers: SIMD4<Float>
    }

    /// captured 與 bounced 的大小為 field；scale 是影像像素與場像素的比例。
    func composite(_ source: PhotoMetalPixels, _ destination: PhotoMetalPixels, captured: MTLBuffer, bounced: MTLBuffer?, halation: Halation?, field: CGSize, scale: Double,
                   amounts: SIMD3<Float>, chroma: Double, clumping: Double, ring: Double, layers: PhotoFilmGrain?) -> Bool {
        let bounds = CGRect(x: 0, y: 0, width: source.width, height: source.height)
        guard let commands = queue.makeCommandBuffer(),
              let sampling = PhotoFilterSampling(extent: bounds, scale: min(256 / max(1, min(bounds.width, bounds.height)), 0.5)) else { return false }
        var captured = captured, bounced = bounced
        var fieldSize = SIMD2<Int32>(Int32(field.width), Int32(field.height)), fieldScale = 1 / scale
        let tones = PhotoToneMasks.parameters(for: .layered)
        var parameters = Parameters(image: .init(Int32(source.width), Int32(source.height)), field: fieldSize, grid: .init(1, 1),
            sourceTexels: Int32(source.rowTexels), destinationTexels: Int32(destination.rowTexels), radius: 0, fieldScale: Float(fieldScale),
            absorption: Float(PhotoFilmHalation.absorption(chroma: chroma, clumping: clumping, separation: layers?.separation ?? 0)), ring: Float(ring), chroma: Float(chroma), clumping: Float(clumping),
            amounts: amounts, tones: (.init(0.18, tones.shadowStart, tones.shadowEnd, tones.highlightStart), .init(tones.highlightEnd, tones.negativeSigma, tones.positiveSigma, 0)),
            layers: layers.map { SIMD4<Float>(SIMD4($0.gain, $0.separation)) } ?? .zero)
        if let halation {
            parameters.halo = halation.amount; parameters.threshold = halation.threshold; parameters.base = halation.base
            let width = Int(field.width), height = Int(field.height)
            guard let reflected = device.makeBuffer(length: width * height * 16, options: .storageModePrivate),
                  let encoder = commands.makeComputeCommandEncoder() else { return false }
            encoder.setComputePipelineState(halation.single ? reflectSingle : reflect)
            encoder.setBuffer(captured, offset: 0, index: 0)
            encoder.setBuffer(reflected, offset: 0, index: 1)
            encoder.setBytes(&parameters, length: MemoryLayout<Parameters>.stride, index: 2)
            encoder.setBuffer(source.memory, offset: 0, index: 3)
            encoder.dispatchThreads(.init(width: width, height: height, depth: 1), threadsPerThreadgroup: .init(width: 32, height: 8, depth: 1))
            encoder.endEncoding()
            bounced = PhotoFilmMetalStage.blur(reflected, width: width, height: height, sigma: halation.sigma, commands)
            guard bounced != nil else { return false }
        }
        if scale < 1 {
            // 場比影像細時先縮成影像大小，合成時逐點對應。
            func reduce(_ input: MTLBuffer) -> MTLBuffer? {
                PhotoFilmMetalStage.resize(input, width: Int(fieldSize.x), height: Int(fieldSize.y), to: source.width, source.height, scale: scale, commands)
            }
            guard let small = reduce(captured) else { return false }
            captured = small
            if let input = bounced {
                guard let small = reduce(input) else { return false }
                bounced = small
            }
            fieldSize = .init(Int32(source.width), Int32(source.height))
            fieldScale = 1
        }
        let grid = sampling.sampledExtent.size, cells = Int(grid.width) * Int(grid.height)
        parameters.field = fieldSize
        parameters.fieldScale = Float(fieldScale)
        parameters.grid = .init(Int32(grid.width), Int32(grid.height))
        parameters.radius = Int32(PhotoFastGuidedFilter.windowRadius(grid).rounded())
        guard let first = device.makeBuffer(length: cells * 32, options: .storageModePrivate),
              let second = device.makeBuffer(length: cells * 32, options: .storageModePrivate),
              let encoder = commands.makeComputeCommandEncoder() else { return false }
        encoder.setBytes(&parameters, length: MemoryLayout<Parameters>.stride, index: 2)
        encoder.setBuffer(source.memory, offset: 0, index: 3)
        func run(_ state: MTLComputePipelineState, _ input: MTLBuffer, _ output: MTLBuffer, _ width: Int, _ height: Int) {
            encoder.setComputePipelineState(state)
            encoder.setBuffer(input, offset: 0, index: 0)
            encoder.setBuffer(output, offset: 0, index: 1)
            encoder.dispatchThreads(.init(width: width, height: height, depth: 1), threadsPerThreadgroup: .init(width: 32, height: 8, depth: 1))
        }
        let width = Int(grid.width), height = Int(grid.height)
        run(sample, second, first, width, height)
        run(rows, first, second, width, height)
        run(columns, second, first, width, height)
        run(coefficients, first, second, width, height)
        run(rows, second, first, width, height)
        run(columns, first, second, width, height)
        encoder.setBuffer(captured, offset: 0, index: 4)
        encoder.setBuffer(bounced ?? captured, offset: 0, index: 5)
        var hasReturn: Int32 = bounced == nil ? 0 : 1
        encoder.setBytes(&hasReturn, length: 4, index: 6)
        run(compose, second, destination.memory, source.width, source.height)
        encoder.endEncoding()
        commands.commit()
        commands.waitUntilCompleted()
        return commands.status == .completed
    }

    static let shared: PhotoEmulsionMetalResources? = {
        guard let device = MTLCreateSystemDefaultDevice(), device.hasUnifiedMemory, let queue = device.makeCommandQueue(),
              PhotoEmulsionField.isAvailable, let library = try? device.makeLibrary(source: source, options: nil) else { return nil }
        func state(_ name: String) -> MTLComputePipelineState? { PhotoFilmMetalStage.pipeline(name, library) }
        guard let sample = state("maskSample"), let rows = state("maskRows"), let columns = state("maskColumns"),
              let coefficients = state("maskCoefficients"), let reflect = state("halationReflect"), let reflectSingle = state("halationReflectSingle"), let compose = state("emulsionCompose") else { return nil }
        return .init(device: device, queue: queue, sample: sample, rows: rows, columns: columns, coefficients: coefficients, reflect: reflect, reflectSingle: reflectSingle, compose: compose)
    }()

    /// 片基返回的光。穿過乳劑的光就是來源減去捕獲量；來源在場的像素中心以雙線性讀取。
    private static func reflection(_ name: String, _ body: String) -> String {
        """
        float4 \(name)Light(float4 source,float4 transmitted,float amount,float threshold,float base) { \(body) }
        kernel void \(name)(device const float4 *captured [[buffer(0)]], device float4 *output [[buffer(1)]], constant Parameters &k [[buffer(2)]],
            device const float4 *source [[buffer(3)]], uint2 position [[thread_position_in_grid]]) {
            int2 at=int2(position); float2 q=float2(float(at.x)+0.5f,float(k.field.y-at.y)-0.5f)/k.fieldScale-0.5f,f=fract(q);
            int2 a=clamp(int2(floor(q)),int2(0),k.image-1),b=clamp(int2(floor(q))+1,int2(0),k.image-1);
            device const float4 *low=source+(k.image.y-1-a.y)*k.sourceTexels,*high=source+(k.image.y-1-b.y)*k.sourceTexels;
            float4 light=mix(mix(low[a.x],low[b.x],f.x),mix(high[a.x],high[b.x],f.x),f.y);
            int i=at.y*k.field.x+at.x;
            output[i]=\(name)Light(light,float4(max(light.rgb-captured[i].rgb,float3(0.0f)),light.a),k.halo,k.threshold,k.base);
        }
        """
    }

    // 導向濾波的公式、取樣格與視窗同 PhotoFastGuidedFilter.smoothChannels；座標以左下角為原點，點陣第 0 列是頂部。
    private static let source = """
    #include <metal_stdlib>
    using namespace metal;
    \(PhotoToneMasks.packedHelpers)
    float4 toneWeights(float4 source, \(PhotoToneMasks.packedParameters)) {
        \(PhotoToneMasks.packedBody.replacingOccurrences(of: "vec", with: "float"))
    }
    float4 emulsionComposite(float4 source,float4 captured,float4 bounced,float4 zones,float3 amounts,float chroma,float clumping) {
        \(PhotoEmulsionExposureProcessor.compositeBody)
    }
    float4 halationComposite(float4 source,float4 captured,float4 bounced,float4 zones,float3 amounts,float absorption,float ring) {
        \(PhotoFilmHalation.compositeBody.replacingOccurrences(of: "vec", with: "float"))
    }
    float4 separatedComposite(float4 source,float4 captured,float4 bounced,float4 zones,float3 amounts,float chroma,float clumping,float separation,float3 gain) {
        \(PhotoEmulsionExposureProcessor.separatedBody)
    }
    float4 separatedHalation(float4 source,float4 captured,float4 bounced,float4 zones,float3 amounts,float absorption,float ring,float3 gain) {
        \(PhotoFilmHalation.separatedBody.replacingOccurrences(of: "vec", with: "float"))
    }
    struct Parameters {
        int2 image, field, grid;
        int sourceTexels, destinationTexels, radius;
        float fieldScale, absorption, ring, chroma, clumping, halo, threshold, base;
        float3 amounts;
        float4 tones[2], layers;
    };
    \(reflection("halationReflect", PhotoEmulsionExposureProcessor.returnBody))
    \(reflection("halationReflectSingle", PhotoEmulsionExposureProcessor.singleReturnBody))
    // 線性組合的兩個欄位一起平均：先是權重與其平方，之後是斜率與截距。
    struct Pair { float4 a, b; };
    float4 maskAt(device const float4 *source, constant Parameters &k, int2 p) {
        return toneWeights(source[(k.image.y-1-p.y)*k.sourceTexels+p.x],k.tones[0].x,k.tones[0].y,k.tones[0].z,k.tones[0].w,k.tones[1].x,k.tones[1].y,k.tones[1].z);
    }
    kernel void maskSample(device Pair *output [[buffer(1)]], constant Parameters &k [[buffer(2)]], device const float4 *source [[buffer(3)]],
        uint2 position [[thread_position_in_grid]]) {
        float2 p=(float2(position)+0.5f)*(float2(k.image)/float2(k.grid))-0.5f,corner=floor(p),f=floor((p-corner)*256.0f+0.5f)/256.0f;
        int2 a=clamp(int2(corner),int2(0),k.image-1),b=clamp(int2(corner)+1,int2(0),k.image-1);
        float4 value=mix(mix(maskAt(source,k,a),maskAt(source,k,int2(b.x,a.y)),f.x),mix(maskAt(source,k,int2(a.x,b.y)),maskAt(source,k,b),f.x),f.y);
        output[int(position.y)*k.grid.x+int(position.x)]=Pair{value,value*value};
    }
    Pair boxMean(device const Pair *input, constant Parameters &k, int2 p, int2 axis) {
        Pair sum={float4(0.0f),float4(0.0f)};
        for(int i=-k.radius;i<=k.radius;++i) {
            int2 q=clamp(p+axis*i,int2(0),k.grid-1); Pair value=input[q.y*k.grid.x+q.x];
            sum.a+=value.a; sum.b+=value.b;
        }
        float count=float(2*k.radius+1);
        return Pair{sum.a/count,sum.b/count};
    }
    kernel void maskRows(device const Pair *input [[buffer(0)]], device Pair *output [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        uint2 p [[thread_position_in_grid]]) { output[int(p.y)*k.grid.x+int(p.x)]=boxMean(input,k,int2(p),int2(1,0)); }
    kernel void maskColumns(device const Pair *input [[buffer(0)]], device Pair *output [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        uint2 p [[thread_position_in_grid]]) { output[int(p.y)*k.grid.x+int(p.x)]=boxMean(input,k,int2(p),int2(0,1)); }
    kernel void maskCoefficients(device const Pair *input [[buffer(0)]], device Pair *output [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        uint2 p [[thread_position_in_grid]]) {
        int i=int(p.y)*k.grid.x+int(p.x); float4 mean=input[i].a,variance=max(input[i].b-mean*mean,float4(0.0f)),slope=variance/(variance+0.0008f);
        output[i]=Pair{slope,mean*(1.0f-slope)};
    }
    float4 fieldAt(device const float4 *field, constant Parameters &k, int2 a, int2 b, float2 f) {
        device const float4 *low=field+(k.field.y-1-a.y)*k.field.x,*high=field+(k.field.y-1-b.y)*k.field.x;
        return mix(mix(low[a.x],low[b.x],f.x),mix(high[a.x],high[b.x],f.x),f.y);
    }
    kernel void emulsionCompose(device const Pair *grid [[buffer(0)]], device float4 *result [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        device const float4 *source [[buffer(3)]], device const float4 *captured [[buffer(4)]], device const float4 *bounced [[buffer(5)]],
        constant int &hasReturn [[buffer(6)]], uint2 position [[thread_position_in_grid]]) {
        int2 at=int2(position); float2 p=float2(float(at.x)+0.5f,float(k.image.y-at.y)-0.5f);
        float4 image=source[at.y*k.sourceTexels+at.x];
        float2 g=p*(float2(k.grid)/float2(k.image))-0.5f,f=fract(g);
        int2 a=clamp(int2(floor(g)),int2(0),k.grid-1),b=clamp(int2(floor(g))+1,int2(0),k.grid-1);
        Pair c00=grid[a.y*k.grid.x+a.x],c10=grid[a.y*k.grid.x+b.x],c01=grid[b.y*k.grid.x+a.x],c11=grid[b.y*k.grid.x+b.x];
        float4 slope=mix(mix(c00.a,c10.a,f.x),mix(c01.a,c11.a,f.x),f.y),intercept=mix(mix(c00.b,c10.b,f.x),mix(c01.b,c11.b,f.x),f.y);
        float4 zones=slope*maskAt(source,k,int2(at.x,k.image.y-1-at.y))+intercept;
        float2 q=p*k.fieldScale-0.5f,t=fract(q);
        int2 low=clamp(int2(floor(q)),int2(0),k.field-1),high=clamp(int2(floor(q))+1,int2(0),k.field-1);
        float4 grain=fieldAt(captured,k,low,high,t),back=hasReturn!=0 ? fieldAt(bounced,k,low,high,t) : float4(0.0f);
        result[at.y*k.destinationTexels+at.x]=k.layers.w>0.0f ? (k.ring>0.0f ? separatedHalation(image,grain,back,zones,k.amounts,k.absorption,k.ring,k.layers.xyz)
            : separatedComposite(image,grain,back,zones,k.amounts,k.chroma,k.clumping,k.layers.w,k.layers.xyz)) : k.ring>0.0f ? halationComposite(image,grain,back,zones,k.amounts,k.absorption,k.ring)
            : emulsionComposite(image,grain,back,zones,k.amounts,k.chroma,k.clumping);
    }
    """
}
