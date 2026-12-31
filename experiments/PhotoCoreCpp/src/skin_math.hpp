#pragma once
#include <optional>
#include "film_revision.hpp"
#include "digital_math.hpp"
#include "tone_field.hpp"
namespace photocore::film_cpu {
// 離散方框平均：滑動視窗維持 O(像素數)，邊界延伸與 Swift 的 CIBoxBlur 一致。
// 結果直接寫回來源；尚在視窗內但已被覆寫的取樣另以一列或環形暫存保留。
inline Image box_mean(Image image,int radius) {
    radius=std::clamp(radius,1,64);const size_t width=image.width,height=image.height;
    struct Window {V sum;double alpha=0;};
    auto add=[](Window &window,const Pixel &p){window.sum+=rgb(p);window.alpha+=p.a;};
    auto average=[&](const Window &window){return pixel(window.sum/(2*radius+1),float(window.alpha/(2*radius+1)));};
    auto slide=[](Window &window,const Pixel &entering,const Pixel &leaving){window.sum+=rgb(entering)-rgb(leaving);window.alpha+=entering.a-leaving.a;};
    parallel_rows(height,width,[&](size_t y) {
        Pixel *out=image.pixels.data()+y*width;const std::vector<Pixel> line(out,out+width);
        auto at=[&](long i)->const Pixel&{return line[size_t(std::clamp(i,0L,long(width)-1))];};
        Window window;for(int k=-radius;k<=radius;++k)add(window,at(k));
        for(size_t x=0;x<width;++x){out[x]=average(window);slide(window,at(long(x)+radius+1),at(long(x)-radius));}
    });
    // 垂直方向將相鄰欄分組並逐列前進；每欄仍依相同順序更新自己的視窗，但不再逐像素跨列存取。
    constexpr size_t group=64;
    parallel_rows((width+group-1)/group,height*group,[&](size_t index) {
        const size_t first=index*group,count=std::min(group,width-first),kept=size_t(radius)+1;
        auto line=[&](size_t y){return image.pixels.data()+y*width+first;};
        std::vector<Pixel> ring(kept*count);std::array<Window,group> windows{};
        for(int k=-radius;k<=radius;++k){const Pixel *p=line(size_t(std::clamp(long(k),0L,long(height)-1)));for(size_t x=0;x<count;++x)add(windows[x],p[x]);}
        for(size_t y=0;y<height;++y) {
            Pixel *out=line(y);std::copy_n(out,count,ring.data()+y%kept*count);
            for(size_t x=0;x<count;++x)out[x]=average(windows[x]);
            if(y+1==height)break;
            const Pixel *entering=line(std::min(y+kept,height-1)),*leaving=ring.data()+(y<size_t(radius)?0:y-size_t(radius))%kept*count;
            for(size_t x=0;x<count;++x)slide(windows[x],entering[x],leaving[x]);
        }
    });
    return image;
}
// at(i) 傳回來源第 i 個像素；縮小時只求取需要的取樣點，不必先算出整張來源。
template<class At> Image sample_pixels(size_t sourceWidth,size_t sourceHeight,size_t width,size_t height,const At &at) {
    Image out(width,height);
    const bool direct=width==sourceWidth && height==sourceHeight;
    const auto columns=axis_taps(sourceWidth,width),rows=axis_taps(sourceHeight,height);
    parallel_rows(height,width,[&](size_t y) {
        const auto row=rows[y];const double fy=row.fraction;Pixel *output=out.pixels.data()+y*width;
        for(size_t x=0;x<width;++x) {
            if(direct){output[x]=at(y*width+x);continue;}
            const auto column=columns[x];const double fx=column.fraction;
            const Pixel a=at(row.first*sourceWidth+column.first),b=at(row.first*sourceWidth+column.second),c=at(row.second*sourceWidth+column.first),d=at(row.second*sourceWidth+column.second);
            output[x]=pixel(mix(mix(rgb(a),rgb(b),fx),mix(rgb(c),rgb(d),fx),fy),float((a.a*(1-fx)+b.a*fx)*(1-fy)+(c.a*(1-fx)+d.a*fx)*fy));
        }
    });
    return out;
}
inline Image sample_coefficients(const Image &source,size_t width,size_t height) {
    if(width==source.width && height==source.height)return source;
    return sample_pixels(source.width,source.height,width,height,[&](size_t i){return source.pixels[i];});
}
// 單通道遮罩；整段流程需要保留時使用，容量是 RGBA 影像的四分之一。
struct MaskPlane {std::vector<float> values;};
inline float mask_value(const Image &mask,size_t i) {return mask.pixels[i].r;}
inline float mask_value(const MaskPlane &mask,size_t i) {return mask.values[i];}
inline MaskPlane mask_plane(const Image &mask) {
    MaskPlane plane{std::vector<float>(mask.pixels.size())};
    parallel_rows(mask.height,mask.width,[&](size_t y){for(size_t i=y*mask.width,end=i+mask.width;i<end;++i)plane.values[i]=mask.pixels[i].r;});
    return plane;
}
// 以照片引導遮罩邊緣。係數只存在縮小影像上，引導訊號與結果由該位置的像素即時求得。
class GuidedMask {
    Image coefficients_{1,1}; // RGB 為斜率，alpha 為截距
    std::vector<AxisTap> columns_,rows_;
    bool direct_;
    static V guide(Pixel p) {auto v=max(straight(p),V(0));return rgb(pixel(v/(V(1)+v)));}
public:
    template<class Mask> GuidedMask(const Image &image,const Mask &mask,double radius,double epsilon) {
        double scale=std::min(1.,1024./std::max(image.width,image.height));
        size_t width=std::max(1L,std::lround(image.width*scale)),height=std::max(1L,std::lround(image.height*scale));
        auto sampled=sample_pixels(image.width,image.height,width,height,[&](size_t i){return pixel(guide(image.pixels[i]),1);}),input=sample_pixels(image.width,image.height,width,height,[&](size_t i){return pixel(V(mask_value(mask,i)));});
        int r=int(std::clamp(std::round(radius*scale),1.,64.));
        const auto diagonal=box_mean(transform(sampled,[](Pixel p,size_t,size_t){return pixel(rgb(p)*rgb(p),1);}),r);
        const auto crossMean=box_mean(transform(sampled,[](Pixel p,size_t,size_t){return Pixel{p.r*p.g,p.r*p.b,p.g*p.b,1};}),r);
        const auto correlation=box_mean(transform(sampled,[&](Pixel p,size_t x,size_t y){return pixel(rgb(p)*input.pixels[y*width+x].r,1);}),r);
        auto slope=box_mean(std::move(sampled),r),intercept=box_mean(std::move(input),r);
        update_pixels(slope,[&](Pixel &output,size_t i) {
            V m=rgb(output),d=max(rgb(diagonal.pixels[i])-m*m,V(0))+epsilon,c=rgb(crossMean.pixels[i])-V(m.x*m.y,m.x*m.z,m.y*m.z),v=rgb(correlation.pixels[i])-m*intercept.pixels[i].r;
            double l10=c.x/d.x,l20=c.y/d.x,d1=std::max(d.y-l10*c.x,epsilon*.01),l21=(c.z-l20*c.x)/d1,d2=std::max(d.z-l20*c.y-l21*l21*d1,epsilon*.01);
            double y1=v.y-l10*v.x,y2=v.z-l20*v.x-l21*y1,a2=y2/d2,a1=y1/d1-l21*a2,a0=v.x/d.x-l10*a1-l20*a2;
            V a{a0,a1,a2};output=pixel(a,1);intercept.pixels[i]=pixel(V(intercept.pixels[i].r-dot(a,m)),1);
        });
        coefficients_=box_mean(std::move(slope),r);intercept=box_mean(std::move(intercept),r);
        update_pixels(coefficients_,[&](Pixel &p,size_t i){p.a=intercept.pixels[i].r;});
        direct_=width==image.width && height==image.height;
        columns_=axis_taps(width,image.width);rows_=axis_taps(height,image.height);
    }
    // source 必須是建構時該位置的照片像素。
    float operator()(Pixel source,size_t x,size_t y) const {
        if(source.a<=.00001)return 0;
        Pixel k;
        if(direct_)k=coefficients_.pixels[y*coefficients_.width+x];
        else {
            const auto &row=rows_[y],&column=columns_[x];const double fx=column.fraction,fy=row.fraction;
            const Pixel *upper=coefficients_.pixels.data()+row.first*coefficients_.width,*lower=coefficients_.pixels.data()+row.second*coefficients_.width;
            const auto &a=upper[column.first],&b=upper[column.second],&c=lower[column.first],&d=lower[column.second];
            const double top=a.a+(double(b.a)-a.a)*fx,bottom=c.a+(double(d.a)-c.a)*fx;
            k=pixel(mix(mix(rgb(a),rgb(b),fx),mix(rgb(c),rgb(d),fx),fy),float(top+(bottom-top)*fy));
        }
        return float(std::clamp(dot(rgb(k),guide(source))+k.a,0.,1.));
    }
};
inline double skin_coverage(V v,bool revised=false,bool refined=false) {
    const double sourceLuma=dot(v,w);
    // 僅正規化膚色辨識訊號，照片像素與曝光控制保持原樣。
    v*=std::max(1.,.18/std::max(sourceLuma,.00001));
    const double r=v.x,g=v.y,b=v.z,l=dot(v,w),maxc=std::max({r,g,b}),minc=std::min({r,g,b}),chroma=maxc-minc,saturation=chroma/std::max(maxc,.001),cb=(b-l)*.565,cr=(r-l)*.713;
    double hue=0;if(chroma>.0001){if(maxc==r){hue=(g-b)/chroma;if(hue<0)hue+=6;}else if(maxc==g)hue=(b-r)/chroma+2;else hue=(r-g)/chroma+4;hue*=60;}
    const double luma=smooth(.0005,.01,sourceLuma)*(1-smooth(.96,1,sourceLuma)),lit=smooth(.02,.35,sourceLuma),
        // 修訂後彩度的下限依亮度而定，排除暗部的鬍鬚、頭髮與灰色背景；見 PhotoSkinMaskGenerator.swift。
        sat=revised?smooth(.18-.15*lit,.42-.28*lit,saturation)*(1-smooth(.93,1,saturation)):smooth(.015,.080,saturation)*(1-smooth(.76,.96,saturation));
    const double normal=smooth(.24,.38,r)*smooth(.10,.18,g)*smooth(.04,.10,b)*smooth(.035,.10,chroma)*smooth(-.03,.07,r-g)*smooth(-.04,.08,r-b)*(1-smooth(.32,.58,std::abs(r-g)))*(1-smooth(.02,.20,g-r));
    const double bright=smooth(.72,.86,r)*smooth(.66,.82,g)*smooth(.54,.72,b)*(1-smooth(.06,.18,std::abs(r-g)))*smooth(-.02,.07,r-b)*smooth(-.02,.07,g-b);
    const double ycbcr=smooth(-.245,-.185,cb)*(1-smooth(.010,.070,cb))*smooth(.015,.070,cr)*(1-smooth(.205,.280,cr));
    const double hueWeight=std::max(1-smooth(48,76,hue),smooth(332,348,hue));
    const double hsv=hueWeight*smooth(.05,.18,saturation)*(1-(refined?smooth(.93,1,saturation):smooth(.72,.92,saturation)))*smooth(.12,.24,maxc);
    const double warm=smooth(-.16,.035,r-b)*(1-smooth(.30,.58,std::abs(r-g)))*(1-smooth(.04,.24,g-r));
    // 過度偏紅通常包含唇色；只作保守色彩保護，不宣稱具備語意辨識。
    // 修訂後放寬上限：暖光下的棕色皮膚在線性光中的彩度可達 0.9，原本會被切成斑塊。
    const double redness=(r-g)/std::max(r+g+b,.00001),// 第二版納入曬紅的臉頰；大紅衣物與唇膏在 0.8 以上，仍然排除。
        redProtection=refined?1-smooth(.60,.74,redness):revised?1-smooth(.48,.56,redness):1-smooth(.35,.55,redness);
    return std::clamp(luma*sat*std::max({normal,bright,ycbcr,hsv,warm})*hueWeight*redProtection,0.,1.);
}
template<class Subject=Image> Image skin_mask(const Image &image,const Subject *subject=nullptr,bool revised=false,bool refined_=false) {
    auto mask=transform(image,[&](Pixel p,size_t x,size_t y){double v=p.a>0?skin_coverage(straight(p),revised,refined_):0;if(subject)v*=std::clamp(double(mask_value(*subject,y*image.width+x)),0.,1.);return pixel(V(v),1);});
    const GuidedMask refined(image,mask,std::max(2.,4*std::max(std::min(image.width,image.height)/1600.,.5)),.0004);
    return transform_owned(std::move(mask),[&](Pixel raw,size_t x,size_t y){return pixel(V(std::clamp(double(refined(image.pixels[y*image.width+x],x,y)),0.,1.)*smooth(0,.15,raw.r)),1);});
}
inline Image smooth_channels(Image image,double radius,double epsilon) {
    int r=int(std::clamp(std::round(radius),1.,64.));
    // alpha 加權的局部統計；透明像素不充當黑色樣本。
    auto a=box_mean(transform(image,[](Pixel p,size_t,size_t){return p.a>0?p:Pixel{0,0,0,0};}),r);
    auto b=box_mean(transform(image,[](Pixel p,size_t,size_t){return p.a>0?pixel(straight(p)*rgb(p),p.a):Pixel{0,0,0,0};}),r);
    // 平均與平方平均算完即改存斜率與截距，不另配置影像。
    update_pixels(a,[&](Pixel &output,size_t i) {
        const auto average=output,square=b.pixels[i];const double weight=std::max(double(average.a),1e-20);
        V m=rgb(average)/weight,variance=max(rgb(square)/weight-m*m,V(0)),slope=variance/(variance+epsilon);
        output=pixel(slope*average.a,average.a);b.pixels[i]=pixel(m*(V(1)-slope)*average.a,average.a);
    });
    a=box_mean(std::move(a),r);b=box_mean(std::move(b),r);
    update_pixels(image,[&](Pixel &p,size_t i){p=p.a>0?pixel(rgb(p)*straight(a.pixels[i])+straight(b.pixels[i])*p.a,p.a):Pixel{0,0,0,0};});
    return image;
}
// 調整 L，保留來源 Lab a/b；只有超出來源色域時才沿同一色相縮減彩度。
inline V skin_luminance(V color,double targetY) {
    auto lab=rgb_to_lab({color.x,color.y,color.z});
    const double fy=targetY>216./24389?std::cbrt(targetY):(24389./27*targetY+16)/116;
    auto result=lab_color_rgb(fy,lab[1],lab[2]);
    const double lower=std::min({0.,color.x,color.y,color.z}),upper=std::max({1.,color.x,color.y,color.z})+.035;
    auto fits=[&](V value){return std::min({value.x,value.y,value.z})>=lower && std::max({value.x,value.y,value.z})<=upper;};
    if(!fits(result)) {
        double lo=0,hi=1;
        for(int i=0;i<16;++i){double mid=(lo+hi)*.5;if(fits(lab_color_rgb(fy,lab[1]*mid,lab[2]*mid)))lo=mid;else hi=mid;}
        result=lab_color_rgb(fy,lab[1]*lo,lab[2]*lo);
    }
    return result;
}
inline Pixel skin_whiten(Pixel source,double mask,double amount) {
    const double weight=std::clamp(mask,0.,1.)*.68*amount;
    if(source.a<=0 || weight<=0)return source;
    const V color=straight(source);const double y=dot(color,exact_w);
    if(y<=0 || y>=1)return source;
    const double l=rgb_to_lab({color.x,color.y,color.z})[0]/100;
    // 提亮幅度增加 25%；最大 k=1.02，仍保留單調曲線與黑白端點。
    const double target=l+1.5*weight*l*(1-l)*(1-l),f=(100*target+16)/116;
    const double targetY=f>6./29?f*f*f:(116*f-16)*27/24389;
    return pixel(skin_luminance(color,targetY)*source.a,source.a);
}
inline Pixel skin_log_statistics(Pixel source,double mask) {
    if(source.a<=0)return {0,0,0,0};
    const double y=std::max(0.,dot(straight(source),exact_w)),value=std::log2(y+.00001),weight=source.a*std::clamp(mask,0.,1.);
    return pixel(V(value*weight,value*value*weight,0),weight);
}
inline Pixel skin_smoothing_pixel(Pixel source,Pixel fine,Pixel coarse,double mask,double amount,double epsilon,bool revised=false) {
    const double weight=std::clamp(mask,0.,1.)*amount;
    if(source.a<=0 || weight<=0 || fine.a<=1e-8 || coarse.a<=1e-8)return source;
    const V color=straight(source);const double y=dot(color,exact_w);if(y<=0)return source;
    const double value=std::log2(y+.00001),mf=double(fine.r)/fine.a,mc=double(coarse.r)/coarse.a;
    const double vf=std::max(0.,double(fine.g)/fine.a-mf*mf),vc=std::max(0.,double(coarse.g)/coarse.a-mc*mc);
    const double fineDelta=(mf-value)*epsilon/(vf+epsilon),coarseDelta=(mc-value)*epsilon/(vc+epsilon);
    double attenuation=.12+.23*smooth(.35,.85,vf/std::max(vc,.000001));
    if(revised)attenuation+=(1-attenuation)*.6*amount;
    double delta=coarseDelta-(1-attenuation)*fineDelta;
    delta=std::clamp(delta,std::min(0.,mc-value),std::max(0.,mc-value))*weight*(revised?1-smooth(.07,.30,vc):1-smooth(.025,.12,vc));
    if(std::abs(delta)<1e-7)return source;
    const double targetY=std::max(0.,std::exp2(value+delta)-.00001);
    return pixel(skin_luminance(color,targetY)*source.a,source.a);
}
template<class Mask> Image skin_smooth(Image image,const Mask &mask,double radius,double amount,bool revised=false) {
    auto fine=transform(image,[&](Pixel p,size_t x,size_t y){return skin_log_statistics(p,mask_value(mask,y*image.width+x));}),coarse=fine;
    fine=box_mean(std::move(fine),int(std::clamp(std::round(radius*.35),1.,64.)));
    coarse=box_mean(std::move(coarse),int(std::clamp(std::round(radius*3),2.,64.)));
    // 混合強度連續增加到 100%，不提前封頂；保留既有細紋與結構保護。
    update_pixels(image,[&](Pixel &p,size_t i){p=skin_smoothing_pixel(p,fine.pixels[i],coarse.pixels[i],mask_value(mask,i),revised?amount*(2-amount):amount*.78,revised?.002+.16*amount*amount:.002+amount*.018,revised);});
    return image;
}
// 第二版磨皮：以導向濾波取得膚色底層，範圍是短邊的固定比例；與底層相差半級以上的五官與輪廓保留。見 PhotoSkinRetouchProcessor.swift。
template<class Mask> Image skin_soften(Image image,const Mask &mask,double amount) {
    using Field=GuidedField<1>;
    auto signal=[](Pixel p) {return Field::Value{float(std::log2(std::max(0.,dot(straight(p),exact_w))+.00001))};};
    const Field base(image.width,image.height,.35,[&](size_t i){return signal(image.pixels[i]);});
    parallel_bands(image.height,image.width,[&](size_t begin,size_t end) {
        typename Field::Reader reader(base);std::vector<Field::Value> value(image.width),smoothed;
        for(size_t y=begin;y<end;++y) {
            Pixel *row=image.pixels.data()+y*image.width;
            for(size_t x=0;x<image.width;++x)value[x]=signal(row[x]);
            smoothed=value;reader.read(y,smoothed.data());
            for(size_t x=0;x<image.width;++x) {
                const double weight=std::clamp(double(mask_value(mask,y*image.width+x)),0.,1.)*amount;
                if(row[x].a<=0 || weight<=0)continue;
                const V color=straight(row[x]);if(dot(color,exact_w)<=0)continue;
                const double detail=double(value[x][0])-smoothed[x][0],delta=-.85*weight*detail*std::exp(-4*detail*detail);
                if(std::abs(delta)>=1e-7)row[x]=pixel(skin_luminance(color,std::max(0.,std::exp2(value[x][0]+delta)-.00001))*row[x].a,row[x].a);
            }
        }
    });
    return image;
}
template<class Mask> Image skin_enhance(Image image,const Mask &mask,const Json &adjustment,double strength,const Database &database,bool revised=false,bool refined=false) {
    double white=number(adjustment,"skinWhitening",0,0,100)/100*strength,smoothing=number(adjustment,"skinSmoothing",0,0,100)/100*strength,warm=number(adjustment,"skinWarmth",0,-100,100)/100*strength;
    const double smoothingRadius=std::max(1.,(.9+smoothing*(revised?17:5.4))*std::max(std::min(image.width,image.height)/1600.,.5));
    if(smoothing>.005 && refined)image=skin_soften(std::move(image),mask,smoothing);
    else if(smoothing>.005)image=skin_smooth(std::move(image),mask,smoothingRadius,smoothing,revised);
    if(white>.005)update_pixels(image,[&](Pixel &p,size_t i){p=skin_whiten(p,mask_value(mask,i),white);});
    if(std::abs(warm)>.001) {
        const auto balance=database.white_balance_matrix(std::clamp(warm*100,-100.,100.),0);
        update_pixels(image,[&](Pixel &p,size_t i){const double m=std::clamp(double(mask_value(mask,i)),0.,1.);p=pixel(mix(rgb(p),rgb(pixel(multiply(balance,rgb(p)))),m),p.a);});
    }
    return image;
}
}
namespace photocore::film_cpu {
template<class Mask> Image skin_white_balance(Image source,const Mask &mask,double strength) {
    V weighted;double coverage=0;for(size_t i=0;i<source.pixels.size();++i){double m=mask_value(mask,i);weighted+=rgb(source.pixels[i])*m;coverage+=m;}
    auto encode=[](double v){return v<=.0031308?12.92*v:1.055*std::pow(v,1/2.4)-.055;};
    weighted/=source.pixels.size();coverage=encode(coverage/source.pixels.size());if(coverage<=.02 || coverage>=.55)return source;
    double confidence=std::min(std::clamp((coverage-.02)/.08,0.,1.),std::clamp((.55-coverage)/.15,0.,1.));if(confidence<=.05)return source;
    V average;for(int c=0;c<3;++c)average[c]=std::clamp(encode(weighted[c])/coverage,0.,1.);
    double green=std::max(average.y,.001),correction=.55*confidence;
    V gain{std::clamp(1+(1.18/std::max(average.x/green,.001)-1)*correction,.88,1.12),1,std::clamp(1+(.82/std::max(average.z/green,.001)-1)*correction,.88,1.12)};
    gain=clamp(gain*std::clamp(std::max(.001,dot(average,w))/std::max(.001,dot(average*gain,w)),.92,1.08),V(.86),V(1.14));
    if(std::max({std::abs(gain.x-1),std::abs(gain.y-1),std::abs(gain.z-1)})<=.012)return source;
    update_pixels(source,[&](Pixel &p,size_t i){V color=rgb(p),corrected=color*gain;double m=mask_value(mask,i)*.58*confidence;V result=mix(mix(color,corrected,.16*confidence),corrected,m);p=pixel(color*(1-strength)+result*strength,p.a);});
    return source;
}
inline Image denoise(Image source,double amount,bool revised=false,double frame=1) {
    if(amount<=.005)return source;
    if(revised) {
        // 線性光的雜訊隨亮度增加；先轉成近似等量雜訊的平方根編碼，見 PhotoNoiseProcessor.swift。
        const DenoiseSettings setting(amount,double(std::max(source.width,source.height))/frame);
        // 分成亮度與兩個色度，色度以三倍的力道過濾。
        constexpr double k=DenoiseSettings::chroma;
        auto recode=[](Image image,auto convert){update_pixels(image,[&](Pixel &p,size_t){if(p.a<=0)p={0,0,0,0};else p=pixel(convert(straight(p))*p.a,p.a);});return image;};
        source=recode(std::move(source),[](V v){
            for(int c=0;c<3;++c)v[c]=std::copysign(std::sqrt(std::abs(v[c])+.001)-.0316227766,v[c]);
            const double light=.25*(v.x+v.z)+.5*v.y;
            return V(light,k*.5*(v.x-v.z),k*(v.y-light));
        });
        source=smooth_channels(std::move(source),setting.radius,setting.epsilon);
        return recode(std::move(source),[](V c){
            const double orange=c.y/k,green=c.z/k,rest=c.x-green;
            V v(rest+orange,c.x+green,rest-orange);
            for(int i=0;i<3;++i){const double u=std::abs(v[i])+.0316227766;v[i]=std::copysign(u*u-.001,v[i]);}
            return v;
        });
    }
    // Swift／C++／Vulkan 共用逐通道自引導降噪，不附加銳化。
    return smooth_channels(std::move(source),2,std::pow(amount*.08,2));
}
inline std::vector<float> bokeh_samples(double radius) {
    std::vector<float> taps{64};double total=0;
    for(int k=0;k<64;++k){double r=std::sqrt((k+.5)/64.),angle=k*2.399963229728653,weight=1-smooth(.7,1,r);taps.push_back(float(std::cos(angle)*r*radius));taps.push_back(float(std::sin(angle)*r*radius));taps.push_back(float(weight));total+=weight;}
    for(int k=0;k<64;++k)taps[3+k*3]/=float(total);
    return taps;
}
// 散景的取樣欄位與列無關，只準備一次；逐列輸出讓呼叫端可直接合成，不必保存整張模糊影像。
class Bokeh {
    struct Column {uint32_t first,second;double fraction;};
    const Image &input_;
    bool active_;
    std::vector<float> taps_;
    std::vector<Column> columns_;
public:
    Bokeh(const Image &input,double radius) : input_(input),active_(radius>=.05) {
        if(!active_)return;
        taps_=bokeh_samples(radius);columns_.resize(size_t(taps_[0])*input.width);
        parallel_rows(size_t(taps_[0]),input.width,[&](size_t k) {
            for(size_t x=0;x<input.width;++x) {
                const double sx=x+taps_[1+k*3];const long ix=long(std::floor(sx));
                columns_[k*input.width+x]={uint32_t(std::clamp(ix,0L,long(input.width)-1)),uint32_t(std::clamp(ix+1,0L,long(input.width)-1)),std::round((sx-ix)*256)/256};
            }
        });
    }
    std::vector<Pixel> row(size_t y) const {
        const size_t width=input_.width;
        auto line=[&](long row){return input_.pixels.data()+size_t(std::clamp(row,0L,long(input_.height)-1))*width;};
        if(!active_)return {line(long(y)),line(long(y))+width};
        struct Total {V sum;double alpha=0;};
        std::vector<Total> totals(width);
        // 逐取樣點走完整列，讓來源維持連續讀取。
        for(size_t k=0;k<size_t(taps_[0]);++k) {
            const double sy=y+taps_[2+k*3],weight=taps_[3+k*3];const long iy=long(std::floor(sy));const double fy=std::round((sy-iy)*256)/256;
            const Pixel *upper=line(iy),*lower=line(iy+1);const Column *column=columns_.data()+k*width;
            for(size_t x=0;x<width;++x) {
                const auto tap=column[x];const double fx=tap.fraction;const auto a=upper[tap.first],b=upper[tap.second],c=lower[tap.first],d=lower[tap.second];
                totals[x].sum+=mix(mix(rgb(a),rgb(b),fx),mix(rgb(c),rgb(d),fx),fy)*weight;totals[x].alpha+=((a.a*(1-fx)+b.a*fx)*(1-fy)+(c.a*(1-fx)+d.a*fx)*fy)*weight;
            }
        }
        std::vector<Pixel> result(width);
        for(size_t x=0;x<width;++x)result[x]=pixel(totals[x].sum,float(totals[x].alpha));
        return result;
    }
};
// 第二版的散景：均勻的圓盤，與 macOS 的 CIBokehBlur 相同；64 點取樣在大半徑時會把燈點拆成點陣。
// 半徑大時先縮小，讓圓盤半徑維持在 16–32 像素；half 是中央起每一列涵蓋的半寬，已對列高平均。
struct DiscShape {
    int step;double weight;std::vector<float> half;
    explicit DiscShape(double radius) : step(std::max(1,int(radius/16))) {
        const double r=radius/step;weight=1/(std::acos(-1.)*r*r);
        auto area=[&](double t){t=std::clamp(t,-r,r);return .5*(t*std::sqrt(std::max(0.,r*r-t*t))+r*r*std::asin(std::clamp(t/r,-1.,1.)));};
        for(int k=0;k-.5<r;++k)half.push_back(float(area(k+.5)-area(k-.5)));
    }
};
class DiscBlur {
    const Image &input_;
    std::optional<DiscShape> shape_;
    std::optional<Image> small_;
    // 每列先累加前綴和，圓盤在該列的總和就是兩端相減；邊界外延伸最外側的像素。
    std::vector<Pixel> filtered(const Image &source,size_t y) const {
        const long width=long(source.width),reach=long(shape_->half.size())-1;
        std::vector<double> total(size_t(width)*4),prefix;
        for(long dy=-reach;dy<=reach;++dy) {
            const Pixel *line=source.pixels.data()+size_t(std::clamp(long(y)+dy,0L,long(source.height)-1))*width;
            const double half=shape_->half[size_t(std::abs(dy))];const long pad=long(half)+2;
            prefix.assign(size_t(width+2*pad+1)*4,0);
            for(long x=0;x<width+2*pad;++x){const Pixel &p=line[std::clamp(x-pad,0L,width-1)];const float v[]{p.r,p.g,p.b,p.a};for(int c=0;c<4;++c)prefix[size_t(x+1)*4+c]=prefix[size_t(x)*4+c]+v[c];}
            const long right=long(std::floor(.5+half)),left=long(std::floor(.5-half));const double fr=.5+half-right,fl=.5-half-left;
            const double *a=prefix.data()+size_t(pad+right)*4,*b=prefix.data()+size_t(pad+left)*4;
            for(size_t k=0;k<total.size();++k)total[k]+=a[k]+(a[k+4]-a[k])*fr-b[k]-(b[k+4]-b[k])*fl;
        }
        std::vector<Pixel> result(source.width);
        for(size_t x=0;x<result.size();++x){const double *t=total.data()+x*4;result[x]=pixel(V(t[0],t[1],t[2])*shape_->weight,float(t[3]*shape_->weight));}
        return result;
    }
public:
    DiscBlur(const Image &input,double radius) : input_(input) {
        if(radius<.05)return;
        shape_.emplace(radius);const size_t step=size_t(shape_->step);if(step==1)return;
        Image reduced((input.width+step-1)/step,(input.height+step-1)/step);
        parallel_rows(reduced.height,input.width*step,[&](size_t y) {
            for(size_t x=0;x<reduced.width;++x) {
                V sum(0);double alpha=0;
                for(size_t v=0;v<step;++v)for(size_t u=0;u<step;++u){const Pixel &p=input.pixels[std::min(y*step+v,input.height-1)*input.width+std::min(x*step+u,input.width-1)];sum+=rgb(p);alpha+=p.a;}
                reduced.pixels[y*reduced.width+x]=pixel(sum/double(step*step),float(alpha/double(step*step)));
            }
        });
        small_.emplace(reduced.width,reduced.height);
        parallel_rows(reduced.height,reduced.width*64,[&](size_t y){const auto line=filtered(reduced,y);std::copy(line.begin(),line.end(),small_->pixels.begin()+long(y*reduced.width));});
    }
    std::vector<Pixel> row(size_t y) const {
        if(!shape_)return {input_.pixels.begin()+long(y*input_.width),input_.pixels.begin()+long((y+1)*input_.width)};
        if(!small_)return filtered(input_,y);
        const double sy=std::max(0.,(y+.5)/shape_->step-.5);const size_t top=std::min(size_t(sy),small_->height-1),bottom=std::min(top+1,small_->height-1);
        const Pixel *upper=small_->pixels.data()+top*small_->width,*lower=small_->pixels.data()+bottom*small_->width;const double fy=sy-double(top);
        std::vector<Pixel> result(input_.width);
        for(size_t x=0;x<result.size();++x) {
            const double sx=std::max(0.,(x+.5)/shape_->step-.5);const size_t l=std::min(size_t(sx),small_->width-1),r=std::min(l+1,small_->width-1);const double fx=sx-double(l);
            result[x]=pixel(mix(mix(rgb(upper[l]),rgb(upper[r]),fx),mix(rgb(lower[l]),rgb(lower[r]),fx),fy),float((upper[l].a*(1-fx)+upper[r].a*fx)*(1-fy)+(lower[l].a*(1-fx)+lower[r].a*fx)*fy));
        }
        return result;
    }
};
template<class Mask> Image background_blur(Image image,const Mask &subject,const Mask &depth,double amount,bool focus,bool refined=false) {
    if(amount<=.005)return image;
    double scale=std::max(image.width,image.height)/1024.,radius=std::min(500.,amount*24*scale);
    const GuidedMask mask(image,subject,std::max(2.,std::max(4*scale,radius*.35)),.0001);
    auto subjectAt=[&](Pixel p,size_t x,size_t y){return std::clamp(double(mask(p,x,y)),0.,1.);};
    const Image isolated=[&] {
        if(!refined)return transform(image,[&](Pixel p,size_t x,size_t y){const double weight=1-subjectAt(p,x,y);return pixel(rgb(p)*weight,p.a*weight);});
        // 主體外圍的一圈也不取樣，避免遮罩外的髮絲模糊成暗暈；見 PhotoBackgroundBlurProcessor.swift。
        auto spread=box_mean(transform(image,[&](Pixel p,size_t x,size_t y){return pixel(V(mask(p,x,y)),1);}),int(std::min(64.,std::round(std::max(4*scale,radius*.35)))));
        update_pixels(spread,[&](Pixel &q,size_t i){const Pixel p=image.pixels[i];const double weight=1-std::max(subjectAt(p,i%image.width,i/image.width),std::clamp(4*double(q.r),0.,1.));q=pixel(rgb(p)*weight,p.a*weight);});
        return spread;
    }();
    auto normalized=[](Pixel q,Pixel p){V color=max(rgb(p),V(0))/std::max(double(p.a),.05);return rgb(pixel(mix(rgb(q),color*q.a,smooth(.05,.20,p.a))));};
    // 模糊只讀取 isolated，原影像可逐列合成後直接覆寫。
    auto composite=[&](const auto &nearBlur,const auto &farBlur){parallel_rows(image.height,image.width*8,[&](size_t y) {
        const auto nearRow=nearBlur.row(y),farRow=farBlur.row(y);
        for(size_t x=0;x<image.width;++x) {
            const size_t i=y*image.width+x;auto &p=image.pixels[i];double d=mask_value(depth,i),m=mask(p,x,y);
            V background=mix(normalized(p,nearRow[x]),normalized(p,farRow[x]),d);
            if(focus)background=mix(rgb(p),background,std::clamp(d*5,0.,1.));
            p=pixel(mix(background,rgb(p),m),p.a);
        }
    });};
    if(refined)composite(DiscBlur(isolated,radius*.2),DiscBlur(isolated,radius));
    else composite(Bokeh(isolated,radius*.2),Bokeh(isolated,radius));
    return image;
}
}
