import Foundation
import simd

/// 增感／減感沖洗：以較高或較低的感光度拍攝，再延長或縮短顯影。
///
/// 增感 n 級代表底片少曝光 n 級。延長顯影只能追回一部分感度，因此中灰落在曲線較低的位置、暗部細節變少；
/// 直線段的斜率增加，反差與顆粒隨之變大。沖印會把中灰調回原位，掃描器與相紙則維持原本的設定，
/// 所以反差的變化會留在成品上。原廠的分層顆粒曲線在中灰下 3 級內幾乎不變，不另外增加顆粒。
///
/// 各列依序為 −1、+1、+2、+3 級；欄為趾部與肩部的位移（EV，正值表示往亮部移動）、彎曲程度的倍率、直線段斜率的倍率。
/// 0 級沒有變化，其間線性內插。
enum PhotoFilmPush {
    static let range = -1.0...3.0

    static func table(_ stock: PhotoFilmStock) -> [SIMD4<Double>]? {
        guard stock.supportsPushProcessing else { return nil }
        // Agfa F-PF-D4 的 Pull 1、Push 1～3 四條曲線，以正片密度 0.745 為中灰，加權誤差為密度 0.007～0.056。
        if stock.isMonochromeReversal {
            return [.init(-0.63, -0.44, 0.54, 0.97), .init(0.57, 0.06, 1.32, 1.08), .init(0.51, 0.41, 2.20, 0.84), .init(0.84, 0.44, 2.20, 0.82)]
        }
        // 彩色反轉片只有文字說明（反差略增、最大密度下降），沒有公布曲線，以下為設計值。
        if stock.isReversal {
            return [.init(-0.20, 0, 0.92, 0.99), .init(0.20, 0, 1.08, 1.01), .init(0.40, 0.05, 1.18, 1.00), .init(0.60, 0.10, 1.30, 0.98)]
        }
        // T-MAX P3200（F-4001）：T-MAX 顯影劑小罐各時間的曲線，依原廠建議以 10.5、13.5、15.5 分鐘對應 EI 1600、6400、12800。
        // 增感時肩部幾乎不動，與一般黑白片不同。+2 級為外推，另以大罐的 17 分鐘曲線折衷；+3 級只能在較高溫度沖洗，為設計值。
        if stock == .filmTMaxP3200 {
            return [.init(-0.78, 0, 0.74, 0.89), .init(0.89, 0.04, 1.15, 1.13), .init(1.70, 0, 1.20, 1.22), .init(2.40, 0, 1.25, 1.27)]
        }
        // Neopan 1600：D-76 的 5¼ 與 7½ 分鐘曲線對應 EI 800、1600；+1 級的位移取自 Super Prodol 4¼ 與 6¼ 分鐘，
        // 斜率取原廠 D-76 時間反差圖的 15 分鐘（EI 3200）對 7½ 分鐘。原廠建議只到 EI 3200，+2 與 +3 級為設計值。
        if stock == .filmNeopan1600 {
            return [.init(-1.06, 0.32, 1.00, 0.67), .init(1.21, 0.16, 0.92, 1.31), .init(2.20, 0.35, 0.88, 1.42), .init(3.15, 0.60, 0.85, 1.48)]
        }
        // Commercial Film（F-16）的 HC-110（B）曲線，以 3 分鐘為準；−1、+1、+2、+3 級對應 2、5、8、12 分鐘。感度只各增 0.2～0.4 級，
        // 增感時大半的曝光不足都留在趾部。
        if stock == .filmCommercial {
            return [.init(-1.10, -1.00, 1.12, 0.82), .init(0.83, 1.00, 1.09, 1.22), .init(1.79, 2.00, 0.95, 1.49), .init(2.58, 3.00, 1.06, 1.61)]
        }
        // Kodak 2475 的 DK-50 曲線：6 分鐘（由 5 與 8 分鐘內插）與 12 分鐘對應 EI 1600、6400，以 8 分鐘（EI 3200）為準。
        // 原廠建議只到 EI 4000；+2 與 +3 級沒有曲線，為設計值。
        if stock == .filmRecording2475 {
            return [.init(-0.93, -0.50, 1.05, 0.81), .init(1.23, 0.24, 0.80, 1.28), .init(2.30, 0.50, 0.75, 1.40), .init(3.30, 0.80, 0.72, 1.46)]
        }
        // Tri-X 400（F-4017）與 T-MAX 400（F-4043）各顯影時間的曲線，依原廠增感時間表換成級數後平均。
        // Kodak 建議 +1 級不延長顯影；這裡取 0 與 +2 級的中間，與延長顯影的一般做法一致。
        if stock.isMonochrome && !stock.isChromogenic {
            return [.init(-0.43, -0.25, 0.88, 0.87), .init(0.76, 0.50, 1.12, 1.08), .init(1.51, 1.00, 1.25, 1.15), .init(2.27, 1.50, 1.42, 1.25)]
        }
        // 以 C-41 沖洗的底片：Portra 800（E-4040）的 EI 800、1600、3200 三組曲線，取三層平均；−1 級沿用黑白底片，+3 級為外推。
        return [.init(-0.43, -0.25, 0.95, 0.87), .init(0.61, 0.24, 0.95, 1.20), .init(1.55, 0.80, 0.88, 1.29), .init(2.50, 1.50, 0.85, 1.36)]
    }

    static func change(_ stock: PhotoFilmStock, stops: Double) -> SIMD4<Double>? {
        let stops = min(range.upperBound, max(range.lowerBound, stops))
        guard stops != 0, let rows = table(stock) else { return nil }
        let normal = SIMD4<Double>(0, 0, 1, 1), nodes = [rows[0], normal] + rows[1...]
        let position = stops + 1, index = min(nodes.count - 2, Int(position))
        return nodes[index] + (nodes[index + 1] - nodes[index]) * (position - Double(index))
    }
}
