import CoreImage
import Metal

/// 顯影反應擴散的 Metal 運算版本，方程式與 PhotoFilmDevelopmentProcessor 的核心相同。
///
/// 全部步驟在同一個運算編碼器內就地更新鹽與顯影劑，不必為每一步建立約四個 Core Image
/// 通道與中間影像。不支援的裝置或任何失敗都傳回 nil，由呼叫端沿用原本的核心。
enum PhotoFilmDevelopmentField {
    private struct Parameters {
        var size: SIMD2<Int32>
        var reaction, supplied, amount: Float
        var steps, radius: Int32
    }

    /// extent 的寬高可以不是整數；傳回的場涵蓋整數範圍，邊緣一列不會只有部分覆蓋。
    static func correction(active: CIImage, extent: CGRect, reaction: Double, supplied: Double, amount: Double,
                           steps: Int, weights: [CIVector], radius: Int, context: CIContext) -> CIImage? {
        let bounds = extent.integral
        guard let metal, let space = context.workingColorSpace, bounds.origin == .zero, !bounds.isEmpty,
              bounds.width <= 4096, bounds.height <= 4096, weights.count == 7, radius <= 24 else { return nil }
        let width = Int(bounds.width), height = Int(bounds.height), count = width * height
        guard let source = field(width: width, height: height), let commands = metal.queue.makeCommandBuffer() else { return nil }
        context.render(active.clampedToExtent(), to: source, commandBuffer: commands, bounds: bounds, colorSpace: space)
        guard let output = encode(source, reaction: reaction, supplied: supplied, amount: amount, steps: steps,
                                  weights: weights, radius: radius, into: commands) else { return nil }
        commands.commit()
        commands.waitUntilCompleted()
        guard commands.status == .completed else { return nil }
        let pixels = Data(bytesNoCopy: output.contents(), count: count * 16, deallocator: .custom { _, _ in _ = output })
        return CIImage(bitmapData: pixels, bytesPerRow: width * 16, size: bounds.size, format: .RGBAf, colorSpace: nil)
    }

    /// 存放感光比例的貼圖，第 0 列是影像底部。
    static func field(width: Int, height: Int) -> MTLTexture? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: width, height: height, mipmapped: false)
        descriptor.storageMode = .private
        descriptor.usage = [.shaderRead, .shaderWrite, .renderTarget]
        return metal?.device.makeTexture(descriptor: descriptor)
    }

    /// 由感光比例算出顯影倍率。傳回的點陣第 0 列是影像頂部，commands 完成後才有內容。
    static func encode(_ source: MTLTexture, reaction: Double, supplied: Double, amount: Double, steps: Int,
                       weights: [CIVector], radius: Int, into commands: MTLCommandBuffer) -> MTLBuffer? {
        let width = source.width, height = source.height, count = width * height
        guard let metal, weights.count == 7, radius <= 24,
              let salt = metal.device.makeBuffer(length: count * 16, options: .storageModePrivate),
              let developer = metal.device.makeBuffer(length: count * 4, options: .storageModePrivate),
              let scratch = metal.device.makeBuffer(length: count * 4, options: .storageModePrivate),
              let output = metal.device.makeBuffer(length: count * 16, options: .storageModeShared),
              let encoder = commands.makeComputeCommandEncoder() else { return nil }
        var parameters = Parameters(size: .init(Int32(width), Int32(height)), reaction: Float(reaction), supplied: Float(supplied),
                                    amount: Float(amount), steps: Int32(steps), radius: Int32(radius))
        var stencil = weights.flatMap { [Float($0.x), Float($0.y), Float($0.z), Float($0.w)] }
        encoder.setTexture(source, index: 0)
        encoder.setBuffer(salt, offset: 0, index: 0)
        encoder.setBytes(&parameters, length: MemoryLayout<Parameters>.stride, index: 3)
        encoder.setBytes(&stencil, length: stencil.count * 4, index: 4)
        encoder.setBuffer(output, offset: 0, index: 5)
        func run(_ state: MTLComputePipelineState, _ input: MTLBuffer, _ result: MTLBuffer) {
            encoder.setComputePipelineState(state)
            encoder.setBuffer(input, offset: 0, index: 1)
            encoder.setBuffer(result, offset: 0, index: 2)
            encoder.dispatchThreads(.init(width: width, height: height, depth: 1), threadsPerThreadgroup: .init(width: 32, height: 8, depth: 1))
        }
        // 序列編碼器會依資源相依自動排序，各步驟讀到的都是上一步的結果。
        run(metal.start, scratch, developer)
        for _ in 0..<steps {
            run(metal.react, scratch, developer)
            run(metal.horizontal, developer, scratch)
            run(metal.vertical, scratch, developer)
        }
        run(metal.finish, scratch, developer)
        encoder.endEncoding()
        return output
    }

    private struct Resources: @unchecked Sendable {
        let device: MTLDevice, queue: MTLCommandQueue
        let start, react, horizontal, vertical, finish: MTLComputePipelineState
    }
    private static let metal: Resources? = {
        guard let device = MTLCreateSystemDefaultDevice(), device.hasUnifiedMemory, device.supportsFamily(.apple4),
              let queue = device.makeCommandQueue(), let library = try? device.makeLibrary(source: code, options: nil) else { return nil }
        func pipeline(_ name: String) -> MTLComputePipelineState? {
            library.makeFunction(name: name).flatMap { try? device.makeComputePipelineState(function: $0) }
        }
        guard let start = pipeline("developmentStart"), let react = pipeline("developmentReact"),
              let horizontal = pipeline("developmentHorizontal"), let vertical = pipeline("developmentVertical"),
              let finish = pipeline("developmentFinish") else { return nil }
        return Resources(device: device, queue: queue, start: start, react: react, horizontal: horizontal, vertical: vertical, finish: finish)
    }()
    static var isAvailable: Bool { metal != nil }

    private static let code = """
    #include <metal_stdlib>
    using namespace metal;
    #define vec3 float3
    \(PhotoFilmDevelopmentProcessor.reactionHelpers)
    struct Parameters { int2 size; float reaction, supplied, amount; int steps, radius; };
    kernel void developmentStart(device float4 *salt [[buffer(0)]], device float *developer [[buffer(2)]],
        constant Parameters &k [[buffer(3)]], uint2 p [[thread_position_in_grid]]) {
        uint i=p.y*uint(k.size.x)+p.x; salt[i]=float4(1.0f); developer[i]=1.0f;
    }
    kernel void developmentReact(texture2d<float> active [[texture(0)]], device float4 *salt [[buffer(0)]],
        device float *developer [[buffer(2)]], constant Parameters &k [[buffer(3)]], uint2 p [[thread_position_in_grid]]) {
        uint i=p.y*uint(k.size.x)+p.x;
        float3 uptake=developmentUptake(active.read(p).rgb,salt[i].rgb,developer[i],k.reaction);
        salt[i].rgb=max(salt[i].rgb-uptake,float3(0.0f));
        developer[i]=max(developer[i]-1.6f*dot(uptake,float3(1.0f/3.0f)),0.0f);
    }
    float diffuse(device const float *source, constant Parameters &k, constant float *weights, int2 p, int2 axis) {
        float centre=source[p.y*k.size.x+p.x],delta=0.0f,total=weights[0];
        for(int i=1;i<=k.radius;++i) {
            int2 a=max(p-axis*i,int2(0)),b=min(p+axis*i,k.size-1);
            delta+=weights[i]*((source[a.y*k.size.x+a.x]-centre)+(source[b.y*k.size.x+b.x]-centre));
            total+=2.0f*weights[i];
        }
        return centre+delta/total;
    }
    kernel void developmentHorizontal(device const float *source [[buffer(1)]], device float *result [[buffer(2)]],
        constant Parameters &k [[buffer(3)]], constant float *weights [[buffer(4)]], uint2 p [[thread_position_in_grid]]) {
        result[p.y*uint(k.size.x)+p.x]=diffuse(source,k,weights,int2(p),int2(1,0));
    }
    kernel void developmentVertical(device const float *source [[buffer(1)]], device float *result [[buffer(2)]],
        constant Parameters &k [[buffer(3)]], constant float *weights [[buffer(4)]], uint2 p [[thread_position_in_grid]]) {
        float developer=diffuse(source,k,weights,int2(p),int2(0,1));
        result[p.y*uint(k.size.x)+p.x]=mix(clamp(developer,0.0f,1.0f),1.0f,k.supplied);
    }
    kernel void developmentFinish(texture2d<float> source [[texture(0)]], device const float4 *salt [[buffer(0)]],
        constant Parameters &k [[buffer(3)]], device float4 *output [[buffer(5)]], uint2 p [[thread_position_in_grid]]) {
        float3 active=source.read(p).rgb,referenceSalt=float3(1.0f),referenceDeveloper=float3(1.0f);
        for(int i=0;i<k.steps;++i) {
            float3 demand=growthDemand(active,referenceSalt,referenceDeveloper,k.reaction);
            float3 uptake=demand*min(float3(1.0f),referenceDeveloper/max(1.6f*demand,float3(0.0000001f)));
            referenceSalt=max(referenceSalt-uptake,float3(0.0f));
            referenceDeveloper=mix(max(referenceDeveloper-1.6f*uptake,float3(0.0f)),float3(1.0f),k.supplied);
        }
        float3 actual=max(float3(1.0f)-salt[p.y*uint(k.size.x)+p.x].rgb,float3(0.0f));
        float3 reference=max(float3(1.0f)-referenceSalt,float3(0.0f));
        float3 relative=(actual+float3(0.0001f))/(reference+float3(0.0001f));
        float3 correction=exp(clamp(log(relative),-0.7f,0.7f)*k.amount);
        // 貼圖第 0 列是影像底部，輸出點陣圖的第 0 列則是頂部。
        output[(uint(k.size.y)-1-p.y)*uint(k.size.x)+p.x]=float4(correction,1.0f);
    }
    """
}
