import simd

/// 沖洗溫度對成品的影響。即影即有在相片裡沖洗，拍攝當下的氣溫直接改變顏色；其他底片由沖洗店控制溫度，沒有這項資料。
///
/// Polaroid T-990 公布 13°C（55°F）、21°C 與 35°C（95°F）三組特性曲線。以 21°C 的中灰密度為準，讀出各層在另外兩個溫度下
/// 達到相同密度所需的曝光差，以及密度 0.45～1.35 之間的斜率比。低溫時紅、綠感光層慢得多，成品偏暗、偏藍紫；
/// 高溫時兩層變快、反差下降，成品偏亮、偏黃綠。溫度以介面的參考值 20°C 為不變點；最大密度的變化（−0.05～−0.15）沒有計入。
enum PhotoFilmTemperature {
    struct Node {
        let celsius: Double
        /// 紅、綠、藍感光層損失的級數（正值為變慢）與斜率倍率。
        let loss, gain: SIMD3<Double>
    }

    static func nodes(_ stock: PhotoFilmStock) -> [Node]? {
        guard stock == .filmPolaroidSpectra else { return nil }
        return [Node(celsius: 13, loss: .init(0.23, 0.35, 0.06), gain: .init(0.983, 0.983, 0.883)),
                Node(celsius: 20, loss: .zero, gain: .init(repeating: 1)),
                Node(celsius: 35, loss: .init(-0.18, -0.29, -0.09), gain: .init(0.913, 0.869, 0.984))]
    }

    /// 溫度之間線性內插，超出公布範圍時沿用最近一段的斜率；沒有資料的片種為 nil。
    static func response(_ stock: PhotoFilmStock, celsius: Double) -> (loss: SIMD3<Double>, gain: SIMD3<Double>)? {
        guard let nodes = nodes(stock) else { return nil }
        let upper = celsius < nodes[1].celsius ? 1 : 2
        let a = nodes[upper - 1], b = nodes[upper]
        let t = (celsius - a.celsius) / (b.celsius - a.celsius)
        return (a.loss + (b.loss - a.loss) * t, a.gain + (b.gain - a.gain) * t)
    }
}
