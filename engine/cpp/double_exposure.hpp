#pragma once
#include "geometry.hpp"
#include <optional>

namespace filmdevelop {
// 重複曝光：同一格底片曝光兩次，兩次的光量在感光之前相加，之後的裁切、白平衡與底片計算都作用在相加後的影像。
// 圖檔的亮部已被相機壓縮，直接相加會讓天空與燈光發灰；先還原成曝光量再相加，亮部才會蓋過另一張、暗部才會透出另一張。
// 還原所用的曲線與「沖掃」的階調相同。與 PhotoSecondExposure.swift 逐式相同。
struct SecondExposure {
    const photocore::Image *image=nullptr;  // 已轉正的顯示影像，線性 sRGB；由呼叫端持有
    double share=.5,scale=1,x=0,y=0;
    bool mirror=false;
    static constexpr double slope=1.35,peak=.998,sceneKnee=.93;
    static double exposure(double value,double knee=1) {
        value=std::clamp(value,0.,knee<1?1.:peak);
        return std::pow(value/(1-knee*value),1/slope);
    }
    static double display(double exposure) {
        const double ratio=std::pow(exposure,slope);
        return ratio/(1+ratio);
    }
    // 場景線性的 RAW 以中灰 0.18 對齊圖檔的中灰；圖檔的純白對應場景的 4 倍（中灰以上約 4.5 級），與 RAW 本身的亮部相當。
    // 若照顯示影像的曲線還原，純白會是 55 倍，光暈與反差都會失真。
    static double scene_gain() {return .18/exposure(.18,sceneKnee);}
};
// PhotoDetailSampler.reduced 的單軸縮小：Lanczos 三瓣，再限制在鄰近像素的範圍內。
inline photocore::Image reduce_detail(const photocore::Image &source,size_t length,bool horizontal) {
    using namespace photocore;
    const size_t full=horizontal?source.width:source.height;
    Image result(horizontal?length:source.width,horizontal?source.height:length);
    const double scale=double(full)/length;
    struct Tap {long first;std::vector<float> weights;std::vector<bool> adjacent;float total=0;};
    std::vector<Tap> taps(length);
    for(size_t i=0;i<length;++i) {
        const double center=(i+.5)*scale-.5;auto &tap=taps[i];
        tap.first=long(std::ceil(center-3*scale));
        for(long k=tap.first;k<=long(std::floor(center+3*scale));++k) {
            const double t=std::abs(k-center)/scale,p=t*3.14159265358979323846;
            const float w=float(p<1e-3?1:t>=3?0:3*std::sin(p)*std::sin(p/3)/(p*p));
            tap.weights.push_back(w);tap.adjacent.push_back(t<1.5);tap.total+=w;
        }
    }
    film_cpu::parallel_rows(result.height,result.width*size_t(6*scale),[&](size_t y) {
        for(size_t x=0;x<result.width;++x) {
            const auto &tap=taps[horizontal?x:y];
            float sum[4]={},low[4],high[4];
            std::fill_n(low,4,std::numeric_limits<float>::infinity());std::fill_n(high,4,-std::numeric_limits<float>::infinity());
            for(size_t i=0;i<tap.weights.size();++i) {
                const size_t k=size_t(std::clamp(tap.first+long(i),0L,long(full)-1));
                const auto &p=horizontal?source.pixels[y*source.width+k]:source.pixels[k*source.width+x];
                const float v[4]={p.r,p.g,p.b,p.a};
                for(int c=0;c<4;++c) {
                    sum[c]+=v[c]*tap.weights[i];
                    if(tap.adjacent[i]) {low[c]=std::min(low[c],v[c]);high[c]=std::max(high[c],v[c]);}
                }
            }
            for(int c=0;c<4;++c)sum[c]=std::min(std::max(sum[c]/tap.total,low[c]),high[c]);
            result.pixels[y*result.width+x]={sum[0],sum[1],sum[2],sum[3]};
        }
    });
    return result;
}
inline photocore::Image reduce_detail(const photocore::Image &source,size_t width,size_t height) {
    if(width>=source.width || height>=source.height)return source;
    return reduce_detail(reduce_detail(source,width,true),height,false);
}
// 第二張以填滿畫面為準的大小；原圖不夠大時不預先放大。
inline std::pair<size_t,size_t> second_exposure_size(size_t width,size_t height,size_t frameWidth,size_t frameHeight,double scale) {
    const double fill=std::min(1.,std::max(double(frameWidth)/width,double(frameHeight)/height)*scale);
    return {size_t(std::max(1L,std::lround(width*fill))),size_t(std::max(1L,std::lround(height*fill)))};
}
inline photocore::Image expose_twice(photocore::Image base,const SecondExposure &second,bool sceneReferred) {
    using namespace photocore;
    const double share=std::clamp(second.share,0.,1.);
    if(share<=0 || !second.image)return base;
    const Image &original=*second.image;
    const auto [columns,rows]=second_exposure_size(original.width,original.height,base.width,base.height,second.scale);
    std::optional<Image> reduced;
    if(columns<original.width && rows<original.height)reduced=reduce_detail(original,columns,rows);
    const Image &source=reduced?*reduced:original;
    const double fill=std::max(double(base.width)/source.width,double(base.height)/source.height)*second.scale;
    const double offsetX=second.x*std::max(0.,source.width*fill-base.width)/2,offsetY=second.y*std::max(0.,source.height*fill-base.height)/2;
    const double gain=SecondExposure::scene_gain();
    film_cpu::parallel_rows(base.height,base.width*64,[&](size_t y) {for(size_t x=0;x<base.width;++x) {
        double dx=(x+.5-base.width*.5-offsetX)/fill;
        const double dy=(y+.5-base.height*.5+offsetY)/fill;
        if(second.mirror)dx=-dx;
        const auto added=sample_detail(source,dx+source.width*.5-.5,dy+source.height*.5-.5);
        auto &p=base.pixels[y*base.width+x];
        auto mix=[&](float first,float other) {
            const double light=share*SecondExposure::exposure(other,sceneReferred?SecondExposure::sceneKnee:1);
            if(sceneReferred)return float((1-share)*first+light*gain);
            return float(SecondExposure::display((1-share)*SecondExposure::exposure(first)+light));
        };
        p.r=mix(p.r,added.r);p.g=mix(p.g,added.g);p.b=mix(p.b,added.b);
    }});
    return base;
}
}
