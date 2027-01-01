import CoreImage
import Foundation

/// Independent RGB emulsion study inspired by polygon-crystal capture and
/// layered Poisson transport. This is not spectral photon tracing or measured
/// chemistry. Fixed cell seeds define one particle realization for the frame.
/// Captured + transmitted = incident per pixel before display normalization.
public enum PhotoEmulsionExposureProcessor {
    /// live 僅供拖曳中的小圖：細顆粒底片原本會以 3000 px 計算再縮成 1024 px，
    /// 改以固定上限取樣；放開後仍用 preview 的完整取樣。
    public enum Sampling: Sendable { case reference, preview, live }
    static let liveFieldLongEdge: Double = 1536
    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    static var kernelsAreAvailable: Bool { field != nil && transmission != nil && composite != nil && returned != nil }
    public static func apply(to image: CIImage, effects: PhotoFilmEffects,
                             amounts: PhotoToneZoneGrainAmounts, strength: Double = 1,
                             monochrome: Bool = false, seed: UInt32 = 0, renderContext: CIContext? = nil, sampling: Sampling = .reference,
                             stock: PhotoFilmStock? = nil) -> CIImage {
        let e = effects.clamped(), layers = PhotoFilmGrain.active(effects: e, monochrome: monochrome, stock: stock)
        func kernel(_ name: String) -> CIKernel? {
            let variant = (e.grainLayering ?? 0) > 0 ? (layers == nil ? layeredKernels : separatedLayeredKernels) : (layers == nil ? kernels : separatedKernels)
            return variant.first { $0.name == name }
        }
        guard e.grainMode == .emulsion,
              max(amounts.shadows, max(amounts.midtones, amounts.highlights)) > 0 || e.halationAmount * strength > 0,
              let field = kernel("emulsionCapture"), let transmission, let composite = kernel("emulsionComposite") as? CIColorKernel, returned != nil,
              let linear = image.matchedFromWorkingSpace(to: space) else { return image }
        let extent = image.extent
        let seed = seed ^ (e.frameSeed ?? 0)
        guard let plan = Plan(size: extent.size, effects: e, monochrome: monochrome, seed: seed, sampling: sampling, separation: layers?.separation ?? 0) else { return image }
        let physicalSize = plan.settings.size, layering = plan.settings.layering, layerScale = pow(3, layering / 2)
        let samplePitch = plan.settings.pitch, scale = plan.scale, fieldLongEdge = plan.fieldLongEdge
        let returnedRing = strength > 0 && e.halationAmount > 0 ? (e.halationRing ?? 0) / 100 : 0
        let source = PhotoFilmHalation.edgeExtended(linear, ring: returnedRing).transformed(by: .init(translationX: -extent.minX, y: -extent.minY))
            .transformed(by: .init(scaleX: 1 / scale, y: 1 / scale))
        let canonical = CGRect(origin: .zero, size: plan.fieldSize)
        let radius = 12 * physicalSize * layerScale / samplePitch
        // 四個子樣本最多跨一格時，共用鄰格的晶體幾何；更細的晶體仍走
        // 原路徑，避免把四個分離的小鄰域擴成很大的搜尋矩形。
        let capture = 3.6 * physicalSize / layerScale >= samplePitch * 0.5 ? (kernel("emulsionCaptureShared") ?? field) : field
        var arguments: [Any] = [source.clampedToExtent(), physicalSize, e.clumping,
            monochrome ? 0 : e.grainChroma / 100, Double(seed & 0xffff), Double(seed >> 16), e.grainDistribution / 100, samplePitch]
        if layering > 0 { arguments.append(layering) }
        if let layers { arguments.append(layers.separation) }
        guard let captureGraph = capture.apply(extent: canonical, roiCallback: { _, r in r.insetBy(dx: -radius, dy: -radius) },
            arguments: arguments) else { return image }
        // 紅暈與成品共用同一個捕獲場，避免分支重算晶體取樣。
        let tileEdge = plan.tileEdge
        let captured = renderContext.map { context in
            autoreleasepool {
                PhotoEmulsionField.capture(source, extent: canonical, settings: plan.settings, context: context, tileEdge: tileEdge)
                    ?? PhotoFilmFieldSnapshot.resolve(captureGraph, context: context, tileEdge: tileEdge)
            }
        } ?? captureGraph.insertingIntermediate(cache: true)
        let halo = min(1, max(0, strength.isFinite ? strength : 0)) * PhotoFilmEffects.effectAmount(e.halationAmount)
        let bounced: CIImage, ring = (e.halationRing ?? 0) / 100
        if halo > 0 {
            guard let spread = halation(source, captured: captured, extent: ring > 0 ? canonical.integral : canonical, fieldLongEdge: fieldLongEdge, effects: e, halo: halo, monochrome: monochrome, stock: stock) else { return image }
            bounced = spread
        } else {
            // 關閉紅暈時不建立透射、反射與模糊分支；顆粒捕獲仍照常計算。
            bounced = CIImage(color: .clear).cropped(to: canonical)
        }
        func full(_ input: CIImage) -> CIImage {
            let scaled = scale < 1 ? input.clampedToExtent().applyingFilter("CILanczosScaleTransform", parameters:
                [kCIInputScaleKey: scale, kCIInputAspectRatioKey: 1]) : input.clampedToExtent().transformed(by: .init(scaleX: scale, y: scale))
            return scaled.transformed(by: .init(translationX: extent.minX, y: extent.minY)).cropped(to: extent)
        }
        let masks = PhotoToneMasks(input: image, profile: .layered, renderContext: renderContext)
        let chroma = monochrome ? 0 : e.grainChroma / 100, clumping = e.clumping
        let inputs: [Any] = [linear, full(captured), full(bounced), masks.packed,
            CIVector(x: unit(amounts.shadows), y: unit(amounts.midtones), z: unit(amounts.highlights))]
        let gain = layers.map { CIVector(x: $0.gain.x, y: $0.gain.y, z: $0.gain.z) }
        let even = PhotoFilmHalation.evenness(effects: e)
        let ringed = halo > 0 && even > 0 ? (gain == nil ? PhotoFilmHalation.composite : PhotoFilmHalation.separatedComposite)?.apply(extent: extent,
            arguments: inputs + [PhotoFilmHalation.absorption(chroma: chroma, clumping: clumping, separation: layers?.separation ?? 0), even] + (gain.map { [$0] } ?? [])) : nil
        let separated: [Any] = layers.flatMap { layers in gain.map { [layers.separation, $0] } } ?? []
        guard let result = ringed ?? composite.apply(extent: extent, arguments: inputs + [chroma, clumping] + separated) else { return image }
        return result.matchedToWorkingSpace(from: space) ?? image
    }
    /// 穿過乳劑、由片基返回的光。extent 為捕獲場的範圍，halo 是紅暈的有效強度。
    static func halation(_ source: CIImage, captured: CIImage, extent: CGRect, fieldLongEdge: CGFloat, effects e: PhotoFilmEffects, halo: Double, monochrome: Bool, stock: PhotoFilmStock?) -> CIImage? {
        guard let remaining = transmission?.apply(extent: extent, arguments: [source, captured]),
              let reflected = (PhotoFilmHalation.isSingleLayer(effects: e, monochrome: monochrome, stock: stock) ? singleReturned : returned)?.apply(extent: extent, arguments: [source, remaining, halo, PhotoFilmEffects.linearLightThreshold(e.halationThreshold), e.halationBase / 100]) else { return nil }
        return PhotoFilmHalation.spread(reflected, extent: extent, sigma: fieldLongEdge * e.halationRadius / 100 * 36 / e.relativeWidthMM(stock),
                                        ring: (e.halationRing ?? 0) / 100, pixelsPerMM: fieldLongEdge / e.visibleWidthMM,
                                        thickness: PhotoFilmHalation.thickness(effects: e, stock: stock), reduces: e.revised)
    }

    /// 捕獲場的大小與晶體設定；運算圖與 PhotoEmulsionMetalStage 共用。
    struct Plan {
        let settings: PhotoEmulsionField.Settings
        let fieldLongEdge: CGFloat
        /// 影像像素與場像素的比例；場的範圍以左下角為原點，寬高可以不是整數。
        let scale: CGFloat, fieldSize: CGSize
        /// 匯出逐塊計算，GPU 不必一次放進整張原尺寸影像；預覽的來源小，維持整張計算。
        let tileEdge: Int?

        init?(size: CGSize, effects e: PhotoFilmEffects, monochrome: Bool, seed: UInt32, sampling: Sampling, separation: Double = 0) {
            let longEdge = max(size.width, size.height)
            guard longEdge.isFinite, longEdge > 0, size.width > 0, size.height > 0 else { return nil }
            // 3000 is the physical coordinate reference, not a minimum bitmap size.
            // Preview resolution follows the image with a grain-size sampling floor:
            // fine crystals still need enough samples to avoid inflated/aliased grain.
            // Exports retain the original bandwidth, seeds and physical dimensions.
            let physicalSize = e.grainSize * 36 / e.visibleWidthMM
            let spread = e.grainDistribution / 100
            let smallestScale = spread > 0.0001 ? exp(-spread) / sqrt(sinh(2 * spread) / (2 * spread)) : 1
            // 分層後最細的慢層更小、最粗的快層更大；取樣下限與鄰域都依實際尺寸調整。
            let layering = (e.grainLayering ?? 0) / 100, layerScale = pow(3, layering / 2)
            let samplingFloor = min(3000, ceil(2000 / (physicalSize * smallestScale / layerScale)))
            let previewLongEdge = min(3000, max(longEdge, samplingFloor))
            fieldLongEdge = switch sampling {
            case .reference: 3000
            case .preview: previewLongEdge
            case .live: min(previewLongEdge, max(longEdge, liveFieldLongEdge))
            }
            scale = longEdge / fieldLongEdge
            fieldSize = CGSize(width: size.width / scale, height: size.height / scale)
            tileEdge = sampling == .reference ? 768 : nil
            settings = .init(size: physicalSize, clumping: e.clumping, chroma: monochrome ? 0 : e.grainChroma / 100,
                             spread: spread, layering: layering, pitch: 3000 / fieldLongEdge, seed: seed, separation: separation)
        }
    }
    static func unit(_ x: Double) -> Double { x.isFinite ? min(1,max(0,x)) : 0 }
    // Exposed internally to test the raw photon budget independently from gain.
    static func capturedField(_ image: CIImage, size: Double = 1, seed: UInt32 = 0) -> CIImage? {
        field?.apply(extent: image.extent, roiCallback: { _, r in r.insetBy(dx: -24, dy: -24) },
            arguments: [image.clampedToExtent(), size, 0.0, 1.0, Double(seed & 0xffff), Double(seed >> 16), 0.0, 1.0])
    }
    /// 三個感色層各自獨立時的光學深度與平均亮度修正，見 PhotoFilmGrain。
    private static let separatedFunctions = """
    float3 separatedDepth(int layer, float chroma, float separation) {
        return mix(layerDepth(layer,chroma),2.1f*float3(layer==2,layer==1,layer==0),separation);
    }
    // 三層獨立時不再依曝光換層，粒徑差別留給感色層：感藍層最粗、感紅層最細。
    float3 separatedGain(float3 incident, float chroma, float layering, float separation) {
        float mu=1.2f*2.598076211f*(0.25f*0.25f+0.25f*0.35f+0.35f*0.35f)/3.0f;
        float3 uniform=float3(0.0f),layered=float3(0.0f);
        for(int layer=0;layer<3;++layer) {
            float3 tau=separatedDepth(layer,chroma,separation);
            uniform+=mu*(exp(-tau)-1.0f);
            layered+=mu*(exp(-tau*mix(sublayer(layer,incident,layering).y,1.0f,separation))-1.0f);
        }
        return (1.0f-exp(uniform))/(1.0f-exp(layered));
    }
    """
    /// 亂數、晶體數與分層的共用函式，供 PhotoEmulsionField 使用；內容須與 compile 內相同。
    static let crystalFunctions = """
        #include <metal_stdlib>
        using namespace metal;
        uint eh(uint x) { x^=x>>16; x*=0x7feb352du; x^=x>>15; x*=0x846ca68bu; return x^(x>>16); }
        float eu(uint x) { return (float(eh(x)>>8)+0.5f)/16777216.0f; }
        uint cellSeed(int2 p, uint seed) { return eh(uint(p.x)*0x9e3779b9u ^ uint(p.y)*0x85ebca6bu ^ seed); }
        int countPoisson(uint seed, float lambda) {
            float p=exp(-lambda), sum=p, u=eu(seed); int k=0;
            for (int i=1; i<20 && u>sum; ++i) { p*=lambda/float(i); sum+=p; k=i; }
            return k;
        }
        float2 sublayer(int layer, float3 incident, float layering) {
            float stops=log2(max(dot(incident,float3(0.2126f,0.7152f,0.0722f)),1e-6f)/0.18f);
            float t=clamp((stops+4.0f)/8.0f,0.0f,1.0f);
            float diameter=layer==0?1.7320508f:(layer==1?1.0f:0.57735027f);
            float speed=layer==0?1.8f-1.6f*t:(layer==1?1.0f:0.2f+1.6f*t);
            return float2(pow(diameter,layering),mix(1.0f,speed,layering));
        }
        float3 layerDepth(int layer, float chroma) {
            return mix(float3(0.70f),layer==0?float3(0.25f,0.5f,1.35f):
                (layer==1?float3(0.5f,1.35f,0.25f):float3(1.35f,0.25f,0.5f)),chroma);
        }
        float3 sublayerGain(float3 incident, float chroma, float layering) {
            float mu=1.2f*2.598076211f*(0.25f*0.25f+0.25f*0.35f+0.35f*0.35f)/3.0f;
            float3 uniform=float3(0.0f),layered=float3(0.0f);
            for(int layer=0;layer<3;++layer) {
                float3 tau=layerDepth(layer,chroma);
                uniform+=mu*(exp(-tau)-1.0f);
                layered+=mu*(exp(-tau*sublayer(layer,incident,layering).y)-1.0f);
            }
            return (1.0f-exp(uniform))/(1.0f-exp(layered));
        }
        \(separatedFunctions)

        """
    /// 片基返回的光；參數名稱與 emulsionReturn 相同。
    static let returnBody = """
    float y=source.a>0.0?dot(max(source.rgb/source.a,float3(0.0)),float3(0.2126,0.7152,0.0722)):0.0;
    float gate=smoothstep(threshold,threshold+0.25f,y);
    // Channel-wise substrate reflectance. The unreturned remainder escapes.
    return float4(transmitted.rgb*min(float3(1.0f),float3(0.65f,0.16f,0.035f)*exp(-float3(1.0f,1.8f,2.5f)*(base-0.5f)))*(amount*gate),source.a);
    """
    /// 彩色底片的感紅層最靠近片基；只有一層乳劑時，各色同樣返照。另外編譯，舊照片的浮點運算次序才不會改變。
    static let singleReturnBody = returnBody.replacingOccurrences(
        of: "min(float3(1.0f),float3(0.65f,0.16f,0.035f)*exp(-float3(1.0f,1.8f,2.5f)*(base-0.5f)))", with: "min(1.0f,0.65f*exp(0.5f-base))")
    /// 影像、捕獲場與返照的合成；參數名稱與 emulsionComposite 相同。
    static let compositeBody = """
    float3 weights=max(zones.rgb,float3(0.0));
    float amount=dot(weights,amounts)/max(dot(weights,float3(1.0)),0.000001f);
    // Flat-field expected absorption: three Poisson polygon layers.
    // Hex area = 3sqrt(3)/2 r², E[r²]=(.25²+.25*.35+.35²)/3.
    float mu=1.2f*2.598076211f*(0.25f*0.25f+0.25f*0.35f+0.35f*0.35f)/3.0f;
    float3 tau=mix(float3(0.70f),float3(0.25f,0.5f,1.35f),chroma);
    float3 exponent=mu*(exp(-tau)-1.0f);
    // Each layer has an independent uniform density modulation. Its
    // Poisson Laplace transform fixes mean drift from chroma/clumping.
    float3 delta=exponent*0.25f*clumping;
    float3 correction=float3(1.0f)+delta*delta/6.0f+delta*delta*delta*delta/120.0f;
    float absorption=1.0f-exp(exponent.x+exponent.y+exponent.z)*correction.x*correction.y*correction.z;
    float fraction=source.a>0.0f ? clamp(captured.a/source.a,0.0f,1.0f) : 0.0f;
    float peak=source.a>0.0f ? max(source.r,max(source.g,source.b))/source.a : 0.0f;
    // Finite developed-grain contrast saturates in HDR; radiance itself
    // is preserved and never clipped to the display interval.
    float grainMix=amount*0.35f/max(1.0f,peak);
    float3 developed=mix(source.rgb,captured.rgb/absorption,grainMix);
    // Returning light traverses the same absorption field a second time.
    developed+=bounced.rgb*fraction/absorption;
    return float4(developed,source.a);
    """
    /// 三層顆粒獨立時，各色有自己的平均吸收率與顆粒對比。
    static let separatedBody = compositeBody
        .replacingOccurrences(of: "chroma);\n", with: "chroma);\ntau=mix(tau,float3(0.0f,0.0f,2.1f),separation);\n")
        .replacingOccurrences(of: "float grainMix=amount*0.35f/max(1.0f,peak);", with: "float3 grainMix=min(amount*0.35f*gain/max(1.0f,peak),float3(1.0f));")
    // 分層另外編譯成獨立變體。把參數設為 0 雖然數學上等價，編譯器仍會重排浮點
    // 運算而改變既有成品；未分層時因此沿用原本的程式碼，也不增加計算。
    private static func compile(layered: Bool, separated: Bool = false) -> [CIKernel] {
        let source = "#define LAYERED \(layered ? 1 : 0)\n#define SEPARATED \(separated ? 1 : 0)\n" + """
        #include <metal_stdlib>
        #include <CoreImage/CoreImage.h>
        using namespace metal; using namespace coreimage;
        uint eh(uint x) { x^=x>>16; x*=0x7feb352du; x^=x>>15; x*=0x846ca68bu; return x^(x>>16); }
        float eu(uint x) { return (float(eh(x)>>8)+0.5f)/16777216.0f; }
        uint cellSeed(int2 p, uint seed) { return eh(uint(p.x)*0x9e3779b9u ^ uint(p.y)*0x85ebca6bu ^ seed); }
        // Inverse Poisson CDF. lambda <= 1.5; P(K>=20) < 4e-16.
        // Counts depend on the cell, never the querying pixel or its exposure.
        int countPoisson(uint seed, float lambda) {
            float p=exp(-lambda), sum=p, u=eu(seed); int k=0;
            for (int i=1; i<20 && u>sum; ++i) { p*=lambda/float(i); sum+=p; k=i; }
            return k;
        }
        float3 radiance(coreimage::sampler src, float2 p) {
            float4 c=src.sample(src.transform(p));
            return c.a>0.0 ? max(float3(0.0),c.rgb/c.a) : float3(0.0);
        }
        // 晶體外接圓半徑的上限。超出此距離的格子與晶體不可能命中，走訪它們只會加零；
        // 額外留下邊界容差，使需要改用原路徑的像素也維持相同判斷。
        float crystalReach(float spacing, float spread, float tolerance) {
            float widest=spread>0.0001f ? exp(spread)/sqrt(sinh(2*spread)/(2*spread)) : 1.0f;
            return 0.35f*spacing*widest*1.0001f+2.0f*tolerance;
        }
        float boundaryUncertainty(float2 p, float spacing) { return 0x1p-20f*(max(abs(p.x),abs(p.y))+spacing*3.0f+1.0f); }
        #if LAYERED
        #define LAYER_PARAMETER , float layering
        #define LAYER_ARGUMENT , layering
        #else
        #define LAYER_PARAMETER
        #define LAYER_ARGUMENT
        #endif
        #if LAYERED || SEPARATED
        // 真實負片由粗而快的晶體記錄暗部、細而慢的晶體補足亮部。x 為粒徑倍率
        // （面積比 3:1:1/3），y 為該層在此曝光下的捕光倍率；三層倍率總和固定。
        float2 sublayer(int layer, float3 incident, float layering) {
            float stops=log2(max(dot(incident,float3(0.2126f,0.7152f,0.0722f)),1e-6f)/0.18f);
            float t=clamp((stops+4.0f)/8.0f,0.0f,1.0f);
            float diameter=layer==0?1.7320508f:(layer==1?1.0f:0.57735027f);
            float speed=layer==0?1.8f-1.6f*t:(layer==1?1.0f:0.2f+1.6f*t);
            return float2(pow(diameter,layering),mix(1.0f,speed,layering));
        }
        float3 layerDepth(int layer, float chroma) {
            return mix(float3(0.70f),layer==0?float3(0.25f,0.5f,1.35f):
                (layer==1?float3(0.5f,1.35f,0.25f):float3(1.35f,0.25f,0.5f)),chroma);
        }
        // 平坦場平均吸收率之比（Poisson Laplace 轉換），讓分層不改變平均亮度。
        float3 sublayerGain(float3 incident, float chroma, float layering) {
            float mu=1.2f*2.598076211f*(0.25f*0.25f+0.25f*0.35f+0.35f*0.35f)/3.0f;
            float3 uniform=float3(0.0f),layered=float3(0.0f);
            for(int layer=0;layer<3;++layer) {
                float3 tau=layerDepth(layer,chroma);
                uniform+=mu*(exp(-tau)-1.0f);
                layered+=mu*(exp(-tau*sublayer(layer,incident,layering).y)-1.0f);
            }
            return (1.0f-exp(uniform))/(1.0f-exp(layered));
        }
        #endif
        #if SEPARATED
        #define SEPARATION_PARAMETER , float separation
        #define SEPARATION_ARGUMENT , separation
        \(separatedFunctions)
        #else
        #define SEPARATION_PARAMETER
        #define SEPARATION_ARGUMENT
        #endif
        float4 emulsionCaptureReference(coreimage::sampler src, float size, float clumping,
            float chroma, float seedLo, float seedHi, float spread, float samplePitch LAYER_PARAMETER SEPARATION_PARAMETER, destination dest) {
            float2 p=dest.coord()*samplePitch; float4 original=src.sample(src.transform(dest.coord()));
            if (!(original.a>0.0)) return float4(0.0);
            float3 incident=max(original.rgb/original.a,float3(0.0));
            if (!all(isfinite(incident))) return float4(0.0,0.0,0.0,original.a);
            uint seed=uint(seedLo)|(uint(seedHi)<<16);
            #if !LAYERED
            float spacing=3.6f*size;
            #endif
            float3 total=float3(0.0); float opacity=0.0f;
            for(int sample=0;sample<4;++sample) {
                float2 q=p+float2((sample&1)?0.25f:-0.25f,(sample&2)?0.25f:-0.25f)*samplePitch;
                float3 remaining=incident; float throughput=1.0f;
                for(int layer=0;layer<3;++layer) {
                    #if LAYERED
                    float2 crystal=sublayer(layer,incident,layering); float spacing=3.6f*size*crystal.x;
                    #endif
                    uint layerSeed=seed ^ (0x243f6a88u+uint(layer)*0x9e3779b9u);
                    int2 cell=int2(floor(q/spacing));
                    float hits=0.0; float3 footprint=float3(0.0);
                    for(int cy=-1;cy<=1;++cy) for(int cx=-1;cx<=1;++cx) {
                        int2 candidate=cell+int2(cx,cy); uint key=cellSeed(candidate,layerSeed);
                        float group=eu(cellSeed(int2(floor(float2(candidate)/5.0f)),layerSeed));
                        float lambda=mix(1.2f,0.9f+0.6f*group,clumping);
                        int count=countPoisson(key,lambda);
                        for(int j=0;j<count;++j) {
                            uint h=eh(key ^ uint(j+1)*0x63d83595u);
                            float2 center=(float2(candidate)+float2(eu(h),eu(h^0xa511e9b3u)))*spacing;
                            float radius=(0.25f+0.10f*eu(h^0x3c6ef372u))*spacing;
                            // 有界 log-uniform 粒徑變異，以 E[r²] 校正平均覆蓋面積。
                            if(spread>0.0001f) radius*=exp(spread*(2*eu(h^0x91e10da5u)-1))/sqrt(sinh(2*spread)/(2*spread));
                            float angle=6.2831853f*eu(h^0xbb67ae85u); float cs=cos(angle),sn=sin(angle);
                            float2 d=q-center; d=float2(cs*d.x+sn*d.y,-sn*d.x+cs*d.y);
                            float edge=max(abs(d.x),max(abs(0.5f*d.x+0.8660254f*d.y),abs(-0.5f*d.x+0.8660254f*d.y)));
                            if(edge<=0.8660254f*radius) {
                                // One crystal sees a common footprint exposure;
                                // finite capture capacity occludes sub-grain detail.
                                footprint+=(radiance(src,center/samplePitch)+radiance(src,(center+float2(radius*0.5f,0))/samplePitch)+
                                    radiance(src,(center-float2(radius*0.5f,0))/samplePitch))/3.0f;
                                hits+=1.0f;
                            }
                        }
                    }
                    #if LAYERED
                    float3 tau=layerDepth(layer,chroma)*crystal.y;
                    #else
                    float3 tau=mix(float3(0.70f),layer==0?float3(0.25f,0.5f,1.35f):
                        (layer==1?float3(0.5f,1.35f,0.25f):float3(1.35f,0.25f,0.5f)),chroma);
                    #endif
                    #if SEPARATED
                    tau=separatedDepth(layer,chroma,separation);
                    #if LAYERED
                    tau*=mix(crystal.y,1.0f,separation);
                    #endif
                    #endif
                    throughput*=exp(-0.70f*hits);
                    float3 capacity=hits>0.0 ? footprint/hits : float3(0.0);
                    float3 absorbed=min(remaining,capacity)*(1.0f-exp(-tau*hits));
                    remaining-=absorbed;
                }
                total+=incident-remaining; opacity+=1.0f-throughput;
            }
            // Alpha carries the scalar reverse-pass opacity (a data channel),
            // including unexposed grains. Final output restores source alpha.
            #if LAYERED && SEPARATED
            total*=separatedGain(incident,chroma,layering,separation);
            #elif LAYERED
            total*=sublayerGain(incident,chroma,layering);
            #endif
            return float4(total*(0.25f*original.a),opacity*(0.25f*original.a));
        }
        [[ stitchable ]] float4 emulsionCapture(coreimage::sampler src, float size, float clumping,
            float chroma, float seedLo, float seedHi, float spread, float samplePitch LAYER_PARAMETER SEPARATION_PARAMETER, destination dest) {
            return emulsionCaptureReference(src,size,clumping,chroma,seedLo,seedHi,spread,samplePitch LAYER_ARGUMENT SEPARATION_ARGUMENT,dest);
        }
        [[ stitchable ]] float4 emulsionCaptureShared(coreimage::sampler src, float size, float clumping,
            float chroma, float seedLo, float seedHi, float spread, float samplePitch LAYER_PARAMETER SEPARATION_PARAMETER, destination dest) {
            float2 p=dest.coord()*samplePitch; float4 original=src.sample(src.transform(dest.coord()));
            if (!(original.a>0.0)) return float4(0.0);
            float3 incident=max(original.rgb/original.a,float3(0.0));
            if (!all(isfinite(incident))) return float4(0.0,0.0,0.0,original.a);
            uint seed=uint(seedLo)|(uint(seedHi)<<16);
            #if !LAYERED
            float spacing=3.6f*size;
            #endif
            // 每個向量分量對應原本的一個子樣本；格子、晶體、圖層及最後
            // 四個樣本的累加順序維持不變，不合併或減少取樣。
            float4 qx=p.x+float4(-0.25f,0.25f,-0.25f,0.25f)*samplePitch;
            float4 qy=p.y+float4(-0.25f,-0.25f,0.25f,0.25f)*samplePitch;
            #if !LAYERED
            int4 cellsX=int4(floor(qx/spacing)),cellsY=int4(floor(qy/spacing));
            int2 lo=int2(min(cellsX.x,cellsX.y),min(cellsY.x,cellsY.z));
            int2 hi=int2(max(cellsX.x,cellsX.y),max(cellsY.x,cellsY.z));
            #endif
            float4 remainingR=incident.r,remainingG=incident.g,remainingB=incident.b,throughput=1.0f;
            for(int layer=0;layer<3;++layer) {
                #if LAYERED
                float2 crystal=sublayer(layer,incident,layering); float spacing=3.6f*size*crystal.x;
                int4 cellsX=int4(floor(qx/spacing)),cellsY=int4(floor(qy/spacing));
                int2 lo=int2(min(cellsX.x,cellsX.y),min(cellsY.x,cellsY.z));
                int2 hi=int2(max(cellsX.x,cellsX.y),max(cellsY.x,cellsY.z));
                #endif
                float4 hits=0.0f,footprintR=0.0f,footprintG=0.0f,footprintB=0.0f;
                uint layerSeed=seed ^ (0x243f6a88u+uint(layer)*0x9e3779b9u);
                // 只走訪碰得到的格子（通常不超過 2×2），並在計算角度前以距離剔除；略過的都不會命中。
                // 上面的原路徑刻意保留完整 3×3：更動它會使編譯器重排浮點，改變晶體邊緣的命中。
                float boundaryTolerance=boundaryUncertainty(p,spacing),reach=crystalReach(spacing,spread,boundaryTolerance);
                int2 first=max(lo-1,int2(floor((p-0.25f*samplePitch-reach)/spacing)));
                int2 last=min(hi+1,int2(floor((p+0.25f*samplePitch+reach)/spacing)));
                for(int cy=first.y;cy<=last.y;++cy) for(int cx=first.x;cx<=last.x;++cx) {
                    int2 candidate=int2(cx,cy); uint key=cellSeed(candidate,layerSeed);
                    float group=eu(cellSeed(int2(floor(float2(candidate)/5.0f)),layerSeed));
                    float lambda=mix(1.2f,0.9f+0.6f*group,clumping); int count=countPoisson(key,lambda);
                    bool4 nearby=(abs(cx-cellsX)<=1)&(abs(cy-cellsY)<=1);
                    for(int j=0;j<count;++j) {
                        uint h=eh(key ^ uint(j+1)*0x63d83595u);
                        float2 center=(float2(candidate)+float2(eu(h),eu(h^0xa511e9b3u)))*spacing;
                        float radius=(0.25f+0.10f*eu(h^0x3c6ef372u))*spacing;
                        if(spread>0.0001f) radius*=exp(spread*(2*eu(h^0x91e10da5u)-1))/sqrt(sinh(2*spread)/(2*spread));
                        float4 dx=qx-center.x,dy=qy-center.y; float limit=radius+2.0f*boundaryTolerance;
                        if(all(dx*dx+dy*dy>limit*limit)) continue;
                        float angle=6.2831853f*eu(h^0xbb67ae85u); float cs=cos(angle),sn=sin(angle);
                        float4 rx=cs*dx+sn*dy,ry=-sn*dx+cs*dy;
                        float4 edge=max(abs(rx),max(abs(0.5f*rx+0.8660254f*ry),abs(-0.5f*rx+0.8660254f*ry)));
                        // SIMD 與純量的乘加收縮可能在晶體邊界相差幾個 ULP。
                        // 以座標尺度保守界定不確定區域，該像素改用原路徑；
                        // 不擴張晶體、不改命中門檻，也不放寬成品誤差限制。
                        if(any(nearby&(abs(edge-0.8660254f*radius)<=boundaryTolerance)))
                            return emulsionCaptureReference(src,size,clumping,chroma,seedLo,seedHi,spread,samplePitch LAYER_ARGUMENT SEPARATION_ARGUMENT,dest);
                        bool4 covered=nearby&(edge<=0.8660254f*radius);
                        if(any(covered)) {
                            float3 exposure=(radiance(src,center/samplePitch)+radiance(src,(center+float2(radius*0.5f,0))/samplePitch)+
                                radiance(src,(center-float2(radius*0.5f,0))/samplePitch))/3.0f;
                            footprintR+=select(float4(0.0f),float4(exposure.r),covered);
                            footprintG+=select(float4(0.0f),float4(exposure.g),covered);
                            footprintB+=select(float4(0.0f),float4(exposure.b),covered);
                            hits+=select(float4(0.0f),float4(1.0f),covered);
                        }
                    }
                }
                #if LAYERED
                float3 tau=layerDepth(layer,chroma)*crystal.y;
                #else
                float3 tau=mix(float3(0.70f),layer==0?float3(0.25f,0.5f,1.35f):
                    (layer==1?float3(0.5f,1.35f,0.25f):float3(1.35f,0.25f,0.5f)),chroma);
                #endif
                #if SEPARATED
                tau=separatedDepth(layer,chroma,separation);
                #if LAYERED
                tau*=mix(crystal.y,1.0f,separation);
                #endif
                #endif
                throughput*=exp(-0.70f*hits);
                float4 divisor=max(hits,1.0f);
                remainingR-=min(remainingR,footprintR/divisor)*(1.0f-exp(-tau.r*hits));
                remainingG-=min(remainingG,footprintG/divisor)*(1.0f-exp(-tau.g*hits));
                remainingB-=min(remainingB,footprintB/divisor)*(1.0f-exp(-tau.b*hits));
            }
            float3 total=float3(0.0f); float opacity=0.0f;
            for(int s=0;s<4;++s) { total+=incident-float3(remainingR[s],remainingG[s],remainingB[s]); opacity+=1.0f-throughput[s]; }
            #if LAYERED && SEPARATED
            total*=separatedGain(incident,chroma,layering,separation);
            #elif LAYERED
            total*=sublayerGain(incident,chroma,layering);
            #endif
            return float4(total*(0.25f*original.a),opacity*(0.25f*original.a));
        }
        [[ stitchable ]] float4 emulsionTransmission(sample_t source,sample_t captured) {
            return float4(max(source.rgb-captured.rgb,float3(0.0)),source.a);
        }
        [[ stitchable ]] float4 emulsionReturn(sample_t source,sample_t transmitted,float amount,float threshold,float base) {
            \(returnBody)
        }
        [[ stitchable ]] float4 emulsionComposite(sample_t source,sample_t captured,sample_t bounced,
            sample_t zones,float3 amounts,float chroma,float clumping\(separated ? ",float separation,float3 gain" : "")) {
            \(separated ? separatedBody : compositeBody)
        }
        """
        do { return try CIKernel.kernels(withMetalString: source) }
        catch { NSLog("Emulsion kernel: %@", String(describing: error)); return [] }
    }
    private static let kernels = compile(layered: false)
    // 第一次使用分層時才編譯，不影響一般啟動。
    private static let layeredKernels = compile(layered: true)
    private static let separatedKernels = compile(layered: false, separated: true)
    private static let separatedLayeredKernels = compile(layered: true, separated: true)
    private static let field = kernels.first { $0.name == "emulsionCapture" }
    private static let transmission = kernels.first { $0.name == "emulsionTransmission" } as? CIColorKernel
    private static let returned = kernels.first { $0.name == "emulsionReturn" } as? CIColorKernel
    private static let singleReturned = (try? CIKernel.kernels(withMetalString: """
        #include <metal_stdlib>
        #include <CoreImage/CoreImage.h>
        using namespace metal;
        using namespace coreimage;
        [[ stitchable ]] float4 emulsionReturnSingle(sample_t source,sample_t transmitted,float amount,float threshold,float base) {
            \(singleReturnBody)
        }
        """))?.first as? CIColorKernel
    private static let composite = kernels.first { $0.name == "emulsionComposite" } as? CIColorKernel
}
