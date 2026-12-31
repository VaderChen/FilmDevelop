import CoreGraphics
import Foundation

/// 加色乾版的濾色粒鑲嵌。
///
/// Autochrome 的底層是染成橘紅、綠、藍紫三色的澱粉粒，隨機混合後鋪滿整片玻璃。每一小塊面積裡三色的粒數都不會剛好
/// 等於平均值，因此均勻的灰也帶有彩色斑點。斑點來自濾色粒而不是銀粒，亮部的銀愈少看得愈清楚；一般底片的顆粒則在亮部消失。
///
/// 一格固定為 4×4 粒。每格依三色的面積比例抽出 16 粒，透光量乘上「抽到的比例 ÷ 平均比例」，平均值因此保持中性。
/// 接近白色時起伏隨剩餘的餘裕縮小：螢幕顯示不出比白更亮的粒子，截掉後起伏最大的紅色會變少，亮部因此偏青。份量只由亮度決定，
/// 不看抽到的結果，平均值才不受影響。
/// 影像比格子粗時一個像素涵蓋多格，起伏依面積的平方根縮小；比格子細時由相鄰四格內插，並補回內插減少的起伏。
enum PhotoFilmMosaic {
    /// 濾色粒的直徑（mm）。澱粉粒約 10–15 µm，取 12 µm。Dufaycolor 與 Paget 是規則的網格，沒有隨機的疏密。
    static func grain(_ stock: PhotoFilmStock) -> Double { stock == .filmAutochrome ? 0.012 : 0 }

    /// x 為每像素的格數（不超過 1），y 為起伏的份量；份量 0 表示不計算。
    static func settings(_ stock: PhotoFilmStock, effects e: PhotoFilmEffects, size: CGSize) -> SIMD2<Double> {
        let diameter = grain(stock) * e.grainSize, amount = min(1, max(0, (e.filmGrain ?? 0) / 100)), longEdge = max(size.width, size.height)
        guard diameter > 0, amount > 0, longEdge > 0, e.grainMode == .emulsion else { return .zero }
        let cells = e.visibleWidthMM / (4 * diameter)
        return .init(min(1, cells / longEdge), amount * min(1, longEdge / cells))
    }

    /// 三色的面積比例 66、96、94／256，由濾色粒光譜配成中性時的比例（25.7%、37.5%、36.8%）；與 film_mosaic.hpp、film.comp 同步。
    static let metal = """
    uint mosaicHash(uint x) { x^=x>>16; x*=0x7feb352du; x^=x>>15; x*=0x846ca68bu; return x^(x>>16); }
    float3 mosaicCell(int2 cell) {
        uint key=mosaicHash(uint(cell.x)*0x9e3779b9u ^ uint(cell.y)*0x85ebca6bu ^ 0x3f84d5b5u);
        int red=0,blue=0;
        for(uint j=1;j<=4;++j) {
            uint draw=mosaicHash(key ^ j*0x63d83595u);
            for(int b=0;b<4;++b) { uint v=(draw>>(8*b))&255u; red+=v<66u; blue+=v>=162u; }
        }
        return float3(red,16-red-blue,blue)*(16.0f/float3(66,96,94))-1.0f;
    }
    float3 mosaicLight(float3 open, float2 pixel, float2 mosaic) {
        float2 p=pixel*mosaic.x-0.5f, base=floor(p), f=p-base; int2 cell=int2(base);
        float3 value=mix(mix(mosaicCell(cell),mosaicCell(cell+int2(1,0)),f.x),
                         mix(mosaicCell(cell+int2(0,1)),mosaicCell(cell+int2(1,1)),f.x),f.y);
        float2 share=(1.0f-f)*(1.0f-f)+f*f;
        // 兩倍標準差仍在白色以內；標準差為 √((1−比例)／(16×比例))。
        float3 room=min(float3(1.0f),(1.0f-min(open,float3(1.0f)))/max(open*float3(0.848f,0.645f,0.656f)*mosaic.y,float3(1e-6f)));
        return open*max(float3(0),1.0f+value*room*(mosaic.y/sqrt(share.x*share.y)));
    }
    """
}
