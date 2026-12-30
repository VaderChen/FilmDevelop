import CoreImage

/// 修訂後的白平衡（`effects_revision`）。色溫以 mired 為刻度沿黑體軌跡移動，Bradford 轉換；色調沿用系統濾鏡並放寬範圍。
/// 原本每格 18 K、最多 ±1800 K，室內鎢絲燈拉到底仍偏黃；±10 以內與原本在預設強度下相近，拉高才加速。C++ 使用相同公式。
public enum PhotoWhiteBalance {
    /// 滑桿對應的 mired；正值偏暖。50 為 55、100 為 197.5，相當於 2850 K 的鎢絲燈與日光之間的距離。
    static func shift(_ warmth: Double) -> Double {
        let x = min(1, abs(warmth) / 100), value = 22.5 * x + 175 * x * x
        return warmth < 0 ? -value : value
    }

    /// 色調換算成系統濾鏡的等效值；小幅調整與原本預設強度下相同，拉到底為兩倍。
    static func tint(_ value: Double) -> Double {
        let x = min(100, abs(value)), magnitude = x / 2 * (1 + x / 100)
        return value < 0 ? -magnitude : magnitude
    }

    /// 黑體在指定 mired 的 XYZ（Y = 1）。Kim 等人的三次近似，1667–25000 K。
    static func white(mired: Double) -> SIMD3<Double> {
        let u = mired / 1000 // 1000 / T
        let x = u > 0.25 ? ((-0.2661239 * u - 0.2343589) * u + 0.8776956) * u + 0.179910
                         : ((-3.0258469 * u + 2.1070379) * u + 0.2226347) * u + 0.240390
        let y: Double
        if u > 1 / 2.222 { y = ((-1.1063814 * x - 1.34811020) * x + 2.18555832) * x - 0.20219683 }
        else if u > 0.25 { y = ((-0.9549476 * x - 1.37418593) * x + 2.09137015) * x - 0.16748867 }
        else { y = ((3.0817580 * x - 5.87338670) * x + 3.75112997) * x - 0.37001483 }
        return .init(x / y, 1, (1 - x - y) / y)
    }

    /// 線性 sRGB 的轉換矩陣（列）。負值是正值的反向轉換，同一強度來回可以抵消。
    static func matrix(warmth: Double) -> [SIMD3<Double>] {
        let shift = shift(warmth), reference = 1e6 / 6500
        let moved = cone(white(mired: reference + abs(shift))), neutral = cone(white(mired: reference))
        let gain = shift < 0 ? neutral / moved : moved / neutral
        // sRGB → XYZ → 錐狀細胞，逐通道縮放後轉回；亮度維持不變。
        let rows = (0..<3).map { r in (0..<3).map { c in (0..<3).reduce(0.0) { $0 + toRGB[r][$1] * gain[$1] * fromRGB[$1][c] } } }
        return rows.map { .init($0[0], $0[1], $0[2]) }
    }

    /// 依中灰的亮度正規化，色溫改變時曝光不變。
    static func normalized(_ rows: [SIMD3<Double>]) -> [SIMD3<Double>] {
        let gray = rows.map { $0.x + $0.y + $0.z }
        let luminance = 0.2126390059 * gray[0] + 0.7151686788 * gray[1] + 0.0721923154 * gray[2]
        return rows.map { $0 / max(luminance, 1e-6) }
    }

    public static func apply(to image: CIImage, warmth: Double, tint value: Double) -> CIImage {
        var output = image
        if abs(value) > 0.001 {
            output = output.applyingFilter("CITemperatureAndTint", parameters: [
                "inputNeutral": CIVector(x: 6500, y: 0), "inputTargetNeutral": CIVector(x: 6500, y: -tint(value) * 0.6)
            ])
        }
        guard abs(warmth) > 0.001 else { return output }
        let rows = normalized(matrix(warmth: warmth))
        let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
        guard let linear = output.matchedFromWorkingSpace(to: space) else { return output }
        let balanced = linear.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: rows[0].x, y: rows[0].y, z: rows[0].z, w: 0),
            "inputGVector": CIVector(x: rows[1].x, y: rows[1].y, z: rows[1].z, w: 0),
            "inputBVector": CIVector(x: rows[2].x, y: rows[2].y, z: rows[2].z, w: 0),
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1)
        ])
        return balanced.matchedToWorkingSpace(from: space) ?? output
    }

    private static func cone(_ v: SIMD3<Double>) -> SIMD3<Double> {
        .init((bradford[0] * v).sum(), (bradford[1] * v).sum(), (bradford[2] * v).sum())
    }
    private static let bradford: [SIMD3<Double>] = [
        .init(0.8951, 0.2664, -0.1614), .init(-0.7502, 1.7135, 0.0367), .init(0.0389, -0.0685, 1.0296)]
    /// Bradford × sRGB→XYZ（D65），以及其反矩陣。
    static let fromRGB: [[Double]] = {
        let xyz: [[Double]] = [[0.4123907992659595, 0.357584339383878, 0.1804807884018343],
                               [0.2126390058715104, 0.7151686787677559, 0.0721923153607337],
                               [0.0193308187155918, 0.1191947797946259, 0.9505321522496608]]
        return (0..<3).map { r in (0..<3).map { c in (0..<3).reduce(0.0) { $0 + bradford[r][$1] * xyz[$1][c] } } }
    }()
    static let toRGB: [[Double]] = {
        let m = fromRGB
        func minor(_ r: Int, _ c: Int) -> Double {
            let (a, b, d, e) = ((r + 1) % 3, (r + 2) % 3, (c + 1) % 3, (c + 2) % 3)
            return m[a][d] * m[b][e] - m[a][e] * m[b][d]
        }
        let determinant = (0..<3).reduce(0.0) { $0 + m[0][$1] * minor(0, $1) }
        return (0..<3).map { r in (0..<3).map { c in minor(c, r) / determinant } }
    }()
}
