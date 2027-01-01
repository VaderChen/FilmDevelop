import CoreImage

/// Relative density response before the stock/print curves. Neutral is an exact bypass.
/// Lab preserves chroma for tone changes; intentional layer crossover stays in linear RGB.
public enum PhotoDeveloperChemistryProcessor {
    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static let densityHelpers = """
    float developerLogExposure(float y, vec3 curve) {
        float x=log(max(y,1.0e-10)/0.18)/log(10.0)+curve.y*0.3010299956639812;
        float z=max(x-0.3010299956639812,0.0);
        if(curve.z>0.0 && z>0.0) {
            float u=curve.z*z;
            // log(1+u)/u loses all low bits near zero in FP32. Its series
            // preserves the same curve, including continuity at neutral.
            float ratio=u<0.001 ? 1.0-u*0.5+u*u*(0.333333333333-u*0.25) : log(1.0+u)/u;
            x+=z*(ratio-1.0);
        }
        // 修訂後的高光補償：負值；越強越早開始壓縮，滿值時由中灰起。
        if(curve.z<0.0) {
            float w=-curve.z, h=max(x-0.3010299956639812*(1.0-w*w*0.04),0.0), v=w*h;
            x+=h*((v<0.001 ? 1.0-v*0.5+v*v*(0.333333333333-v*0.25) : log(1.0+v)/v)-1.0);
        }
        return x;
    }
    float developerDensity(float x,float contrast) {
        return 0.08+2.4/(1.0+exp(clamp(-4.0*0.65*contrast*x/2.4,-60.0,60.0)));
    }
    float developerInverse(float d) {
        float p=clamp((d-0.08)/2.4,0.00001,0.99999);
        float x=log(p/(1.0-p))/(4.0*0.65/2.4);
        return 0.18*exp(clamp(x*log(10.0),-60.0,25.0));
    }
    """
    private static let densityBody = """
    if(source.a<=0.0) return vec4(0.0);
    float y=dot(source.rgb/source.a,vec3(0.2126390059,0.7151686788,0.0721923154));
    float d=developerDensity(developerLogExposure(y,curve),curve.x);
    return vec4(vec3(d)*source.a,source.a);
    """
    private static let responseHelpers = PhotoExposureColor.kernel + densityHelpers + """
    float developerNoise(vec2 p) {
        return 2.0*fract(sin(dot(p,vec2(127.1,311.7))+17.0)*43758.5453)-1.0;
    }
    // 修訂後的雜訊只用小整數運算，各平台的浮點數結果完全相同；正弦的大角度誤差會讓各平台的顆粒位置不同。
    vec2 developerRemainder(vec2 v) {
        vec2 m=vec2(289.0,361.0);
        return v-m*floor((v+0.5)/m);
    }
    vec2 developerPermute(vec2 q) {
        return developerRemainder(developerRemainder(vec2(34.0,38.0)*q+1.0)*q);
    }
    float developerGrain(vec2 cell) {
        vec2 q=developerPermute(developerRemainder(vec2(cell.x)))+developerRemainder(vec2(cell.y));
        q=developerPermute(developerRemainder(q))/vec2(289.0,361.0);
        return 2.0*fract(q.x+q.y)-1.0;
    }
    float developerCell(vec2 cell, float scale) { return scale<0.0 ? developerGrain(cell) : developerNoise(cell); }
    """
    private static let responseBody = """
    if(source.a<=0.0) return vec4(0.0);
    vec3 rgb=source.rgb/source.a;
    vec3 weights=vec3(0.2126390059,0.7151686788,0.0721923154);
    float y=dot(rgb,weights);
    if(y<=1.0e-10) return source;
    float x=developerLogExposure(y,curve);
    float d=developerDensity(x,curve.x);
    if(detail.y>0.0) {
        float local=meanDensity.r/max(meanDensity.a,1.0e-10);
        float delta=d-local;
        d+=detail.y*delta/(1.0+abs(delta)/0.08);
    }
    if(detail.x>0.0) {
        vec2 p=(destCoord()-coordinates.xy)*abs(coordinates.z);
        vec2 cell=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
        float n=mix(mix(developerCell(cell,coordinates.z),developerCell(cell+vec2(1.0,0.0),coordinates.z),f.x),
                    mix(developerCell(cell+vec2(0.0,1.0),coordinates.z),developerCell(cell+vec2(1.0,1.0),coordinates.z),f.x),f.y);
        // 內插使格點之間的起伏變小；除以權重的長度後，每個像素的強度相同，不再隨輸出尺寸改變。
        if(coordinates.z<0.0) n/=sqrt((f.x*f.x+(1.0-f.x)*(1.0-f.x))*(f.y*f.y+(1.0-f.y)*(1.0-f.y)));
        d+=detail.x*n;
    }
    float target=developerInverse(d);
    // Limit extreme relative gains, retaining HDR rather than clipping RGB to white.
    target=y*clamp(target/y,0.015625,64.0);
    vec3 result=exposureLabLuminance(rgb,y,target/y,0.0);
    if(detail.z<0.5 && dot(abs(layers),vec3(1.0))>0.0) {
        result*=exp(clamp(x,-3.0,2.0)*layers*log(10.0));
        float colorY=dot(result,weights);
        // Wide-gamut RAW can contain negative channels. Color-layer gains
        // may make their weighted sum nonpositive: never divide by epsilon
        // and then try to cancel the resulting enormous chroma components.
        if(colorY<=target*0.0001) {
            result+=vec3(target-colorY);
            colorY=target;
        }
        result*=target/colorY;
        float lower=min(0.0,min(rgb.r,min(rgb.g,rgb.b)))*target/y;
        float minimum=min(result.r,min(result.g,result.b));
        if(minimum<lower) result=vec3(target)+(result-vec3(target))*clamp((target-lower)/(target-minimum),0.0,1.0);
    }
    return vec4(mix(rgb,result,amount)*source.a,source.a);
    """
    private static let responseParameters = "vec3 curve, vec3 layers, vec3 detail, vec3 coordinates, float amount"
    private static let densityKernel = PhotoGPUColorKernel.make("developerDensityField",
        parameters: "__sample source, vec3 curve", body: densityBody, helpers: densityHelpers)
    static let responseKernel = PhotoGPUColorKernel.make("developerChemistryResponse",
        parameters: "__sample source, __sample meanDensity, " + responseParameters,
        body: responseBody, destination: true, helpers: responseHelpers)

    /// 同一份公式的一般 Metal 函式，供 PhotoFilmMetalStage 使用；座標由呼叫端傳入。
    static let metalFunctions = (responseHelpers + """

    vec4 developerDensityField(vec4 source, vec3 curve) { \(densityBody) }
    vec4 developerChemistryResponse(vec4 source, vec4 meanDensity, \(responseParameters), vec2 position) {
        \(responseBody.replacingOccurrences(of: "destCoord()", with: "position"))
    }
    """).replacingOccurrences(of: "vec", with: "float")

    private static let layerKernel = PhotoGPUColorKernel.make("developerLayers", parameters: "__sample source, vec3 layers", body: """
    if(source.a<=0.0) return source;
    vec3 rgb=source.rgb/source.a;
    vec3 weights=vec3(0.2126390059,0.7151686788,0.0721923154);
    float y=dot(rgb,weights);
    if(y<=1.0e-10) return source;
    vec3 result=rgb*exp(clamp(log(y/0.18)/log(10.0),-3.0,2.0)*layers*log(10.0));
    float total=dot(result,weights);
    if(total<=y*0.0001) { result+=vec3(y-total); total=y; }
    result*=y/total;
    float lower=min(0.0,min(rgb.r,min(rgb.g,rgb.b)));
    float minimum=min(result.r,min(result.g,result.b));
    if(minimum<lower) result=vec3(y)+(result-vec3(y))*clamp((y-lower)/(y-minimum),0.0,1.0);
    return vec4(result*source.a,source.a);
    """)

    /// 三層感光層的反差差異：以中灰為準，越亮或越暗偏移越多，亮度不變。只作用在底片，不染到混合用的原片。
    static func applyLayers(to image: CIImage, effects: PhotoFilmEffects, stock: PhotoFilmStock) -> CIImage {
        let s = effects.developerChemistry.clamped()
        guard effects.developsLayers, !stock.isMonochrome, s.red != 0 || s.green != 0 || s.blue != 0,
              let layerKernel, let linear = image.matchedFromWorkingSpace(to: space),
              let output = layerKernel.apply(extent: image.extent, arguments: [linear, CIVector(x: s.red / 100, y: s.green / 100, z: s.blue / 100)]) else { return image }
        return (output.matchedToWorkingSpace(from: space) ?? image).cropped(to: image.extent)
    }

    public static func apply(to image: CIImage, settings: PhotoDeveloperSettings,
                             strength: Double = 1, monochrome: Bool = false,
                             revised: Bool = false, frame: Double = 1,
                             gridStart: SIMD2<Double> = .zero) -> CIImage {
        var s = settings.clamped()
        if monochrome { s.red = 0; s.green = 0; s.blue = 0 }
        let amount = strength.isFinite ? min(1, max(0, strength)) : 0
        let extent = image.extent
        guard amount > 0, s != .neutral, !extent.isEmpty, !extent.isInfinite,
              extent.minX.isFinite, extent.minY.isFinite,
              let responseKernel, let linear = image.matchedFromWorkingSpace(to: space) else { return image }
        let response = PhotoDeveloperResponse(s, longEdge: max(extent.width, extent.height), monochrome: monochrome, revised: revised, frame: frame, gridStart: gridStart)
        let curve = CIVector(x: response.curve.x, y: response.curve.y, z: response.curve.z)
        let mean: CIImage
        if s.acutance > 0 {
            guard let densityKernel,
                  let field = densityKernel.apply(extent: extent, arguments: [linear, curve]) else { return image }
            mean = field.clampedToExtent().applyingGaussianBlur(sigma: response.radius).cropped(to: extent)
        } else { mean = linear }
        guard let output = responseKernel.apply(extent: extent, arguments: [linear, mean, curve,
            CIVector(x: s.red / 100, y: s.green / 100, z: s.blue / 100),
            CIVector(x: response.detail.x, y: response.detail.y, z: response.detail.z),
            CIVector(x: extent.minX + response.origin.x, y: extent.minY + response.origin.y, z: response.coordinateScale), amount]) else { return image }
        return (output.matchedToWorkingSpace(from: space) ?? image).cropped(to: extent)
    }
}
