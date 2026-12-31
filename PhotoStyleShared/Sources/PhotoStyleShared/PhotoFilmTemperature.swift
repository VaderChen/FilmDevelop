import simd

/// 沖洗溫度對成品的影響。即影即有在相片裡沖洗，拍攝當下的氣溫直接改變顏色；其他底片由沖洗店控制溫度，沒有這項資料。
///
/// Polaroid T-990（Spectra）與 T-88（669）公布 13°C（55°F）、21°C 與 35°C（95°F）三組特性曲線。先反算成各層的染料量，
/// 以 21°C 的中灰為準，讀出各層在另外兩個溫度下達到相同染料量所需的曝光差，以及染料量 0.35～1.25 之間的斜率比。
/// Spectra 低溫時紅、綠感光層慢得多，成品偏暗；高溫時兩層變快、反差下降，成品偏亮。669 的變化大得多：13°C 約慢 0.8 級，
/// 與 T-88 建議的「55°F 加 1 級」相符。溫度以介面的參考值 20°C 為不變點；最大密度的變化沒有計入。
enum PhotoFilmTemperature {
    struct Node {
        let celsius: Double
        /// 紅、綠、藍感光層損失的級數（正值為變慢）與斜率倍率。
        let loss, gain: SIMD3<Double>
    }

    static func nodes(_ stock: PhotoFilmStock) -> [Node]? {
        let normal = Node(celsius: 20, loss: .zero, gain: .init(repeating: 1))
        switch stock {
        case .filmPolaroidSpectra: // T-990
            return [Node(celsius: 13, loss: .init(0.19, 0.37, 0.02), gain: .init(0.990, 0.996, 0.868)), normal,
                    Node(celsius: 35, loss: .init(-0.16, -0.31, -0.08), gain: .init(0.927, 0.855, 0.992))]
        case .filmPolaroid669: // T-88
            return [Node(celsius: 13, loss: .init(0.92, 0.92, 0.63), gain: .init(0.810, 0.912, 0.906)), normal,
                    Node(celsius: 35, loss: .init(-0.38, -0.85, -1.13), gain: .init(1.277, 0.909, 0.743))]
        // T-779 的低溫與高溫兩圖紅層最大密度只有常溫圖的四分之三，應是不同批號；只以這兩圖互比，在 21°C 內插出基準。原圖低溫標示為「55°F／18°C」，採 13°C。
        case .filmPolaroid600:
            return [Node(celsius: 13, loss: .init(0.14, 0.35, 0.31), gain: .init(0.855, 1.029, 0.953)), normal,
                    Node(celsius: 35, loss: .init(-0.25, -0.62, -0.55), gain: .init(1.255, 0.949, 1.083))]
        case .filmPolaroid667: // T-667；T-55 的三條曲線在中灰相差不到 0.05 級，原廠也註明各溫度都不必調整曝光
            return [Node(celsius: 13, loss: .init(repeating: 0.28), gain: .init(repeating: 1.101)), normal,
                    Node(celsius: 35, loss: .init(repeating: -0.63), gain: .init(repeating: 1.118))]
        default: return nil
        }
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
