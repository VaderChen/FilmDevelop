import CoreImage
import Metal

/// 乳劑捕獲場的 Metal 運算版本，模型與 emulsionCapture 相同。
///
/// Core Image 核心無法共用相鄰像素的結果，同一顆晶體的亂數、粒徑、角度與曝光會由附近每個像素
/// 各算一次。這裡以 16×16 像素為一組，先算出組內可能用到的晶體，各像素只判斷是否命中。
/// 不支援的裝置、極細的晶體或任何失敗都傳回 nil，由呼叫端沿用原本的核心。
enum PhotoEmulsionField {
    struct Settings {
        var size, clumping, chroma, spread, layering, pitch: Double
        var seed: UInt32
        var separation = 0.0
    }
    private struct Parameters {
        var origin: SIMD2<UInt32>, extent: SIMD2<UInt32>
        var sourceOrigin: SIMD2<Float>
        var height, size, clumping, chroma, spread, layering, pitch: Float
        var seed: UInt32
        var columns: UInt32
        var separation: Float
    }
    private static let group = 16, cellLimit = 20, crystalLimit = 832

    /// image 為以 (0,0) 為原點、已縮放到場解析度的線性影像；extent 是捕獲場的範圍。
    /// 傳回的場涵蓋整數範圍，寬高不是整數時邊緣一列也有完整資料。
    static func capture(_ image: CIImage, extent: CGRect, settings: Settings,
                        context: CIContext, tileEdge: Int?) -> CIImage? {
        pixels(image, extent: extent, settings: settings, context: context, tileEdge: tileEdge).map { self.image($0, size: extent.integral.size) }
    }

    /// 捕獲場點陣的唯讀檢視；記憶體由影像持有。
    static func image(_ field: MTLBuffer, size: CGSize) -> CIImage {
        let rowBytes = Int(size.width) * 16
        let data = Data(bytesNoCopy: field.contents(), count: rowBytes * Int(size.height), deallocator: .custom { _, _ in _ = field })
        return CIImage(bitmapData: data, bytesPerRow: rowBytes, size: size, format: .RGBAf, colorSpace: nil)
    }

    /// 同上，傳回第 0 列為影像頂部的 FP32 點陣，寬高為 extent 的整數範圍。
    static func pixels(_ image: CIImage, extent: CGRect, settings: Settings,
                       context: CIContext, tileEdge: Int?) -> MTLBuffer? {
        let bounds = extent.integral
        guard let metal, let space = context.workingColorSpace, bounds.origin == .zero, !bounds.isEmpty, bounds.width <= 4096, bounds.height <= 4096, fits(settings),
              let state = settings.separation > 0 ? (settings.layering > 0 ? separatedLayered : separated) : (settings.layering > 0 ? metal.layered : metal.single) else { return nil }
        let width = Int(bounds.width), height = Int(bounds.height), rowBytes = width * 16
        guard let output = metal.device.makeBuffer(length: rowBytes * height, options: .storageModeShared) else { return nil }
        let edge = tileEdge.map { max(group, $0 / group * group) } ?? max(width, height)
        let source = image.clampedToExtent()
        // 晶體的三點曝光最遠取樣到半徑之外，再加上雙線性的一個像素。
        let reach = 4 * settings.size * pow(3, settings.layering / 2) / settings.pitch + 2
        // 各塊寫入成品的不同範圍；同時兩塊，GPU 不必等 CPU 準備下一塊。
        var submitted: [MTLCommandBuffer] = []
        func finish(leaving count: Int) -> Bool {
            var completed = true
            while submitted.count > count {
                let commands = submitted.removeFirst()
                commands.waitUntilCompleted()
                completed = completed && commands.status == .completed
            }
            return completed
        }
        for y in stride(from: 0, to: height, by: edge) {
            for x in stride(from: 0, to: width, by: edge) {
                let w = min(edge, width - x), h = min(edge, height - y)
                let region = CGRect(x: x, y: height - y - h, width: w, height: h)
                    .insetBy(dx: -reach, dy: -reach).integral.intersection(bounds)
                let done = finish(leaving: 1) && autoreleasepool { () -> Bool in
                    let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float,
                        width: Int(region.width), height: Int(region.height), mipmapped: false)
                    descriptor.storageMode = .private
                    descriptor.usage = [.shaderRead, .shaderWrite, .renderTarget]
                    guard let texture = metal.device.makeTexture(descriptor: descriptor), let commands = metal.queue.makeCommandBuffer() else { return false }
                    context.render(source, to: texture, commandBuffer: commands, bounds: region, colorSpace: space)
                    guard let encoder = commands.makeComputeCommandEncoder() else { return false }
                    var parameters = Parameters(origin: .init(UInt32(x), UInt32(y)), extent: .init(UInt32(w), UInt32(h)),
                        sourceOrigin: .init(Float(region.minX), Float(region.minY)),
                        height: Float(height), size: Float(settings.size), clumping: Float(settings.clumping), chroma: Float(settings.chroma),
                        spread: Float(settings.spread), layering: Float(settings.layering), pitch: Float(settings.pitch),
                        seed: settings.seed, columns: UInt32(width), separation: Float(settings.separation))
                    encoder.setComputePipelineState(state)
                    encoder.setTexture(texture, index: 0)
                    encoder.setBuffer(output, offset: 0, index: 0)
                    encoder.setBytes(&parameters, length: MemoryLayout<Parameters>.stride, index: 1)
                    encoder.setThreadgroupMemoryLength(crystalLimit * 32, index: 0)
                    encoder.setThreadgroupMemoryLength(cellLimit * cellLimit * 4, index: 1)
                    encoder.setThreadgroupMemoryLength(16, index: 2)
                    encoder.dispatchThreadgroups(.init(width: (w + group - 1) / group, height: (h + group - 1) / group, depth: 1),
                        threadsPerThreadgroup: .init(width: group, height: group, depth: 1))
                    encoder.endEncoding()
                    commands.commit()
                    submitted.append(commands)
                    return true
                }
                guard done else { _ = finish(leaving: 0); return nil }
            }
        }
        return finish(leaving: 0) ? output : nil
    }

    /// 每組涵蓋的格子數須在組內記憶體的上限之內；晶體極細時沿用原本的核心。
    private static func fits(_ s: Settings) -> Bool {
        guard s.size > 0, s.pitch > 0 else { return false }
        let widest = s.spread > 0.0001 ? exp(s.spread) / sqrt(sinh(2 * s.spread) / (2 * s.spread)) : 1
        let spacing = 3.6 * s.size * pow(3, -s.layering / 2)
        return (Double(group) * s.pitch + 0.71 * spacing * widest) / spacing + 2 <= Double(cellLimit)
    }

    private struct Resources: @unchecked Sendable {
        let device: MTLDevice, queue: MTLCommandQueue, library: MTLLibrary, single, layered: MTLComputePipelineState
    }
    private static let metal: Resources? = {
        guard let device = MTLCreateSystemDefaultDevice(), device.hasUnifiedMemory, device.supports32BitFloatFiltering, let queue = device.makeCommandQueue(),
              device.maxThreadgroupMemoryLength >= crystalLimit * 32 + cellLimit * cellLimit * 4 + 16,
              let library = try? device.makeLibrary(source: PhotoEmulsionExposureProcessor.crystalFunctions + code, options: nil) else { return nil }
        guard let single = pipeline(library, layered: false), let layered = pipeline(library, layered: true) else { return nil }
        return Resources(device: device, queue: queue, library: library, single: single, layered: layered)
    }()
    private static func pipeline(_ library: MTLLibrary, layered: Bool, separated: Bool = false) -> MTLComputePipelineState? {
        let constants = MTLFunctionConstantValues(); var layered = layered, separated = separated
        constants.setConstantValue(&layered, type: .bool, index: 0)
        constants.setConstantValue(&separated, type: .bool, index: 1)
        guard let function = try? library.makeFunction(name: "emulsionField", constantValues: constants),
              let state = try? library.device.makeComputePipelineState(function: function),
              state.maxTotalThreadsPerThreadgroup >= group * group else { return nil }
        return state
    }
    // 三層顆粒獨立的變體第一次使用時才建立。
    private static let separated = metal.flatMap { pipeline($0.library, layered: false, separated: true) }
    private static let separatedLayered = metal.flatMap { pipeline($0.library, layered: true, separated: true) }
    static var isAvailable: Bool { metal != nil }

    private static let code = """
    constant bool layered [[function_constant(0)]];
    constant bool separated [[function_constant(1)]];
    constant uint cellLimit = \(cellLimit), crystalLimit = \(crystalLimit);
    struct Parameters {
        uint2 origin, extent; float2 sourceOrigin;
        float height, size, clumping, chroma, spread, layering, pitch; uint seed, columns; float separation;
    };
    struct Crystal { float2 center; float radius, cs, sn; packed_float3 exposure; };
    float4 fetch(texture2d<float> source, constant Parameters &k, float2 p) {
        constexpr sampler linearSampler(coord::pixel, address::clamp_to_edge, filter::linear);
        // Core Image 寫入貼圖時第 0 列是影像底部，與場座標同向。
        return source.sample(linearSampler,p-k.sourceOrigin);
    }
    float3 radiance(texture2d<float> source, constant Parameters &k, float2 p) {
        float4 c=fetch(source,k,p);
        return c.a>0.0f ? max(float3(0.0f),c.rgb/c.a) : float3(0.0f);
    }
    kernel void emulsionField(texture2d<float> source [[texture(0)]], device float4 *output [[buffer(0)]], constant Parameters &k [[buffer(1)]],
        threadgroup Crystal *crystals [[threadgroup(0)]], threadgroup ushort2 *cells [[threadgroup(1)]], threadgroup atomic_uint *used [[threadgroup(2)]],
        uint2 position [[thread_position_in_grid]], uint2 groupPosition [[threadgroup_position_in_grid]], uint index [[thread_index_in_threadgroup]]) {
        bool inside=all(position<k.extent);
        uint2 pixel=k.origin+position;
        float2 coord=float2(float(pixel.x)+0.5f,k.height-(float(pixel.y)+0.5f)),p=coord*k.pitch;
        float4 original=inside ? fetch(source,k,coord) : float4(0.0f);
        float3 incident=original.a>0.0f ? max(original.rgb/original.a,float3(0.0f)) : float3(0.0f);
        bool active=inside && original.a>0.0f && all(isfinite(incident));
        // 運算順序決定捨入：與原核心的兩種變體各自一致，晶體邊界上的子樣本才會判到同一側。
        const float4 offsetX=float4(-0.25f,0.25f,-0.25f,0.25f),offsetY=float4(-0.25f,-0.25f,0.25f,0.25f);
        float4 qx=layered ? p.x+offsetX*k.pitch : (coord.x+offsetX)*k.pitch;
        float4 qy=layered ? p.y+offsetY*k.pitch : (coord.y+offsetY)*k.pitch;
        // 本組像素在晶體座標中的範圍；y 軸向上。
        uint2 corner=k.origin+groupPosition*16;
        float2 low=float2(float(corner.x),k.height-float(corner.y+16))*k.pitch,high=low+16.0f*k.pitch;
        float4 remainingR=incident.r,remainingG=incident.g,remainingB=incident.b,throughput=1.0f;
        float widest=k.spread>0.0001f ? exp(k.spread)/sqrt(sinh(2*k.spread)/(2*k.spread)) : 1.0f;
        for(int layer=0;layer<3;++layer) {
            float2 crystalSize=layered ? sublayer(layer,incident,k.layering) : float2(1.0f);
            if(separated) crystalSize.y=mix(crystalSize.y,1.0f,k.separation);
            float spacing=3.6f*k.size*crystalSize.x;
            uint layerSeed=k.seed ^ (0x243f6a88u+uint(layer)*0x9e3779b9u);
            // 晶體外接圓半徑的上限；超出此距離不可能命中。
            float reach=0.35f*spacing*widest*1.001f+0.001f;
            int2 first=int2(floor((low-reach)/spacing)),last=int2(floor((high+reach)/spacing));
            int2 span=min(last-first+1,int2(cellLimit));
            uint count=uint(span.x*span.y);
            if(index==0) atomic_store_explicit(used,0u,memory_order_relaxed);
            threadgroup_barrier(mem_flags::mem_threadgroup);
            for(uint c=index;c<count;c+=256) {
                int2 candidate=first+int2(int(c)%span.x,int(c)/span.x); uint key=cellSeed(candidate,layerSeed);
                float cluster=eu(cellSeed(int2(floor(float2(candidate)/5.0f)),layerSeed));
                uint total=uint(countPoisson(key,mix(1.2f,0.9f+0.6f*cluster,k.clumping)));
                uint start=atomic_fetch_add_explicit(used,total,memory_order_relaxed);
                if(start+total>crystalLimit) total=start<crystalLimit ? crystalLimit-start : 0;
                cells[c]=ushort2(ushort(start),ushort(total));
                for(uint j=0;j<total;++j) {
                    uint h=eh(key ^ (j+1)*0x63d83595u);
                    Crystal crystal;
                    float2 center=(float2(candidate)+float2(eu(h),eu(h^0xa511e9b3u)))*spacing;
                    crystal.center=center;
                    float radius=(0.25f+0.10f*eu(h^0x3c6ef372u))*spacing;
                    if(k.spread>0.0001f) radius*=exp(k.spread*(2*eu(h^0x91e10da5u)-1))/sqrt(sinh(2*k.spread)/(2*k.spread));
                    float angle=6.2831853f*eu(h^0xbb67ae85u);
                    crystal.radius=radius; crystal.cs=cos(angle); crystal.sn=sin(angle);
                    // 一顆晶體只感受一個共同曝光，組內各像素不必重複取樣。
                    crystal.exposure=(radiance(source,k,center/k.pitch)+radiance(source,k,(center+float2(radius*0.5f,0))/k.pitch)+
                        radiance(source,k,(center-float2(radius*0.5f,0))/k.pitch))/3.0f;
                    crystals[start+j]=crystal;
                }
            }
            threadgroup_barrier(mem_flags::mem_threadgroup);
            if(!active) continue;
            float4 hits=0.0f,footprintR=0.0f,footprintG=0.0f,footprintB=0.0f;
            int2 from=max(int2(floor((p-0.25f*k.pitch-reach)/spacing))-first,int2(0));
            int2 to=min(int2(floor((p+0.25f*k.pitch+reach)/spacing))-first,span-1);
            for(int cy=from.y;cy<=to.y;++cy) for(int cx=from.x;cx<=to.x;++cx) {
                ushort2 cell=cells[cy*span.x+cx];
                for(uint j=cell.x,end=uint(cell.x)+cell.y;j<end;++j) {
                    float2 center=crystals[j].center; float radius=crystals[j].radius;
                    float4 dx=qx-center.x,dy=qy-center.y;
                    if(all(dx*dx+dy*dy>radius*radius*1.0001f)) continue;
                    float cs=crystals[j].cs,sn=crystals[j].sn;
                    // 寫明乘加合併的方式，理由同上。
                    float4 rx=fma(float4(sn),dy,cs*dx),ry=fma(float4(cs),dy,-sn*dx);
                    float4 edge=max(abs(rx),max(abs(0.5f*rx+0.8660254f*ry),abs(-0.5f*rx+0.8660254f*ry)));
                    float4 covered=select(float4(0.0f),float4(1.0f),edge<=0.8660254f*radius);
                    float3 exposure=crystals[j].exposure;
                    footprintR+=exposure.r*covered; footprintG+=exposure.g*covered; footprintB+=exposure.b*covered; hits+=covered;
                }
            }
            float3 tau=mix(float3(0.70f),layer==0?float3(0.25f,0.5f,1.35f):
                (layer==1?float3(0.5f,1.35f,0.25f):float3(1.35f,0.25f,0.5f)),k.chroma)*crystalSize.y;
            if(separated) tau=separatedDepth(layer,k.chroma,k.separation)*crystalSize.y;
            throughput*=exp(-0.70f*hits);
            float4 divisor=max(hits,1.0f);
            remainingR-=min(remainingR,footprintR/divisor)*(1.0f-exp(-tau.r*hits));
            remainingG-=min(remainingG,footprintG/divisor)*(1.0f-exp(-tau.g*hits));
            remainingB-=min(remainingB,footprintB/divisor)*(1.0f-exp(-tau.b*hits));
        }
        if(!inside) return;
        float4 result=float4(0.0f,0.0f,0.0f,max(original.a,0.0f));
        if(active) {
            float3 total=float3(0.0f); float opacity=0.0f;
            for(int s=0;s<4;++s) { total+=incident-float3(remainingR[s],remainingG[s],remainingB[s]); opacity+=1.0f-throughput[s]; }
            if(layered) total*=separated ? separatedGain(incident,k.chroma,k.layering,k.separation) : sublayerGain(incident,k.chroma,k.layering);
            result=float4(total*(0.25f*original.a),opacity*(0.25f*original.a));
        }
        output[pixel.y*k.columns+pixel.x]=result;
    }
    """
}
