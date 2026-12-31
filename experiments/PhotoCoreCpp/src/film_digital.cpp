#include "digital_math.hpp"
#include "camera_math.hpp"
#include "film_revision.hpp"
#include "plan_fade.hpp"
#include "tonal_curve.hpp"
#include "tone_field.hpp"
#include <optional>
namespace photocore::film_cpu {
namespace {
V table_pixel(const DigitalLook &look, int x, int y, int z) {
    auto i=std::size_t((z*look.dimension+y)*look.dimension+x)*4;
    return {look.table[i],look.table[i+1],look.table[i+2]};
}
// 色偏由零漸入：黑維持黑。
V toe_cast(V color, const V &bias, double toe) { return color + bias * (V(1) - exp(max(color, 0) * (-1 / toe))); }
V lookup(const DigitalLook &look, V color) {
    if(!look.pre.empty()) {
        const auto &k=look.pre;
        color=mix(V(dot(color,{.2125,.7154,.0721})),color,k[0]);
        for(int c=0;c<3;++c)color[c]=color[c]>=0?k[1]*color[c]-k[2]*(1-std::exp(-color[c]/k[3])):color[c]*(k[1]-k[2]/k[3]);
        color=toe_cast(color,{k[4],k[5],k[6]},k[7]);
    }
    auto finish=[&](V result){
    if(!look.output_curve.empty())for(int c=0;c<3;++c) {
        double v=std::abs(result[c]);v=(v<=.0031308?12.92*v:1.055*std::pow(v,1/2.4)-.055)*(result[c]<0?-1:1);
        v=(v+1)/9*32768;int k=int(std::clamp(v,0.,32767.));
        result[c]=look.output_curve[k*4+c]+(look.output_curve[(k+1)*4+c]-look.output_curve[k*4+c])*(v-k);
    }
        return result;
    };
    if(!look.camera.empty())return finish(camera_look(color,look.camera));
    if(!look.measured.empty())return finish(measured_look(color,look.measured));
    if(!look.affine.empty()) {
        V result;
        for(int c=0;c<3;++c)result[c]=color.x*look.affine[c*4]+color.y*look.affine[c*4+1]+color.z*look.affine[c*4+2]+look.affine[c*4+3];
        return finish(result);
    }
    if(!look.monochrome_curve.empty()) {
        double y=dot(color,{.2125,.7154,.0721}),v=std::abs(y);
        v=(v<=.0031308?12.92*v:1.055*std::pow(v,1/2.4)-.055)*(y<0?-1:1);
        v=(v+1)/9*32768;int k=int(std::clamp(v,0.,32767.));
        V result;for(int c=0;c<3;++c)result[c]=look.monochrome_curve[k*4+c]+(look.monochrome_curve[(k+1)*4+c]-look.monochrome_curve[k*4+c])*(v-k);
        return finish(result);
    }
    V q;int k[3];
    for(int c=0;c<3;++c) {
        if(!look.axis.empty()) {
            // 座標在線性光域內插，保留負值與 HDR；邊界延伸而非截斷亮部。
            auto upper=std::upper_bound(look.axis.begin(),look.axis.end(),color[c]);
            k[c]=std::clamp(int(upper-look.axis.begin())-1,0,look.dimension-2);
            q[c]=(color[c]-look.axis[k[c]])/(look.axis[k[c]+1]-look.axis[k[c]]);
        } else {
            double v=std::clamp(color[c],0.,1.);
            v=(v<=.0031308?12.92*v:1.055*std::pow(v,1/2.4)-.055)*(look.dimension-1);
            k[c]=std::min(look.dimension-2,int(v));q[c]=v-k[c];
        }
    }
    auto a=mix(table_pixel(look,k[0],k[1],k[2]),table_pixel(look,k[0]+1,k[1],k[2]),q.x);
    auto b=mix(table_pixel(look,k[0],k[1]+1,k[2]),table_pixel(look,k[0]+1,k[1]+1,k[2]),q.x);
    auto c=mix(table_pixel(look,k[0],k[1],k[2]+1),table_pixel(look,k[0]+1,k[1],k[2]+1),q.x);
    auto d=mix(table_pixel(look,k[0],k[1]+1,k[2]+1),table_pixel(look,k[0]+1,k[1]+1,k[2]+1),q.x);
    V result=mix(mix(a,b,q.y),mix(c,d,q.y),q.z);

    return finish(result);
}
Image convolution(Image input, const std::vector<double> &kernel) {
    if(kernel.empty() || kernel.size()>65)throw std::invalid_argument("風格卷積資料不符");
    Image scratch(input.width,input.height);
    for(int axis=0;axis<2;++axis) {
        const Image &src=axis==0?input:scratch;Image &dst=axis==0?scratch:input;
        auto at=[&](long x,long y){return src.pixels[std::clamp(y,0L,long(src.height)-1)*src.width+std::clamp(x,0L,long(src.width)-1)];};
        parallel_rows(input.height,input.width,[&](size_t y) {for(size_t x=0;x<input.width;++x) {
            V sum=rgb(at(x,y))*kernel[0];
            for(size_t k=1;k<kernel.size();++k) sum+=(rgb(at(long(x)-(axis==0?long(k):0),long(y)-(axis==1?long(k):0)))+rgb(at(long(x)+(axis==0?long(k):0),long(y)+(axis==1?long(k):0))))*kernel[k];
            dst.pixels[y*dst.width+x]=pixel(sum,at(x,y).a);
        }});
    }
    return input;
}
// 只採用調整後的亮度；色度沿用原像素。
Pixel restore(Pixel source,Pixel adjusted) {
    V c=straight(source);double y=dot(c,exact_w),target=std::max(dot(straight(adjusted),exact_w),0.);
    // 超出色域的暗色在亮度趨近零時銜接到等量位移，避免跨過零的像素變成孤立黑點。
    V shifted=c+V(target-std::max(y,0.));
    if(y<=1e-20)return pixel(shifted*source.a,source.a);
    V result=lab_luminance(c,y,target/y);
    if(std::min({c.x,c.y,c.z})<0) {double t=std::clamp(y/.002,0.,1.);result=mix(shifted,result,t*t*(3-2*t));}
    return pixel(result*source.a,source.a);
}
}
RowStage print_stage(const Effects &e,const Database &data,bool monochrome) {
    const bool current=revised(e);const auto light=print_light(e,monochrome);
    const double contrast=current?print_grade(e,monochrome):std::exp2((e.get("print_contrast",50)-50)/50);
    if(contrast==1 && light=="reference" && e.text("view_illuminant","reference")=="reference")return [](Pixel *,size_t){};
    auto print=data.light_matrices.at(light).second,view=data.light_matrices.at(e.text("view_illuminant","reference")).first;
    return each_pixel([=](Pixel p) {
        V v=multiply(print,straight(p));for(int c=0;c<3;++c)v[c]=std::copysign(.18*std::pow(std::abs(v[c])/.18,contrast),v[c]);
        if(current && contrast!=1)v=contrast_shoulder(v,contrast);
        return pixel(multiply(view,v)*p.a,p.a);
    });
}
Image monochrome_filter(Image source,const Effects &e,double strength) {
    if(e.text("monochrome_filter","none")=="none" || e.get("monochrome_filter_strength")*strength<=0)return source;
    auto weights=monochrome_weights(e,strength);
    update_pixels(source,[&](Pixel &p,size_t){p=pixel(V(dot(rgb(p),weights)),p.a);});
    return source;
}
Image digital_look(Image source,const DigitalLook &look,const RowBlend &blend) {
    auto develop=[&](Pixel p){return pixel(lookup(look,straight(p))*p.a,p.a);};
    struct Cast {int region;V bias;double toe;};
    std::vector<Cast> casts;
    for(const auto &cast:look.casts)casts.push_back({cast.at("region").get<int>(),vec(cast.at("bias")),number(cast,"toe",0,0,1)});
    std::optional<ToneMasks> masks;
    if(!casts.empty())masks.emplace(source);
    // result 為該列的風格結果；加上色偏並混合後寫回原位置。
    auto complete=[&](auto &reader,size_t y,std::vector<Pixel> &result) {
        Pixel *row=source.pixels.data()+y*source.width;
        if(reader) {
            const auto *mask=reader->read(y,row,source.width);
            for(size_t x=0;x<source.width;++x)for(const auto &cast:casts) {
                const V bias=cast.bias*double(mask[x][size_t(cast.region)]);
                result[x]=pixel(cast.toe>0?toe_cast(straight(result[x]),bias,cast.toe)*result[x].a:rgb(result[x])+bias*result[x].a,result[x].a);
            }
        }
        if(blend)blend(row,result.data(),result.size());
        std::copy(result.begin(),result.end(),row);
    };
    auto finish=[&](const auto &styled) {
        parallel_bands(source.height,source.width,[&](size_t begin,size_t end) {
            std::optional<ToneMasks::Reader> reader;if(masks)reader.emplace(*masks);
            std::vector<Pixel> result(source.width);
            for(size_t y=begin;y<end;++y){styled(y,result);complete(reader,y,result);}
        });
        return std::move(source);
    };
    // 沒有空間效果時，查表、色偏與混合都只涉及同一像素，逐列就地完成。
    if(look.spatial.empty())return finish([&](size_t y,std::vector<Pixel> &result) {
        const Pixel *row=source.pixels.data()+y*source.width;for(size_t x=0;x<source.width;++x)result[x]=develop(row[x]);
    });
    auto output=transform(source,[&](Pixel p,size_t,size_t){return develop(p);});
    for(const auto &stage:look.spatial) {
        auto name=stage.at("filter").get<std::string>();const auto &params=stage.at("parameters");
        if(name=="CIBloom") {
            const double radius=params.at("inputRadius").get<double>(),intensity=params.at("inputIntensity");
            if(radius>0)gaussian_mix(output,radius,false,[&](double value,double blurred){return value+std::max(blurred-value,0.)*intensity;});
        } else if(name=="CISharpenLuminance") {
            auto blurred=convolution(output,stage.at("kernel").get<std::vector<double>>());double sharpness=params.at("inputSharpness");
            // 只取亮度的變化並等比例套回三個通道；逐通道銳化會使飽和邊緣旁的灰色染上互補色。
            update_pixels(output,[&](Pixel &p,size_t i) {
                const double y=dot(rgb(p),w),change=(y-dot(rgb(blurred.pixels[i]),w))*sharpness;
                p=pixel(rgb(p)*(1+std::clamp(change/std::max(y,1e-4),-.5,.5)),p.a);
            });
        } else throw std::invalid_argument("未支援的風格空間效果");
    }
    return finish([&](size_t y,std::vector<Pixel> &result){std::copy_n(output.pixels.data()+y*output.width,output.width,result.data());});
}
Image white_balance(Image source,const Json &adjustment,double strength,const Database &data,bool revised) {
    double warmth=number(adjustment,"whiteBalanceWarmth",0,-100,100)*strength,tint=number(adjustment,"whiteBalanceTint",0,-100,100)*strength;
    if(std::abs(warmth)<=.001 && std::abs(tint)<=.001)return source;
    auto matrix=revised?WhiteBalance::matrix(data,warmth,tint):data.white_balance_matrix(warmth,tint);
    update_pixels(source,[&](Pixel &p,size_t){p=pixel(multiply(matrix,rgb(p)),p.a);});
    return source;
}
NeutralBalance neutral_balance(V sample,double warmth,double tint,double strength,const Database &data,bool revised) {
    if(!std::isfinite(strength) || strength<=0 || strength>1 || !std::isfinite(warmth) || !std::isfinite(tint))throw std::invalid_argument("白平衡取樣參數不符");
    for(int c=0;c<3;++c) {
        if(!std::isfinite(sample[c]) || sample[c]<=.02 || sample[c]>=.99)throw std::invalid_argument("白平衡樣本太暗或過曝");
        sample[c]=sample[c]<=.04045?sample[c]/12.92:std::pow((sample[c]+.055)/1.055,2.4);
    }
    auto balance=[&](double w,double t){return revised?WhiteBalance::matrix(data,w*strength,t*strength):data.white_balance_matrix(w*strength,t*strength);};
    auto m=balance(warmth,tint);
    double determinant=dot(m[0],cross(m[1],m[2]));
    auto c0=cross(m[1],m[2])/determinant,c1=cross(m[2],m[0])/determinant,c2=cross(m[0],m[1])/determinant;
    V base=c0*sample.x+c1*sample.y+c2*sample.z;
    auto loss=[&](double w,double t){auto v=multiply(balance(w,t),base);double r=std::log(std::max(v.x,1e-8)/std::max(v.y,1e-8)),b=std::log(std::max(v.z,1e-8)/std::max(v.y,1e-8));return r*r+b*b;};
    double w=warmth,t=tint,best=loss(w,t);
    for(double step:{40.,10.,2.5,.5,.1})for(int i=0;i<5;++i) {
        double nextW=w,nextT=t;
        for(double dw:{-step,0.,step})for(double dt:{-step,0.,step}) {
            double cw=std::clamp(w+dw,-100.,100.),ct=std::clamp(t+dt,-100.,100.),value=loss(cw,ct);
            if(value<best){best=value;nextW=cw;nextT=ct;}
        }
        if(nextW==w && nextT==t)break;
        w=nextW;t=nextT;
    }
    // 通道比仍差 4% 以上代表調整已到上限，由介面提示。
    return {w,t,best<.04*.04};
}
Image tone_zones(Image source,const Json &adjustment,double strength,bool monochrome,const std::string &style,const Database &data) {
    const char *intensities[]={"shadowIntensity","midtoneIntensity","highlightIntensity"};
    const char *warmths[]={"shadowWarmth","midtoneWarmth","highlightWarmth"};
    struct Zone {int region;Matrix balance;const ToneMapping *mapping;double amount;};
    std::vector<Zone> zones;const bool current=revised(adjustment);
    for(int region=0;region<3;++region) {
        double intensity=number(adjustment,intensities[region],0,0,100)*strength,warmth=monochrome?0:number(adjustment,warmths[region],0,-100,100)*(current?1:strength);
        if(intensity<=.001 && std::abs(warmth)<=.001)continue;
        zones.push_back({region,current?WhiteBalance::matrix(data,warmth,0):data.white_balance_matrix(warmth,0),&data.tone_mappings.at(style)[region],intensity/100});
    }
    if(zones.empty())return source;
    const ToneMasks masks(source);
    // 各分區都以原像素為輸入，依序累加到結果；同一像素內完成即可就地寫回。
    auto adjust=[&](Pixel p,const std::array<float,3> &weights) {
        const V mask(weights[0],weights[1],weights[2]);const double total=mask.x+mask.y+mask.z;
        if(!(total>.0001))return p;
        const V color=straight(p);Pixel output=p;
        for(const auto &zone:zones) {
            V branch=multiply(zone.balance,color);
            if(zone.amount>.001) {
                const auto &mapping=*zone.mapping;V mapped=multiply(mapping.rows,branch)+mapping.bias;
                if(!mapping.curve.empty())for(int c=0;c<3;++c) {
                    double v=(mapped[c]+1)/5*16384;int k=int(std::clamp(v,0.,16383.));
                    mapped[c]=mapping.curve[k]+(mapping.curve[k+1]-mapping.curve[k])*(v-k);
                }
                branch=branch*(1-zone.amount)+mapped*zone.amount;
            }
            output=pixel(rgb(output)+(branch*p.a-rgb(p))*(mask[zone.region]/total),p.a);
        }
        return output;
    };
    parallel_bands(source.height,source.width,[&](size_t begin,size_t end) {
        ToneMasks::Reader reader(masks);
        for(size_t y=begin;y<end;++y) {
            Pixel *row=source.pixels.data()+y*source.width;const auto *mask=reader.read(y,row,source.width);
            for(size_t x=0;x<source.width;++x)row[x]=adjust(row[x],mask[x]);
        }
    });
    return source;
}
Image lab_adjustment(Image source,const Json &adjustment) {
    double vibrance=number(adjustment,"vibrance",0,-100,100)/100,saturation=number(adjustment,"saturation",0,-100,100)/100;
    if(vibrance==0 && saturation==0)return source;
    if(refined(adjustment)) {
        update_pixels(source,[&](Pixel &p,size_t){p=p.a>0?pixel(refined_color(straight(p),vibrance,saturation)*p.a,p.a):Pixel{0,0,0,0};});
        return source;
    }
    update_pixels(source,[&](Pixel &p,size_t){p=p.a>0?pixel(lab_color(straight(p),vibrance,saturation)*p.a,p.a):Pixel{0,0,0,0};});
    return source;
}
Image lens_shading(Image source,const Json &adjustment,double strength,const Database &data,bool revised) {
    double amount=number(adjustment,"devignette",0,0,100)/100*strength,vignette=number(adjustment,"vignette",0,0,100)/100*strength;
    if(revised) {
        // 以到角落的距離計算：任何長寬比的角落都一樣暗，且不會歸零；見 PhotoVignetteProcessor.swift。
        if(vignette<=.005)return source;
        const double scale=2/std::hypot(double(source.width),double(source.height));
        parallel_rows(source.height,source.width,[&](size_t y) {for(size_t x=0;x<source.width;++x) {
            auto &p=source.pixels[y*source.width+x];
            const double t=std::min(1.,std::hypot(x+.5-source.width*.5,y+.5-source.height*.5)*scale);
            p=pixel(rgb(p)*std::pow(std::cos(1.2*t),1.8*vignette),p.a);
        }});
        return source;
    }
    if(amount<=.005 && vignette<=.005)return source;
    if(vignette>.005 && data.vignette.empty())throw std::runtime_error("缺少暗角曲線");
    double r0=std::min(source.width,source.height)*.32,r1=std::max(source.width,source.height)*.78;
    parallel_rows(source.height,source.width,[&](size_t y) {for(size_t x=0;x<source.width;++x) {
        auto &p=source.pixels[y*source.width+x];
        double radius=std::hypot(x+.5-source.width*.5,y+.5-source.height*.5);
        double gain=amount>.005?std::exp2(amount*std::clamp((radius-r0)/(r1-r0),0.,1.)):1;
        if(vignette>.005) {
            double v=std::min(radius/std::min(source.width,source.height)*512,4096.);int k=std::min(4095,int(v));
            gain*=std::pow(data.vignette[k]+(data.vignette[k+1]-data.vignette[k])*(v-k),vignette*.9);
        }
        p=pixel(rgb(p)*gain,p.a);
    }});
    return source;
}
namespace {
// 局部明暗曲線。導向基底只保留縮小影像上的係數，其餘由該位置的像素即時求得。
class LocalToneCurve {
    using Field=GuidedField<1>;
    double contrast_,highlights_,shadows_;
    std::optional<Field> base_;
    static Field::Value signal(Pixel p) {return {float(std::log2(std::max(dot(straight(p),w),1e-6)))};}
public:
    // input(i) 傳回套用曲線前的第 i 個像素。
    template<class Input> LocalToneCurve(const Image &image,double contrast,double highlights,double shadows,const Input &input)
        : contrast_(contrast),highlights_(highlights),shadows_(shadows) {
        if(std::abs(contrast)>.001 || std::abs(highlights)>.001 || std::abs(shadows)>.001)
            base_.emplace(image.width,image.height,.01,[&](size_t i){return signal(input(i));});
    }
    // 逐列套用；每個執行緒各用一個讀取器。
    class Reader {
        const LocalToneCurve &curve_;std::optional<Field::Reader> base_;std::vector<Field::Value> log_,smoothed_;
    public:
        explicit Reader(const LocalToneCurve &curve) : curve_(curve) {if(curve.base_)base_.emplace(*curve.base_);}
        void apply(size_t y,Pixel *row,size_t width) {
            if(!base_)return;
            log_.resize(width);
            for(size_t x=0;x<width;++x)log_[x]=signal(row[x]);
            smoothed_=log_;base_->read(y,smoothed_.data());
            for(size_t x=0;x<width;++x)row[x]=curve_.adjust(row[x],log_[x][0],smoothed_[x][0]);
        }
    };
private:
    Pixel adjust(Pixel p,double l,double b) const {
        const double luma=dot(straight(p),w);
        if(luma<=0 || p.a<=0)return p;
        const double detailGain=1+std::max(contrast_,0.)*.12+std::min(contrast_,0.)*.08,pivot=std::log2(.18),detail=l-b;
        double result;
        if(std::abs(detail)<.45) {
            auto mid=local_tone_point(b-pivot,contrast_,highlights_,shadows_);mid.y=detailGain;
            result=detail<0?detail_segment((detail+.45)/.45,local_tone_point(b-pivot-.45,contrast_,highlights_,shadows_),mid,.45):detail_segment(detail/.45,mid,local_tone_point(b-pivot+.45,contrast_,highlights_,shadows_),.45);
        } else result=local_tone_point(l-pivot,contrast_,highlights_,shadows_).x;
        double ratio=std::exp2(pivot+result)/std::max(std::exp2(l),1e-6);
        if(luma<1e-6){double t=luma/1e-6;ratio=ratio*(ratio*t+1-t)/(ratio+(1-ratio)*t*(1-t));}
        return pixel(rgb(p)*ratio,p.a);
    }
};
}
Image plan_tone(Image source,const Json &adjustment,double strength,bool monochrome,const Database &data) {
    auto zones=adjustment.value("sourceToneZones",Json());
    if(zones.is_null() || strength<=.001)return source;
    if(!zones.is_object())throw std::invalid_argument("分區色調格式不符");
    struct Zone {double saturation,tint;Matrix balance;std::optional<LocalToneCurve> curve;std::vector<std::array<float,3>> softened;};
    std::array<Zone,3> branches;int region=0;
    auto color=[](const Zone &zone,Pixel p) {
        if(std::abs(zone.saturation-1)>.001)p=pixel(mix(V(dot(rgb(p),{.2125,.7154,.0721})),rgb(p),zone.saturation),p.a);
        if(std::abs(zone.tint)>.001)p=pixel(multiply(zone.balance,rgb(p)),p.a);
        return p;
    };
    auto branch_row=[&](const Zone &zone,LocalToneCurve::Reader &curve,size_t y,std::vector<Pixel> &line) {
        const Pixel *row=source.pixels.data()+y*source.width;
        for(size_t x=0;x<source.width;++x)line[x]=color(zone,row[x]);
        curve.apply(y,line.data(),source.width);
    };
    for(const char *key:{"shadows","midtones","highlights"}) {
        const auto &settings=zones.value(key,Json::object());auto &zone=branches[region++];
        zone.saturation=monochrome?1:1+number(settings,"base_tone",0,-100,100)/100*.55*strength;
        zone.tint=monochrome?0:number(settings,"tint",0,-100,100)/100*strength;
        if(std::abs(zone.tint)>.001)zone.balance=data.white_balance_matrix(0,zone.tint*80/.6);
        zone.curve.emplace(source,number(settings,"contrast",0,-100,100)/100*strength,number(settings,"highlights",0,-100,100)/100*strength,
            number(settings,"shadows",0,-100,100)/100*strength,[&](size_t i){return color(zone,source.pixels[i]);});
        const double softness=number(settings,"softness",0,0,100)/100*strength;
        if(softness<=.005)continue;
        // 柔化需要鄰近像素；只有此分區才保存自己的 RGB 結果。
        const double scale=std::clamp(double(std::max(source.width,source.height))/1024,.5,3.),amount=std::min(.66,softness*1.18);
        zone.softened.resize(source.pixels.size());
        parallel_bands(source.height,source.width,[&](size_t begin,size_t end) {
            LocalToneCurve::Reader curve(*zone.curve);std::vector<Pixel> line(source.width);
            for(size_t y=begin;y<end;++y) {
                branch_row(zone,curve,y,line);
                for(size_t x=0;x<source.width;++x)zone.softened[y*source.width+x]={line[x].r,line[x].g,line[x].b};
            }
        });
        std::vector<float> scratch;
        for(size_t c=0;c<3;++c)gaussian_channel(scratch,source.width,source.height,(.75+softness*7)*scale,[&](size_t y,float *out) {
            const auto *row=zone.softened.data()+y*source.width;for(size_t x=0;x<source.width;++x)out[x]=row[x][c];
        },[&](size_t y,const float *blurred) {
            auto *row=zone.softened.data()+y*source.width;for(size_t x=0;x<source.width;++x)row[x][c]=float(row[x][c]*(1-amount)+blurred[x]*amount);
        });
    }
    const ToneMasks masks(source);const auto fade=plan_fade_lifts(zones,strength);
    parallel_bands(source.height,source.width,[&](size_t begin,size_t end) {
        ToneMasks::Reader reader(masks);std::vector<LocalToneCurve::Reader> curves;
        for(const auto &zone:branches)curves.emplace_back(*zone.curve);
        std::array<std::vector<Pixel>,3> lines;for(auto &line:lines)line.resize(source.width);
        for(size_t y=begin;y<end;++y) {
            Pixel *row=source.pixels.data()+y*source.width;const auto *mask=reader.read(y,row,source.width);
            for(size_t c=0;c<3;++c)if(branches[c].softened.empty())branch_row(branches[c],curves[c],y,lines[c]);
            for(size_t x=0;x<source.width;++x) {
                const Pixel p=row[x];const double total=double(mask[x][0])+mask[x][1]+mask[x][2];Pixel result=p;
                if(total>.0001)for(size_t c=0;c<3;++c) {
                    V branch;
                    if(branches[c].softened.empty())branch=rgb(lines[c][x]);
                    else {const auto &q=branches[c].softened[y*source.width+x];branch={q[0],q[1],q[2]};}
                    result=pixel(rgb(result)+(branch-rgb(p))*double(mask[x][c])/total,p.a);
                }
                row[x]=fade.empty()?result:plan_fade_pixel(result,fade);
            }
        }
    });
    return source;
}
namespace {
Image tonal_curve(Image source,const std::optional<TonalCurve> &curve) {
    if(!curve)return source;
    using Field=GuidedField<1>;
    const Field base(source.width,source.height,curve->epsilon,[&](size_t i){return Field::Value{TonalCurve::signal(source.pixels[i])};});
    parallel_bands(source.height,source.width,[&](size_t begin,size_t end) {
        Field::Reader reader(base);std::vector<Field::Value> signal(source.width),smoothed;
        for(size_t y=begin;y<end;++y) {
            Pixel *row=source.pixels.data()+y*source.width;
            for(size_t x=0;x<source.width;++x)signal[x]={TonalCurve::signal(row[x])};
            smoothed=signal;reader.read(y,smoothed.data());
            for(size_t x=0;x<source.width;++x)if(row[x].a>0)row[x]=pixel(curve->apply(rgb(row[x]),signal[x][0],smoothed[x][0]),row[x].a);
        }
    });
    return source;
}
}
Image digital_exposure(Image source,const Json &adjustment,double strength,bool display_referred,bool shoulder) {
    auto ev=[&](const char *key){return slider_to_ev(number(adjustment,key,0,-100,100)*strength);};
    return tonal_curve(std::move(source),TonalCurve::exposures(ev("exposure"),ev("highlightExposure"),ev("midtoneExposure"),ev("shadowExposure"),display_referred,shoulder));
}
Image local_tone(Image source,const Json &adjustment,double strength,bool hdr) {
    if(refined(adjustment)) {
        source=tonal_curve(std::move(source),TonalCurve::tones(number(adjustment,"contrast",0,-100,100)/100*strength,(number(adjustment,"brightness",50,0,100)-50)/50*strength));
        return hdr?tonal_curve(std::move(source),TonalCurve::ranges(adjustment)):source;
    }
    const double contrast=number(adjustment,"contrast",0,-100,100)/100*strength,
                 brightness=(number(adjustment,"brightness",50,0,100)-50)/50*strength*.06;
    if(std::abs(contrast)>.001 || std::abs(brightness)>.00006) {
        auto brighten=[&](Pixel p){return pixel(rgb(p)+brightness*p.a,p.a);};
        const LocalToneCurve curve(source,contrast,0,0,[&](size_t i){return brighten(source.pixels[i]);});
        parallel_bands(source.height,source.width,[&](size_t begin,size_t end) {
            LocalToneCurve::Reader reader(curve);std::vector<Pixel> line(source.width);
            for(size_t y=begin;y<end;++y) {
                Pixel *row=source.pixels.data()+y*source.width;
                for(size_t x=0;x<source.width;++x)line[x]=brighten(row[x]);
                reader.apply(y,line.data(),source.width);
                for(size_t x=0;x<source.width;++x)row[x]=restore(row[x],line[x]);
            }
        });
    }
    ToneSettings settings(adjustment);
    if(!hdr || settings.amount<=.0001)return source;
    using Field=GuidedField<1>;
    auto signal=[](Pixel p){return Field::Value{float(std::log2(std::max(dot(straight(p),w),0.)+1e-5))};};
    const Field base(source.width,source.height,.0015,[&](size_t i){return signal(source.pixels[i]);});
    auto adjust=[&](Pixel p,double l,double b) {
        const V color=straight(p);const double sourceY=dot(color,w);
        if(p.a<=0 || (sourceY<=0 && settings.points[0]<=0))return p;
        const double d=l-b;
        double result;
        if(std::abs(d)<.35) {
            TonePoint middle=hdr_point(b,settings);middle.y=settings.detail;
            result=d<0?detail_segment((d+.35)/.35,hdr_point(b-.35,settings),middle,.35):detail_segment(d/.35,middle,hdr_point(b+.35,settings),.35);
        } else result=hdr_point(l,settings).x;
        double targetY=std::max(std::exp2(l+(result-l)*settings.amount)-1e-5,0.);V chroma=color-sourceY;
        double ceiling=std::max({1.,color.x,color.y,color.z}),fit=1;
        for(int c=0;c<3;++c) {
            if(chroma[c]>1e-6)fit=std::min(fit,(ceiling-targetY)/chroma[c]);
            else if(chroma[c]<-1e-6)fit=std::min(fit,-targetY/chroma[c]);
        }
        return pixel(max(V(targetY)+chroma*std::clamp(fit,0.,1.),0)*p.a,p.a);
    };
    parallel_bands(source.height,source.width,[&](size_t begin,size_t end) {
        Field::Reader reader(base);std::vector<Field::Value> log(source.width),smoothed;std::vector<Pixel> line(source.width);
        for(size_t y=begin;y<end;++y) {
            Pixel *row=source.pixels.data()+y*source.width;
            for(size_t x=0;x<source.width;++x)log[x]=signal(row[x]);
            smoothed=log;reader.read(y,smoothed.data());
            for(size_t x=0;x<source.width;++x)line[x]=adjust(row[x],log[x][0],smoothed[x][0]);
            for(size_t x=0;x<source.width;++x)row[x]=restore(row[x],line[x]);
        }
    });
    return source;
}
}
