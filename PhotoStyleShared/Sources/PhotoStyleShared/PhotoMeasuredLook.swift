import CoreImage
import Foundation

/// 由相機直出的照片量得的風格：同一場景分別以標準模式與該模式拍攝，比較九個場景共數萬個色塊後擬合。
///
/// 明度是 13 個節點的單調曲線，彩度、色相與明度再依幾個色相中心微調，都在 Oklab 計算；是獨立近似，不是原廠 LUT。
/// 膚色沒有直接樣本，由色相與彩度相同的磚牆、木頭與泥土代替。C++ 與 Vulkan 使用相同公式。
public struct PhotoMeasuredLook: Sendable {
    /// 一個色相中心（度）與它附近的彩度增減、旋轉（度）、明度增減。
    struct Hue: Sendable {
        let centre, chroma, turn, light: Double
        init(_ centre: Double, _ chroma: Double, _ turn: Double, _ light: Double) {
            (self.centre, self.chroma, self.turn, self.light) = (centre, chroma, turn, light)
        }
    }
    static let toneCount = 13, hueCount = 5
    /// Oklab 明度 0、1/12 … 1 對應的輸出明度。
    let tone: [Double]
    /// 整體、暗部、亮部的彩度倍率。
    let chroma: [Double]
    /// 暗部與亮部的色偏（Oklab a、b）。
    let split: [Double]
    let hues: [Hue]

    /// 單調三次曲線在各節點的斜率（Fritsch–Carlson），以節點間距為單位；曲線不會越過相鄰的節點。
    static func slopes(_ v: [Double]) -> [Double] {
        let d = zip(v.dropFirst(), v).map { $0 - $1 }
        func end(_ a: Double, _ b: Double) -> Double {
            let m = (3 * a - b) / 2
            return m * a <= 0 ? 0 : a * b <= 0 && abs(m) > 3 * abs(a) ? 3 * a : m
        }
        return v.indices.map { i in
            if i == 0 { return end(d[0], d[1]) }
            if i == v.count - 1 { return end(d[i - 1], d[i - 2]) }
            return d[i - 1] * d[i] <= 0 ? 0 : 2 / (1 / d[i - 1] + 1 / d[i])
        }
    }

    /// 三個引擎共用的參數順序：節點、斜率、彩度、色偏，然後每個色相中心四個值（弧度）。
    public var parameters: [Double] {
        tone + Self.slopes(tone) + chroma + split + hues.flatMap { [$0.centre * .pi / 180, $0.chroma, $0.turn * .pi / 180, $0.light] }
    }
}

extension PhotoMeasuredLook {
    private static let looks: [String: PhotoMeasuredLook] = [
        // 九個場景的平均色差由 3.5 降到 1.6。
        "fujiClassicChrome": .init(tone: [0, 0.053, 0.136, 0.219, 0.307, 0.397, 0.488, 0.584, 0.677, 0.765, 0.848, 0.926, 0.998],
            chroma: [0.936, 0.751, 0.701], split: [0.0013, 0, -0.0028, 0.0009],
            hues: [.init(25, 0.091, 1.1, 0.007), .init(60, -0.014, -6.9, -0.222), .init(105, 0.003, -9, 0.268), .init(145, -0.043, 2.5, -0.102), .init(255, 0.03, -11.4, -0.039)]),
        // 平均色差 5.6 → 1.9。
        "fujiClassicNeg": .init(tone: [0, 0.061, 0.158, 0.23, 0.298, 0.378, 0.479, 0.598, 0.724, 0.823, 0.907, 0.957, 0.999],
            chroma: [0.965, 0.469, 0.536], split: [-0.0071, 0.0026, 0.0141, 0.0125],
            hues: [.init(25, 0.245, 12.5, -0.077), .init(60, -0.02, -4, -0.264), .init(105, -0.2, 1.9, -0.025), .init(145, 0.068, 14.5, 0.268), .init(255, 0.116, -2.7, 0.036)]),
        // 相機的 ETERNA Bleach Bypass；平均色差 6.7 → 1.9。
        "fuji-bleach-bypass": .init(tone: [0.016, 0.093, 0.177, 0.229, 0.286, 0.36, 0.451, 0.569, 0.707, 0.809, 0.896, 0.949, 0.997],
            chroma: [0.622, 0.506, 0.576], split: [0.0001, 0.0001, -0.0014, 0.0022],
            hues: [.init(25, 0.095, -1.3, -0.146), .init(60, -0.037, -9.7, -0.213), .init(105, -0.059, -1, 0.112), .init(145, -0.017, -2, 0.4), .init(255, -0.092, -5, 0.073)]),
    ]

    /// 有第二版實測風格的識別碼；舊照片仍使用原本手調的濾鏡。
    public static let revisedIDs = ["fujiClassicChrome", "fujiClassicNeg"]
    public static func look(id: String) -> PhotoMeasuredLook? { looks[id] }
}

public enum PhotoMeasuredLookProcessor {
    private static let linear = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!

    /// 沒有實測資料的識別碼維持原圖。
    public static func apply(to image: CIImage, id: String) -> CIImage {
        PhotoMeasuredLook.look(id: id).map { apply(to: image, look: $0) } ?? image
    }

    static func apply(to image: CIImage, look: PhotoMeasuredLook) -> CIImage {
        guard let kernel, let input = image.matchedFromWorkingSpace(to: linear) else { return image }
        // 節點與斜率補到 16 個，湊滿四個一組。
        func rows(_ values: [Double], _ count: Int) -> [CIVector] {
            let padded = values + Array(repeating: 0, count: count * 4 - values.count)
            return (0..<count).map { CIVector(x: padded[$0 * 4], y: padded[$0 * 4 + 1], z: padded[$0 * 4 + 2], w: padded[$0 * 4 + 3]) }
        }
        let p = look.parameters, n = PhotoMeasuredLook.toneCount
        let arguments: [Any] = [input] + rows(Array(p[0..<n]), 4) + rows(Array(p[n..<2 * n]), 4) + rows(Array(p[2 * n..<2 * n + 3]), 1)
            + rows(Array(p[2 * n + 3..<2 * n + 7]), 1) + rows(Array(p[(2 * n + 7)...]), PhotoMeasuredLook.hueCount)
        guard let output = kernel.apply(extent: image.extent, roiCallback: { _, rect in rect }, arguments: arguments),
              let matched = output.matchedToWorkingSpace(from: linear) else { return image }
        return matched.cropped(to: image.extent)
    }

    private static let kernel: CIKernel? = try? CIKernel.kernels(withMetalString: PhotoCameraProcessor.source + """

[[ stitchable ]] float4 measuredLook(coreimage::sampler input, float4 t0, float4 t1, float4 t2, float4 t3,
                                     float4 s0, float4 s1, float4 s2, float4 s3, float4 chromaGain, float4 split,
                                     float4 h0, float4 h1, float4 h2, float4 h3, float4 h4, destination dest) {
    float4 pixel=input.sample(input.transform(dest.coord()));
    float alpha=isfinite(pixel.a) ? clamp(pixel.a,0.0f,1.0f) : 0.0f;
    if (alpha<=0.0f) return float4(0.0f);
    float3 rgb=pixel.rgb/alpha;
    rgb=clamp(select(float3(0.0f),rgb,isfinite(rgb)),0.0f,1.0f);
    float3 lab=grToLab(rgb);
    float source=clamp(lab.x,0.0f,1.0f);
    float4 nodes[4]={t0,t1,t2,t3}, slopes[4]={s0,s1,s2,s3}, hues[5]={h0,h1,h2,h3,h4};
    int k=min(int(source*12.0f),11);
    float u=source*12.0f-float(k), v=1.0f-u;
    float L=(1.0f+2.0f*u)*v*v*nodes[k/4][k%4]+u*v*v*slopes[k/4][k%4]
        +u*u*(3.0f-2.0f*u)*nodes[(k+1)/4][(k+1)%4]-u*u*v*slopes[(k+1)/4][(k+1)%4];
    float chroma=length(lab.yz), hue=atan2(lab.z,lab.y), reliability=smoothstep(.015f,.065f,chroma);
    float3 change=float3(0.0f);
    for (int i=0;i<5;++i) change+=exp(9.0f*(cos(hue-hues[i].x)-1.0f))*reliability*hues[i].yzw;
    L=clamp(L*(1.0f+change.z*smoothstep(0.0f,.20f,chroma)),0.0f,1.0f);
    float shadow=1.0f-smoothstep(.20f,.70f,source), highlight=smoothstep(.40f,.90f,source);
    float gain=max(chromaGain.x+change.x,0.0f)*mix(1.0f,chromaGain.y,shadow)*mix(1.0f,chromaGain.z,highlight);
    float cs=cos(change.y), sn=sin(change.y);
    float2 ab=float2(cs*lab.y-sn*lab.z,sn*lab.y+cs*lab.z)*gain;
    ab+=(split.xy*shadow+split.zw*highlight)*smoothstep(0.0f,.12f,L)*(1.0f-smoothstep(.88f,1.0f,L));
    return float4(grGamut(float3(L,ab))*alpha,alpha);
}
""").first { $0.name == "measuredLook" }
}
