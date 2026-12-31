import CoreImage

/// 第二版的曝光、亮度、對比與 HDR（`effects_revision` 2）。
///
/// 原本的做法各有明顯的缺點：亮度在線性光中加減固定值，調低時暗部全黑、調高時整片蒙灰；對比是沒有肩部的
/// 對數直線，加強時天空爆白、減弱時白色變灰；分區曝光逐像素計算，壓低亮部會連中間調一起拖暗，也會壓平細節。
/// 現在四者都寫成同一種運算：對數亮度上的單調曲線，黑白端點固定，並以導向濾波的基底套用，讓小於邊緣的細節保持原有的反差。
/// 亮度訊號取偏向最亮通道的平均，飽和的紅花或藍天才不會單一通道先溢出而變色。與 digital_math.hpp、digital.glsl 同步。
public enum PhotoTonalCurveProcessor {
    struct Curve {
        /// 0 曝光、1 亮度與對比、2 HDR。
        let mode: Double
        let first, second: SIMD4<Double>
        /// 細節的倍率；HDR 為額外增加的量。
        let detail: Double
        /// 基底的邊緣門檻（log2 亮度的變異量）。
        let epsilon: Double
        /// 局部壓暗時補回一半的彩度（完全補回時 Lab 的 a、b 不變，皮膚會偏橘）。接近白色的皮膚與天空彩度本來就低，只降亮度會變成灰色。
        var restoresColor = false
    }

    // MARK: 參數
    /// 滑桿起步時照標示的級數，越往後越緩；到底剛好是曲線能容納的坡度，整段都看得出變化。
    private static func soften(_ value: Double, _ nominal: Double, _ limit: Double, _ pace: Double) -> Double {
        let result = limit * (1 - exp(-min(abs(value), nominal) / pace)) / (1 - exp(-nominal / pace))
        return value < 0 ? -result : result
    }

    /// 三個分區都相對中間調計算，互不推動：18% 灰以下 1 級到以下 0.25 級是純粹的中間調，
    /// 往下到 4.5 級、往上到 2 級逐漸換成暗部與亮部的調整量。
    /// - displayReferred: 來源的 1 就是白（JPEG 等）。壓低亮部時白色只跟著降四成，不會變成一片灰；RAW 有餘裕，不需要。
    /// - shoulder: 提高曝光時以平滑的肩部收到白點。底片自有肩部，RAW 之後另有顯示映射，都不需要。
    static func exposure(global: Double, highlights: Double, midtones: Double, shadows: Double,
                         displayReferred: Bool, shoulder: Bool) -> Curve? {
        guard global != 0 || highlights != 0 || midtones != 0 || shadows != 0 else { return nil }
        let high = highlights < midtones ? soften(highlights - midtones, 2, 1.8, 5) : soften(highlights - midtones, 5, 3.4, 4)
        let low = shadows > midtones ? soften(shadows - midtones, 5, 2.8, 3) : max(-5, shadows - midtones)
        let keepsWhite = displayReferred ? 0.6 * max(0, min(-high, -(midtones + high))) : 0
        let keepsBlack = 0.6 * max(0, low)
        let total = midtones + global
        func curve(_ knee: Double, _ bend: Double) -> Curve {
            Curve(mode: 0, first: .init(low, -low / 3.5, high / 2.25, midtones + global), second: .init(keepsWhite, keepsBlack, knee, bend),
                  detail: 1, epsilon: 0.01, restoresColor: high < 0 && bend == 0)
        }
        // 白點被推到 1 以上時，肩部以有理式把它收回 1。
        let open = curve(1e6, 0), top = value(0, open)
        guard shoulder, top > 1e-4 else { return open }
        let knee = min(-1.6, -0.9 * top - 0.3)
        return curve(knee, -1 / knee - 1 / (top - knee))
    }

    /// 亮度移動中間調（知覺刻度 0.5 ± 0.15），對比是通過 18% 灰的 S 形；兩者的黑與白都不動。
    static func tone(contrast: Double, brightness: Double) -> Curve? {
        let contrast = min(1, max(-1, contrast)), brightness = min(1, max(-1, brightness))
        guard abs(contrast) > 0.001 || abs(brightness) > 0.001 else { return nil }
        // S 形的彎曲量與 k 的平方成正比，取平方根讓滑桿每一格的變化相近。
        let k = abs(contrast) > 0.001 ? (contrast > 0 ? 6 : -4.6) * abs(contrast).squareRoot() : 0, half = abs(k) / 2
        let scale = k == 0 ? 1 : cosh(half * (1 - pivot)) / sinh(half)
        // 白點以上依終點的斜率延伸。
        var end = 1.0
        if k != 0 {
            let slope = half * (cosh(half) / sinh(half) - tanh(half * (1 - pivot)))
            end = k > 0 ? slope : 1 / slope
        }
        return Curve(mode: 1, first: .init(0.5 + 0.15 * brightness, k, scale, end), second: .zero,
                     detail: 1 + 0.15 * max(contrast, 0), epsilon: 0.01)
    }

    /// HDR 只壓縮大範圍的明暗；邊緣門檻放寬，中小尺度的細節完整保留並略為加強。控制點以 1.6 次方的刻度解讀，
    /// 分界落在 L* 64 附近：比一般曝光的臉部亮，拉高時臉不會跟著變暗。
    static func hdr(_ curve: PhotoStylePlan.HDRToneCurve, amount: Double) -> Curve? {
        let amount = amount.isFinite ? min(1, max(0, amount)) : 0
        guard amount > 0.0001, curve.hasVisibleEffect else { return nil }
        let p = PhotoHDRProcessor.resolvedControlPoints(curve)
        return Curve(mode: 2, first: .init(Double(p.black), Double(p.shadows), Double(p.midtones), Double(p.highlights)),
                     second: .init(Double(p.white), amount, 0, 0), detail: Double(min(40, max(0, curve.detail))) / 40, epsilon: 0.6,
                     restoresColor: true)
    }
    /// 任何強度的 S 形曲線都通過 18% 灰，調對比不會改變整張照片的亮度。
    static let pivot = 0.482

    // MARK: 核心
    private static let signalKernel = PhotoGPUColorKernel.make("tonalSignal", parameters: "__sample source", body: """
        vec3 c = max(source.rgb / max(source.a, 1.0e-20), vec3(0.0));
        vec3 q = c * c;
        float energy = q.r + q.g + q.b;
        float level = energy > 1.0e-12 ? dot(q, c) / energy : 0.0;
        float value = log2(max(level, 0.000001));
        return vec4(value, value, value, 1.0);
        """)

    private static let helpers = """
    float tonalSoftplus(float x) { return max(x, 0.0) + 0.4 * log(1.0 + exp(-abs(x) / 0.4)); }
    float tonalGate(float x) { float t = clamp(x, 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
    float tonalSinh(float u) { return u < 0.1 ? u * (1.0 + u * u / 6.0 * (1.0 + u * u / 20.0)) : 0.5 * (exp(u) - exp(-u)); }
    float tonalSlope(float a, float b) { return a > 0.0 && b > 0.0 ? 2.0 * a * b / (a + b) : 0.0; }
    float tonalHermite(float t, float y0, float y1, float m0, float m1) {
        float t2 = t * t;
        float t3 = t2 * t;
        return (2.0 * t3 - 3.0 * t2 + 1.0) * y0 + (t3 - 2.0 * t2 + t) * m0 + (3.0 * t2 - 2.0 * t3) * y1 + (t3 - t2) * m1;
    }
    float tonalExposure(float l, vec4 a, vec4 b) {
        float x = l + 2.4739311883324124;
        float y = l + a.x + a.y * (tonalSoftplus(x + 4.5) - tonalSoftplus(x + 1.0)) + a.z * (tonalSoftplus(x + 0.25) - tonalSoftplus(x - 2.0)) + a.w
            + b.x * tonalGate((x - 1.75) / 0.72) - b.y * tonalGate((-5.0 - x) / 3.5);
        float over = y - b.z;
        return over > 0.0 ? b.z + over / (1.0 + b.w * over) : y;
    }
    float tonalContrast(float l, vec4 a) {
        float v = exp2(l / 2.2);
        v = v < 1.0 ? v / ((1.0 / a.x - 2.0) * (1.0 - v) + 1.0) : 1.0 + (v - 1.0) * (1.0 - a.x) / a.x;
        float extra = max(v - 1.0, 0.0) * a.w;
        float inside = min(v, 1.0);
        if (a.y > 0.0) {
            float u = a.y * 0.5 * inside;
            float d = a.y * 0.5 * (inside - 0.482);
            v = tonalSinh(u) * a.z * 2.0 / (exp(d) + exp(-d)) + extra;
        } else if (a.y < 0.0) {
            float h = -a.y * 0.241;
            float grow = exp(h);
            float z = inside * 0.5 * (grow + 1.0 / grow) / (a.z + inside * 0.5 * (grow - 1.0 / grow));
            float u = z < 0.1 ? z * (1.0 + z * z * (1.0 / 3.0 + z * z / 5.0)) : 0.5 * log((1.0 + z) / (1.0 - z));
            v = 2.0 * u / -a.y + extra;
        }
        return 2.2 * log2(max(v, 0.000001));
    }
    float tonalRange(float l, vec4 a, float white) {
        float v = exp2(l / 1.6);
        float d0 = a.y - a.x;
        float d1 = a.z - a.y;
        float d2 = a.w - a.z;
        float d3 = white - a.w;
        float m1 = tonalSlope(d0, d1);
        float m2 = tonalSlope(d1, d2);
        float m3 = tonalSlope(d2, d3);
        float result = white + v - 1.0;
        if (v <= 0.25) { result = tonalHermite(v * 4.0, a.x, a.y, d0, m1); }
        else if (v <= 0.5) { result = tonalHermite(v * 4.0 - 1.0, a.y, a.z, m1, m2); }
        else if (v <= 0.75) { result = tonalHermite(v * 4.0 - 2.0, a.z, a.w, m2, m3); }
        else if (v <= 1.0) { result = tonalHermite(v * 4.0 - 3.0, a.w, white, m3, d3); }
        return 1.6 * log2(max(result, 0.000001));
    }
    float tonalPoint(float l, float mode, vec4 a, vec4 b) {
        return mode < 0.5 ? tonalExposure(l, a, b) : tonalContrast(l, a);
    }
    float tonalSlopeAt(float l, float mode, vec4 a, vec4 b) {
        return max((tonalPoint(l + 0.015625, mode, a, b) - tonalPoint(l - 0.015625, mode, a, b)) * 32.0, 0.0);
    }
    float tonalSegment(float t, float y0, float y1, float m0, float m1) {
        float delta = max(y1 - y0, 0.0);
        float secant = delta / 0.45;
        if (secant < 0.000001) { return mix(y0, y1, t); }
        float cross = t * (1.0 - t);
        return y0 + delta * (secant * t * t + m0 * cross) / (secant + (m0 + m1 - 2.0 * secant) * cross);
    }

    """

    private static let reconstructionKernel = PhotoGPUColorKernel.make("tonalReconstruction",
        parameters: "__sample source, __sample signal, __sample baseSignal, float mode, vec4 a, vec4 b, float detailGain, float color", body: """
        if (source.a <= 0.0) return source;
        float l = signal.r;
        float base = baseSignal.r;
        float d = l - base;
        float target = l;
        if (mode > 1.5) {
            // 白以下的提亮量依剩下的空間漸緩，不會越過白點。
            // 比基底亮的像素不壓得比自己在曲線上的位置更低，白背景靠近深色物體時才不會出現灰暈。
            float change = tonalRange(base, a, b.x) - base;
            if (d > 0.0) { change = max(change, tonalRange(l, a, b.x) - l); }
            float moved = l + b.y * (change + detailGain * d);
            float v = exp2(l / 1.6);
            float rise = exp2(moved / 1.6) - v;
            float room = max(1.0 - v, 0.0);
            target = moved;
            if (rise > 0.0) { target = room > 0.000001 ? 1.6 * log2(v + room * (1.0 - exp(-rise / room))) : l; }
        } else if (abs(d) >= 0.45) {
            target = tonalPoint(l, mode, a, b);
        } else {
            // 細節保持原有的反差；到了明顯的邊緣則平順接回曲線本身，不產生光暈。
            float middle = tonalPoint(base, mode, a, b);
            float side = d < 0.0 ? base - 0.45 : base + 0.45;
            float outer = tonalPoint(side, mode, a, b);
            float slope = tonalSlopeAt(side, mode, a, b);
            target = d < 0.0 ? tonalSegment((d + 0.45) / 0.45, outer, middle, slope, detailGain)
                : tonalSegment(d / 0.45, middle, outer, detailGain, slope);
        }
        vec3 result = source.rgb * exp2(target - l);
        float darker = target - l - (mode < 0.5 ? a.w : 0.0);
        float luminance = dot(result, vec3(0.21263900587151027, 0.7151686787677559, 0.07219231536073371));
        if (color > 0.5 && darker < 0.0 && luminance > 0.0) {
            float room = luminance / max(luminance - min(result.r, min(result.g, result.b)), 1.0e-9);
            result = vec3(luminance) + (result - vec3(luminance)) * max(1.0, min(exp2(darker / -6.0), room));
        }
        return vec4(result, source.a);
        """, helpers: helpers)

    public static func applyExposure(to image: CIImage, global: Double, highlights: Double, midtones: Double, shadows: Double,
                                     displayReferred: Bool, shoulder: Bool, renderContext: CIContext? = nil) -> CIImage {
        apply(exposure(global: global, highlights: highlights, midtones: midtones, shadows: shadows,
                       displayReferred: displayReferred, shoulder: shoulder), to: image, renderContext: renderContext)
    }
    public static func applyTone(to image: CIImage, contrast: Double, brightness: Double, renderContext: CIContext? = nil) -> CIImage {
        apply(tone(contrast: contrast, brightness: brightness), to: image, renderContext: renderContext)
    }
    public static func applyHDR(to image: CIImage, curve: PhotoStylePlan.HDRToneCurve, amount: Double, renderContext: CIContext? = nil) -> CIImage {
        apply(hdr(curve, amount: amount), to: image, renderContext: renderContext)
    }

    static func apply(_ curve: Curve?, to image: CIImage, renderContext: CIContext? = nil) -> CIImage {
        let extent = image.extent
        guard let curve, !extent.isEmpty, !extent.isInfinite, let signalKernel, let reconstructionKernel,
              let linear = image.matchedFromWorkingSpace(to: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!) else { return image }
        let shift = CGAffineTransform(translationX: -extent.minX, y: -extent.minY)
        let source = linear.transformed(by: shift)
        guard let signal = signalKernel.apply(extent: source.extent, arguments: [source]) else { return image }
        let base = PhotoFastGuidedFilter.smooth(signal, maximumSampleShortEdge: 256, epsilon: Float(curve.epsilon), renderContext: renderContext)
        func vector(_ v: SIMD4<Double>) -> CIVector { CIVector(x: v.x, y: v.y, z: v.z, w: v.w) }
        guard let output = reconstructionKernel.apply(extent: source.extent,
                arguments: [source, signal, base, curve.mode, vector(curve.first), vector(curve.second), curve.detail, curve.restoresColor ? 1.0 : 0.0])?
                .transformed(by: shift.inverted()).cropped(to: extent) else { return image }
        return output.matchedToWorkingSpace(from: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!) ?? image
    }

    // MARK: 測試與數值驗證
    static func value(_ l: Double, _ curve: Curve) -> Double {
        let a = curve.first, b = curve.second
        func gate(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }
        func softplus(_ x: Double) -> Double { max(x, 0) + 0.4 * log1p(exp(-abs(x) / 0.4)) }
        if curve.mode < 0.5 {
            let x = l - log2(0.18), dark = softplus(x + 4.5) - softplus(x + 1), bright = softplus(x + 0.25) - softplus(x - 2)
            let y = l + a.x + a.y * dark + a.z * bright + a.w + b.x * gate((x - 1.75) / 0.72) - b.y * gate((-5 - x) / 3.5)
            return y > b.z ? b.z + (y - b.z) / (1 + b.w * (y - b.z)) : y
        }
        var v = exp2(l / 2.2)
        v = v < 1 ? v / ((1 / a.x - 2) * (1 - v) + 1) : 1 + (v - 1) * (1 - a.x) / a.x
        let extra = max(v - 1, 0) * a.w, inside = min(v, 1), half = abs(a.y) / 2
        if a.y > 0 { v = sinh(half * inside) * a.z / cosh(half * (inside - pivot)) + extra }
        if a.y < 0 { v = atanh(inside * cosh(half * pivot) / (a.z + inside * sinh(half * pivot))) / half + extra }
        return 2.2 * log2(max(v, 1e-6))
    }
}
