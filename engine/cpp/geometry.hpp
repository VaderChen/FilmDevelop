#pragma once
#include "film_internal.hpp"

namespace filmdevelop {
// Core Image／Metal 的線性取樣權重為 8-bit；越界維持透明，RGB 為預乘值。
inline photocore::Pixel sample_transparent(const photocore::Image &source,double x,double y) {
    using namespace photocore;using namespace film_cpu;
    if(!std::isfinite(x)||!std::isfinite(y)||x<=-1||y<=-1||x>=double(source.width)||y>=double(source.height))return Pixel{0,0,0,0};
    auto at=[&](long xx,long yy){return xx<0 || yy<0 || xx>=long(source.width) || yy>=long(source.height)?Pixel{0,0,0,0}:source.pixels[yy*source.width+xx];};
    long ix=long(std::floor(x)),iy=long(std::floor(y));
    double fx=std::floor((x-ix)*256+.5)/256,fy=std::floor((y-iy)*256+.5)/256;
    auto a=at(ix,iy),b=at(ix+1,iy),c=at(ix,iy+1),d=at(ix+1,iy+1);
    return pixel(mix(mix(rgb(a),rgb(b),fx),mix(rgb(c),rgb(d),fx),fy),
        float((a.a+(b.a-a.a)*fx)*(1-fy)+(c.a+(d.a-c.a)*fx)*fy));
}
// 裁切與旋轉的取樣點必定落在影像內；離邊不到半個像素時沿用最外一列，角點才不會變透明。
inline photocore::Pixel sample_inside(const photocore::Image &source,double x,double y) {
    return sample_transparent(source,std::clamp(x,0.,double(source.width)-1),std::clamp(y,0.,double(source.height)-1));
}
// 旋轉與液化在第 2 版計算使用的 Lanczos 取樣；理由與公式見 PhotoDetailSampler.swift。
struct DetailWeights {
    std::array<float,6> w{};
    explicit DetailWeights(double fraction) {
        if(fraction<1e-4) {w[2]=1;return;}
        if(fraction>1-1e-4) {w[3]=1;return;}
        const float f=float(fraction),s=std::sin(f*1.0471975512f),c=.8660254038f*std::cos(f*1.0471975512f);
        w={(c-.5f*s)/((f+2)*(f+2)),-(c+.5f*s)/((f+1)*(f+1)),s/(f*f),(c-.5f*s)/((f-1)*(f-1)),-(c+.5f*s)/((f-2)*(f-2)),s/((f-3)*(f-3))};
        const float total=w[0]+w[1]+w[2]+w[3]+w[4]+w[5];
        for(auto &v:w)v/=total;
    }
};
inline photocore::Pixel sample_detail(const photocore::Image &source,double x,double y) {
    const long lastX=long(source.width)-1,lastY=long(source.height)-1;
    x=std::clamp(x,0.,double(lastX));y=std::clamp(y,0.,double(lastY));
    const long ix=long(x),iy=long(y);
    const DetailWeights horizontal(x-ix),vertical(y-iy);
    std::array<long,6> column;
    for(long i=0;i<6;++i)column[i]=std::clamp(ix+i-2,0L,lastX);
    float sum[4]={},low[4],high[4];
    std::fill_n(low,4,std::numeric_limits<float>::infinity());std::fill_n(high,4,-std::numeric_limits<float>::infinity());
    for(long j=0;j<6;++j) {
        const auto *line=source.pixels.data()+size_t(std::clamp(iy+j-2,0L,lastY))*source.width;
        float row[4]={};
        for(long i=0;i<6;++i) {
            const auto &p=line[column[i]];
            const float v[4]={p.r,p.g,p.b,p.a};
            for(int k=0;k<4;++k)row[k]+=v[k]*horizontal.w[i];
            if(i>0 && i<5 && j>0 && j<5)for(int k=0;k<4;++k) {low[k]=std::min(low[k],v[k]);high[k]=std::max(high[k],v[k]);}
        }
        for(int k=0;k<4;++k)sum[k]+=row[k]*vertical.w[j];
    }
    for(int k=0;k<4;++k)sum[k]=std::min(std::max(sum[k],low[k]),high[k]);
    return {sum[0],sum[1],sum[2],sum[3]};
}
// UI 的 Y 向下、Core Image 的 Y 向上；保存座標與 Swift 一致，像素只轉換一次。
struct CropGeometry {
    double x=0,y=0,width,height,rotation=0,scale=1;
    long left,bottom;
    size_t columns,rows;
    CropGeometry(size_t w,size_t h,const nlohmann::json &a):width(w),height(h) {
        using photocore::film_cpu::number;
        auto aspect=a.value("cropAspectRatio",std::string("original"));
        double ratio=double(w)/h;
        if(aspect=="threeTwo")ratio=1.5;
        else if(aspect=="oneOne")ratio=1;
        else if(aspect=="fourThree")ratio=4./3;
        else if(aspect=="sixteenNine")ratio=16./9;
        else if(aspect!="original" && aspect!="source" && aspect!="free")throw std::invalid_argument("裁切比例不符");
        if(h>w && aspect!="original" && aspect!="source" && aspect!="free")ratio=1/ratio;
        if(aspect!="original") {
            if(double(w)/h>ratio)width=h*ratio;else height=w/ratio;
            width*=number(a,aspect=="free"?"cropWidth":"cropScale",100,1,100)/100;
            height*=number(a,aspect=="free"?"cropHeight":"cropScale",100,1,100)/100;
            x=(w-width)*(number(a,"cropHorizontalPosition",0,-100,100)/100+1)/2;
            y=(h-height)*(1-number(a,"cropVerticalPosition",0,-100,100)/100)/2;
        }
        // 裁切框往外對齊整數像素，理由見 PhotoCropCalculator.pixelAligned。
        auto align=[](double &start,double &length,size_t limit,long &first,size_t &count) {
            constexpr double tolerance=1e-6;
            first=std::clamp(long(std::floor(start+tolerance)),0L,long(limit)-1);
            count=size_t(std::clamp(long(std::ceil(start+length-tolerance)),first+1,long(limit))-first);
            start=double(first);length=double(count);
        };
        align(x,width,w,left,columns);align(y,height,h,bottom,rows);
        rotation=number(a,"cropRotation",0,-45,45)*3.14159265358979323846/180;
        if(std::abs(rotation)>1e-7)scale=std::max(std::abs(std::cos(rotation))+std::abs(std::sin(rotation))*h/w,
            std::abs(std::cos(rotation))+std::abs(std::sin(rotation))*w/h);
    }
    bool is_identity(const photocore::Image &source) const {
        return columns==source.width && rows==source.height && left==0 && bottom==0 && std::abs(rotation)<=1e-7;
    }
    photocore::Image apply(const photocore::Image &source,bool detailed=false) const {
        if(is_identity(source))return source;
        if(detailed && std::abs(rotation)>1e-7)return apply_sampled(source,[&](double sx,double sy){return sample_detail(source,sx,sy);});
        return apply_sampled(source,[&](double sx,double sy){return sample_inside(source,sx,sy);});
    }
    template<class Sample> photocore::Image apply_sampled(const photocore::Image &source,Sample sample) const {
        using namespace photocore;using namespace film_cpu;
        Image result(columns,rows);double c=std::cos(rotation),s=std::sin(rotation);
        parallel_rows(rows,columns,[&](size_t row) {for(size_t column=0;column<columns;++column) {
            double dx=left+column+.5-source.width*.5,dy=bottom+rows-row-.5-source.height*.5;
            double sx=(c*dx-s*dy)/scale+source.width*.5-.5,sy=source.height*.5-(s*dx+c*dy)/scale-.5;
            result.pixels[row*columns+column]=sample(sx,sy);
        }});
        return result;
    }
};
inline nlohmann::json source_editing_adjustment(nlohmann::json a) {
    a["cropAspectRatio"]="original";a["cropRotation"]=0;a["cropScale"]=100;a["cropWidth"]=100;a["cropHeight"]=100;
    a["cropHorizontalPosition"]=0;a["cropVerticalPosition"]=0;a["frameEnabled"]=false;a["dateEnabled"]=false;
    return a;
}
}
