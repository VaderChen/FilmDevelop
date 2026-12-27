#pragma once
#include "film_internal.hpp"
#include <cstdint>
#include <cstring>

namespace filmdevelop {
// 檔案編碼與線性工作色域的轉換；與平台編解碼元件分離，可在任一主機逐位元驗證。
inline double from_srgb(double v) { return v <= .04045 ? v / 12.92 : std::pow((v + .055) / 1.055, 2.4); }
inline double to_srgb(double v) { return v <= .0031308 ? v * 12.92 : 1.055 * std::pow(v, 1 / 2.4) - .055; }
// 整數輸入只有有限種數值；以相同公式建立完整對照表，不做近似或內插。
template<size_t Count> const std::array<double,Count> &from_srgb_table() {
    static const auto table=[] {
        std::array<double,Count> values{};
        for(size_t i=0;i<Count;++i)values[i]=from_srgb(i/double(Count-1));
        return values;
    }();
    return table;
}
// RGBA16 為非預乘；linear 用於遮罩，其數值本身就是權重。
inline photocore::Image decode_rgba16(const uint16_t *pixels,size_t width,size_t height,bool linear) {
    photocore::Image image(width,height);
    const auto *table=linear?nullptr:from_srgb_table<65536>().data();
    photocore::film_cpu::update_pixels(image,[&](photocore::Pixel &p,size_t i) {
        const auto *source=pixels+i*4;const float a=source[3]/65535.f;
        auto component=[&](size_t c){return float((table?table[source[c]]:source[c]/65535.)*a);};
        p={component(0),component(1),component(2),a};
    });
    return image;
}
inline photocore::Image decode_display_rgb8(const unsigned char *pixels,size_t width,size_t height) {
    photocore::Image image(width,height);const auto &table=from_srgb_table<256>();
    photocore::film_cpu::update_pixels(image,[&](photocore::Pixel &p,size_t i) {
        p={float(table[pixels[i*3]]),float(table[pixels[i*3+1]]),float(table[pixels[i*3+2]]),1};
    });
    return image;
}
// gamma 為零時使用 sRGB 曲線；非有限數值回傳 false，由平台端回報原有錯誤。
inline bool encode_rgba(const photocore::Image &image,const photocore::film_cpu::Matrix &matrix,double gamma,unsigned bitDepth,bool flattenAlpha,std::vector<unsigned char> &bytes) {
    using namespace photocore::film_cpu;
    bytes.resize(image.pixels.size()*4*(bitDepth/8));std::atomic<bool> finite{true};
    parallel_rows(image.height,image.width,[&](size_t y) {
        for(size_t i=y*image.width,end=i+image.width;i<end;++i) {
            const auto p=image.pixels[i];
            const double a=flattenAlpha?1:std::clamp(double(p.a),0.,1.);
            const auto color=multiply(matrix,a>0?rgb(p)/a:V(0));
            const std::array<double,4> rgba{color.x,color.y,color.z,a};
            for(size_t c=0;c<4;++c) {
                double value=rgba[c];
                if(c<3)value=gamma>0?std::pow(std::max(value,0.),1/gamma):to_srgb(value);
                if(!std::isfinite(value)){finite.store(false,std::memory_order_relaxed);return;}
                value=std::clamp(value,0.,1.);
                if(bitDepth==16){const uint16_t word=uint16_t(std::round(value*65535));std::memcpy(bytes.data()+(i*4+c)*2,&word,2);}
                else bytes[i*4+c]=static_cast<unsigned char>(std::round(value*255));
            }
        }
    });
    return finite.load();
}
}
