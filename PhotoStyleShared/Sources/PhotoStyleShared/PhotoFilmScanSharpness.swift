import CoreImage
import Foundation
import Metal
import simd

/// 沖印店掃描底片時的銳化，同時壓低顆粒。
///
/// 依富士第一代數位沖印機的公開專利 EP0726672（1995 年優先權，已到期）：影像分成低、中、高頻；顆粒集中在中頻，俐落感來自高頻。
/// 中、高頻只留亮度，去掉彩色顆粒；再看紅、綠、藍是否同時變化，邊緣與紋理三色一起變，三層乳劑的顆粒則各自獨立。
/// 同步的地方加強高頻，不同步的地方壓低中、高頻。黑白底片只有一層影像，顆粒會跟著變銳利，與實際掃描相同。
///
/// 掃描寬度 2760 像素與濾波順序依專利；兩次模糊都用 √2 個掃描像素（專利的 9×9 與 5×5 低通相當於 √2 與 1），增益、同步程度的範圍沒有
/// 公開數值，是以 8 台相機的原尺寸 RAW 調整的設計值：100 時邊緣約強 1.7 倍，彩色顆粒剩四成。C++ 使用相同公式（scan_sharpness.hpp）。
public enum PhotoFilmScanSharpness {
    /// 35 mm 底片一格的掃描寬度；裁切只放大底片的一部分，因此以整格換算。
    static let columns = 2760.0

    static func setting(_ effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?, longEdge: Int) -> (amount: Double, sigma: Double)? {
        let e = effects.clamped(), amount = (e.scanSharpness ?? 0) / 100 * (strength.isFinite ? min(1, max(0, strength)) : 0)
        guard stock != nil, amount > 0, e.scannerSource == .film else { return nil }
        return (amount, 2.0.squareRoot() * Double(longEdge) * e.frameScale / columns)
    }

    /// 未啟用時呼叫端不可登記這個階段：多一個階段會讓前面的運算圖提早算成點陣，已儲存的照片會差一階。
    public static func isActive(_ effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> Bool {
        setting(effects, strength: strength, stock: stock, longEdge: 1) != nil
    }

    /// 直接在點陣上分塊計算；不需要計算或裝置不支援時為 nil。
    public static func pass(effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> PhotoFilmMetalStage.Pass? {
        guard setting(effects, strength: strength, stock: stock, longEdge: 1) != nil, let resources else { return nil }
        return { source, destination in
            guard let (amount, sigma) = setting(effects, strength: strength, stock: stock, longEdge: max(source.width, source.height)),
                  source.width == destination.width, source.height == destination.height, source.width > 0, source.height > 0 else { return false }
            return resources.run(source, destination, amount: amount, weights: PhotoFilmMetalStage.weights(SIMD3<Double>(repeating: sigma)).map(\.x))
        }
    }

    /// 沒有統一記憶體的裝置使用的運算圖。
    public static func apply(to image: CIImage, effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> CIImage {
        guard let (amount, sigma) = setting(effects, strength: strength, stock: stock, longEdge: Int(max(image.extent.width, image.extent.height))),
              let kernels, let linear = image.matchedFromWorkingSpace(to: space) else { return image }
        func blur(_ image: CIImage) -> CIImage { image.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: sigma]).cropped(to: linear.extent) }
        guard let encoded = kernels.encode.apply(extent: linear.extent, arguments: [linear]) else { return image }
        let low = blur(encoded)
        guard let field = kernels.field.apply(extent: linear.extent, arguments: [linear, low]),
              let result = kernels.compose.apply(extent: linear.extent, arguments: [linear, low, blur(field), amount]) else { return image }
        return (result.matchedToWorkingSpace(from: space) ?? image).cropped(to: image.extent)
    }

    // MARK: 共用公式

    private static let formulas = """
        constant float3 LUMA=float3(0.2126f,0.7152f,0.0722f);
        static float3 scanEncoded(float4 p) {
            float3 v=clamp(p.rgb/p.a,float3(0.0f),float3(1.0f));
            return select(1.055f*pow(v,float3(1.0f/2.4f))-0.055f,12.92f*v,v<=0.0031308f);
        }
        static float4 scanSpread(float4 p) { return p.a>0.0f ? float4(scanEncoded(p)*p.a,p.a) : float4(0.0f); }
        // 低頻以外的部分；沒有內容的像素為 0。
        static float4 scanDetail(float4 p, float4 low) { return p.a>0.0f && low.a>0.0f ? float4((scanEncoded(p)-low.rgb/low.a)*p.a,p.a) : float4(0.0f); }
        // 亮度、三色同步變化的量、三色變化的總量。
        static float4 scanField(float4 m) {
            if (m.a<=0.0f) return float4(0.0f);
            float3 d=m.rgb/m.a;
            return float4(float3(dot(d,LUMA),d.x*d.y+d.y*d.z+d.x*d.z,dot(d,d))*m.a,m.a);
        }
        static float4 scanComposed(float4 p, float4 detail, float4 field, float amount) {
            if (p.a<=0.0f || detail.a<=0.0f || field.a<=0.0f) return p;
            float3 color=p.rgb/p.a, m=detail.rgb/detail.a, f=field.rgb/field.a;
            float y=dot(m,LUMA), edge=smoothstep(0.25f,0.75f,clamp(f.y/(f.z+1e-7f),0.0f,1.0f));
            float gain=amount*(-0.7f*(1.0f-edge)*f.x+(-0.5f+2.5f*edge)*(y-f.x));
            float3 o=clamp(scanEncoded(p)+gain-amount*(m-y),float3(0.0f),float3(1.0f));
            o=select(pow((o+0.055f)/1.055f,float3(2.4f)),o/12.92f,o<=0.04045f);
            return float4((o+color-clamp(color,float3(0.0f),float3(1.0f)))*p.a,p.a);
        }
        """

    // MARK: Metal

    private struct Parameters {
        var origin = SIMD2<Int32>(), image: SIMD2<Int32>
        var sourceTexels: Int32, destinationTexels: Int32, scratchTexels: Int32, radius: Int32
        var amount: Float
    }

    private struct Resources: @unchecked Sendable {
        let device: MTLDevice, queue: MTLCommandQueue, lowRows, detail, fieldRows, compose: MTLComputePipelineState
        static let tileEdge = 1024

        /// 每塊四步：低頻橫向、低頻縱向並相減、三個統計量橫向、縱向並合成。暫存只涵蓋一塊，外圍多帶兩個半徑。
        func run(_ source: PhotoMetalPixels, _ destination: PhotoMetalPixels, amount: Double, weights: [Float]) -> Bool {
            let radius = weights.count - 1, edge = Self.tileEdge, stride = min(edge, source.width) + 2 * radius, rows = min(edge, source.height) + 4 * radius
            func scratch(_ rows: Int) -> MTLBuffer? { device.makeBuffer(length: stride * rows * 16, options: .storageModePrivate) }
            guard let first = scratch(rows), let second = scratch(rows - 2 * radius), let commands = queue.makeCommandBuffer(),
                  let encoder = commands.makeComputeCommandEncoder() else { return false }
            var parameters = Parameters(image: .init(Int32(source.width), Int32(source.height)), sourceTexels: Int32(source.rowTexels),
                                        destinationTexels: Int32(destination.rowTexels), scratchTexels: Int32(stride), radius: Int32(radius), amount: Float(amount))
            encoder.setBytes(weights, length: weights.count * 4, index: 3)
            encoder.setBuffer(source.memory, offset: 0, index: 4)
            encoder.setBuffer(destination.memory, offset: 0, index: 5)
            func step(_ state: MTLComputePipelineState, _ input: MTLBuffer, _ output: MTLBuffer, _ width: Int, _ height: Int) {
                encoder.setComputePipelineState(state)
                encoder.setBuffer(input, offset: 0, index: 0)
                encoder.setBuffer(output, offset: 0, index: 1)
                encoder.dispatchThreads(.init(width: width, height: height, depth: 1), threadsPerThreadgroup: .init(width: 32, height: 8, depth: 1))
            }
            for y in Swift.stride(from: 0, to: source.height, by: edge) {
                for x in Swift.stride(from: 0, to: source.width, by: edge) {
                    let w = min(edge, source.width - x), h = min(edge, source.height - y)
                    parameters.origin = .init(Int32(x), Int32(y))
                    encoder.setBytes(&parameters, length: MemoryLayout<Parameters>.stride, index: 2)
                    step(lowRows, second, first, w + 2 * radius, h + 4 * radius)
                    step(detail, first, second, w + 2 * radius, h + 2 * radius)
                    step(fieldRows, second, first, w, h + 2 * radius)
                    encoder.setBuffer(second, offset: 0, index: 6)
                    step(compose, first, first, w, h)
                }
            }
            encoder.endEncoding()
            commands.commit()
            commands.waitUntilCompleted()
            return commands.status == .completed
        }
    }

    private static let resources: Resources? = {
        guard let device = MTLCreateSystemDefaultDevice(), device.hasUnifiedMemory, let queue = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: source, options: nil) else { return nil }
        func state(_ name: String) -> MTLComputePipelineState? { PhotoFilmMetalStage.pipeline(name, library) }
        guard let lowRows = state("lowRows"), let detail = state("detail"), let fieldRows = state("fieldRows"), let compose = state("compose") else { return nil }
        return Resources(device: device, queue: queue, lowRows: lowRows, detail: detail, fieldRows: fieldRows, compose: compose)
    }()
    static var isAvailable: Bool { resources != nil && kernels != nil }

    /// 暫存中超出影像的位置存放最近邊緣像素的值，之後的步驟可直接取用。
    private static let source = """
        #include <metal_stdlib>
        using namespace metal;
        \(formulas)
        struct Parameters { int2 origin, image; int sourceTexels, destinationTexels, scratchTexels, radius; float amount; };
        kernel void lowRows(device float4 *rows [[buffer(1)]], constant Parameters &k [[buffer(2)]], constant float *weights [[buffer(3)]],
                            device const float4 *source [[buffer(4)]], uint2 position [[thread_position_in_grid]]) {
            int2 p=int2(position), q=clamp(k.origin+p-int2(k.radius,2*k.radius),int2(0),k.image-1);
            device const float4 *row=source+q.y*k.sourceTexels;
            float4 sum=scanSpread(row[q.x])*weights[0];
            for (int i=1; i<=k.radius; ++i) sum+=(scanSpread(row[max(q.x-i,0)])+scanSpread(row[min(q.x+i,k.image.x-1)]))*weights[i];
            rows[p.y*k.scratchTexels+p.x]=sum;
        }
        kernel void detail(device const float4 *rows [[buffer(0)]], device float4 *field [[buffer(1)]], constant Parameters &k [[buffer(2)]],
                           constant float *weights [[buffer(3)]], device const float4 *source [[buffer(4)]], uint2 position [[thread_position_in_grid]]) {
            int2 p=int2(position), q=clamp(k.origin+p-k.radius,int2(0),k.image-1);
            // 由夾限後的位置取上下列，邊緣外的列才會與整張一起算時相同。
            int y=q.y-k.origin.y+2*k.radius;
            float4 sum=rows[y*k.scratchTexels+p.x]*weights[0];
            for (int i=1; i<=k.radius; ++i) sum+=(rows[(y-i)*k.scratchTexels+p.x]+rows[(y+i)*k.scratchTexels+p.x])*weights[i];
            field[p.y*k.scratchTexels+p.x]=scanDetail(source[q.y*k.sourceTexels+q.x],sum);
        }
        kernel void fieldRows(device const float4 *detail [[buffer(0)]], device float4 *rows [[buffer(1)]], constant Parameters &k [[buffer(2)]],
                              constant float *weights [[buffer(3)]], uint2 position [[thread_position_in_grid]]) {
            int2 p=int2(position);
            device const float4 *row=detail+p.y*k.scratchTexels+p.x+k.radius;
            float4 sum=scanField(row[0])*weights[0];
            for (int i=1; i<=k.radius; ++i) sum+=(scanField(row[-i])+scanField(row[i]))*weights[i];
            rows[p.y*k.scratchTexels+p.x]=sum;
        }
        kernel void compose(device const float4 *rows [[buffer(0)]], constant Parameters &k [[buffer(2)]], constant float *weights [[buffer(3)]],
                            device const float4 *source [[buffer(4)]], device float4 *result [[buffer(5)]], device const float4 *detail [[buffer(6)]],
                            uint2 position [[thread_position_in_grid]]) {
            int2 p=int2(position), q=k.origin+p;
            int y=p.y+k.radius;
            float4 sum=rows[y*k.scratchTexels+p.x]*weights[0];
            for (int i=1; i<=k.radius; ++i) sum+=(rows[(y-i)*k.scratchTexels+p.x]+rows[(y+i)*k.scratchTexels+p.x])*weights[i];
            result[q.y*k.destinationTexels+q.x]=scanComposed(source[q.y*k.sourceTexels+q.x],detail[y*k.scratchTexels+p.x+k.radius],sum,k.amount);
        }
        """

    // MARK: 運算圖

    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    /// 三個統計量很小；運算圖的中間結果可能是半精度，先放大再模糊。
    private static let kernels: (encode: CIColorKernel, field: CIColorKernel, compose: CIColorKernel)? = {
        let list = (try? CIKernel.kernels(withMetalString: """
            #include <CoreImage/CoreImage.h>
            using namespace metal; using namespace coreimage;
            \(formulas)
            [[ stitchable ]] float4 scanSharpnessEncode(coreimage::sample_t p) { return scanSpread(p); }
            [[ stitchable ]] float4 scanSharpnessField(coreimage::sample_t p, coreimage::sample_t low) { return scanField(scanDetail(p,low))*float4(1.0f,256.0f,256.0f,1.0f); }
            [[ stitchable ]] float4 scanSharpnessCompose(coreimage::sample_t p, coreimage::sample_t low, coreimage::sample_t field, float amount) {
                return scanComposed(p,scanDetail(p,low),field/float4(1.0f,256.0f,256.0f,1.0f),amount);
            }
            """)) ?? []
        func kernel(_ name: String) -> CIColorKernel? { list.first { $0.name == name } as? CIColorKernel }
        guard let encode = kernel("scanSharpnessEncode"), let field = kernel("scanSharpnessField"), let compose = kernel("scanSharpnessCompose") else { return nil }
        return (encode, field, compose)
    }()
}
