import CoreImage
import Foundation
import simd

/// 漏光：相機背蓋的遮光海綿老化或沒關緊，光線由縫隙照到底片。
///
/// 光由片基那一面進來，最先遇到最靠近片基的感紅層，其次是感綠層；感藍層在黃色濾層之後，幾乎收不到。漏光因此由邊緣的紅、
/// 橘，到中心轉黃，最強處接近白。三層的比例直接取自反裝底片（Redscale）的感光層模型，兩者是同一件事：光從背面照進來。
/// 黑白底片只變亮；加色乾版、即影即有等構造不同的底片得到中性的光，見 PhotoFilmStock.isRedNearestBase。
///
/// 漏光是拍攝之外多受的曝光，在乳劑捕光之前相加，之後照常顯影、印相：顆粒、反差與飽和都由底片決定，不是疊在成品上的圖層。
/// 縫隙的位置與大小、光線在底片後方擴散的距離沒有標準值，為設計值；形狀固定，同一組設定每次都相同。
public enum PhotoFilmLightLeak {
    static let defaultPosition = 90.0, defaultSpread = 50.0

    /// 縫隙沿畫面邊緣的位置、寬度（皆以短邊為 1）、亮度與光線的傾斜。
    struct Gap: Sendable { let offset, width, level, lean: Double }
    static let gaps: [Gap] = [
        .init(offset: 0, width: 0.07, level: 1, lean: 0.12),
        .init(offset: -0.2, width: 0.035, level: 0.55, lean: -0.18),
        .init(offset: 0.26, width: 0.1, level: 0.3, lean: 0.25),
        .init(offset: 0.04, width: 0.55, level: 0.1, lean: 0)
    ]
    /// 進入畫面愈深，光束愈寬的比例。
    static let divergence = 0.35
    /// 光由背面進入時三層的曝光，感紅層為 1。
    static let layers: SIMD3<Double> = {
        let sums = PhotoFilmLayerMapping.redscaleLayers.map { $0.sum() }
        return .init(1, sums[1] / sums[0], sums[2] / sums[0])
    }()

    /// 縫隙處的曝光，以線性光表示；中灰為 0.18。每 14 加一級，100 約為中灰以上七級。
    static func light(_ effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> SIMD3<Double>? {
        let amount = min(100, max(0, effects.lightLeak ?? 0)) / 100
        guard amount > 0, strength.isFinite, strength > 0, let stock else { return nil }
        return 0.18 * (exp2(7 * amount) - 1) * min(1, strength) * (stock.isRedNearestBase ? layers : .one)
    }

    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static let kernel = PhotoGPUColorKernel.make("lightLeak",
        parameters: "__sample src, vec3 light, vec4 place, vec2 scale", body: """
        vec2 q=(destCoord()-place.xy)*scale.x;
        float depth=max(dot(q,place.zw),0.0), along=dot(q,vec2(-place.w,place.z)), level=0.0;
        \(gaps.map { g in """
        { float opening=\(g.width)*(0.6+0.8*scale.y), width=opening+\(divergence)*depth, aside=(along-(\(g.offset))*(0.6+0.8*scale.y)-(\(g.lean))*depth)/width;
          level+=\(g.level)*opening/width*exp(-0.5*aside*aside); }
        """ }.joined(separator: "\n"))
        return vec4(src.rgb+light*(level*exp(-depth/(0.05+0.45*scale.y*scale.y))*src.a),src.a);
        """, destination: true)

    /// frame 為裁切前的整張底片；裁掉邊緣時，漏光也跟著被裁掉。
    public static func expose(_ image: CIImage, frame: CGRect, effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> CIImage {
        guard let light = light(effects, strength: strength, stock: stock), frame.width >= 1, frame.height >= 1,
              let linear = image.matchedFromWorkingSpace(to: space) else { return image }
        let place = place(effects, frame: frame), spread = min(100, max(0, effects.lightLeakSpread ?? defaultSpread)) / 100
        guard let result = kernel?.apply(extent: image.extent, arguments: [linear, CIVector(x: light.x, y: light.y, z: light.z), place,
            CIVector(x: 1 / min(frame.width, frame.height), y: spread)]) else { return image }
        return (result.matchedToWorkingSpace(from: space) ?? image).cropped(to: image.extent)
    }

    /// 縫隙在畫面邊緣的座標，以及照進畫面的方向。角度由上方中央起順時針計算。
    static func place(_ effects: PhotoFilmEffects, frame: CGRect) -> CIVector {
        let angle = min(360, max(0, effects.lightLeakPosition ?? defaultPosition)) * .pi / 180, x = sin(angle), y = cos(angle)
        let reach = min(frame.width / 2 / max(abs(x), 1e-6), frame.height / 2 / max(abs(y), 1e-6))
        return CIVector(x: frame.midX + x * reach, y: frame.midY + y * reach, z: -x, w: -y)
    }
}
