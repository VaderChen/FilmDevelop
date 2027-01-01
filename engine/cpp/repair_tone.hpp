#pragma once
// 把線性 RAW 的顏色換算成同一張照片相機顯影的顏色；理由與步驟見 PhotoStyleShared/PhotoRepairTone.swift。
#include "repair_patches.hpp"
#include <optional>

namespace filmdevelop {
class RepairTone {
    static constexpr int terms=20,passes=3;
    static constexpr double ridge=1e-3,global_weight=.05;
    using Row=std::array<double,terms>;using Color=std::array<double,3>;
    std::array<Color,terms> coefficients{};double peak=1;
    static double encode(double value){const double v=std::min(1.,std::max(0.,value));return v<=.0031308?12.92*v:1.055*std::pow(v,1/2.4)-.055;}
    static double decode(double value){const double v=std::min(1.,std::max(0.,value));return v<=.04045?v/12.92:std::pow((v+.055)/1.055,2.4);}
    static Row basis(double r,double g,double b) {
        return {1,r,g,b,r*r,g*g,b*b,r*g,g*b,r*b,r*r*r,g*g*g,b*b*b,r*r*g,r*r*b,g*g*r,g*g*b,b*b*r,b*b*g,r*g*b};
    }
    Color evaluate(const Row &row) const {
        Color sum{};for(int i=0;i<terms;++i)for(int c=0;c<3;++c)sum[c]+=coefficients[i][c]*row[i];
        return sum;
    }
    /// 對稱正定矩陣，只使用下三角。
    static bool solve(std::array<double,terms*terms> l,std::array<Color,terms> &x) {
        for(int i=0;i<terms;++i)for(int j=0;j<=i;++j) {
            double sum=l[i*terms+j];for(int k=0;k<j;++k)sum-=l[i*terms+k]*l[j*terms+k];
            if(i==j){if(!(sum>0))return false;l[i*terms+i]=std::sqrt(sum);}else l[i*terms+j]=sum/l[j*terms+j];
        }
        for(int c=0;c<3;++c) {
            for(int i=0;i<terms;++i){for(int k=0;k<i;++k)x[i][c]-=x[k][c]*l[i*terms+k];x[i][c]/=l[i*terms+i];}
            for(int i=terms-1;i>=0;--i){for(int k=i+1;k<terms;++k)x[i][c]-=x[k][c]*l[k*terms+i];x[i][c]/=l[i*terms+i];}
        }
        return true;
    }
public:
    static constexpr int local_grid=96,global_grid=48;
    /// linear 與 display 為相同位置的線性光顏色；前 local 個取自貼片四周，其餘取自整張照片。
    static std::optional<RepairTone> fitted(const std::vector<photocore::Pixel> &linear,const std::vector<photocore::Pixel> &display,size_t local) {
        if(linear.size()!=display.size() || local<64 || local>linear.size())return std::nullopt;
        std::vector<double> levels;
        for(size_t i=0;i<local;++i){const auto &p=linear[i];const double m=std::max(p.r,std::max(p.g,p.b));if(std::isfinite(m))levels.push_back(m);}
        if(levels.empty())return std::nullopt;
        std::sort(levels.begin(),levels.end());
        RepairTone tone;tone.peak=std::max(1.,levels[std::min(levels.size()-1,levels.size()*199/200)]);
        std::vector<Row> x;std::vector<Color> y;std::vector<double> base;
        for(size_t i=0;i<linear.size();++i) {
            const auto &l=linear[i],&o=display[i];
            if(!std::isfinite(double(l.r)+l.g+l.b+o.r+o.g+o.b) || std::max(l.r,std::max(l.g,l.b))>tone.peak)continue;
            x.push_back(basis(encode(l.r/tone.peak),encode(l.g/tone.peak),encode(l.b/tone.peak)));y.push_back({encode(o.r),encode(o.g),encode(o.b)});base.push_back(i<local?1:global_weight);
        }
        if(x.size()<64)return std::nullopt;
        auto weights=base;
        for(int pass=0;pass<passes;++pass) {
            // 朝「顏色不變」收斂；顏色單一的地方才不會往外推出離譜的結果。
            std::array<double,terms*terms> matrix{};std::array<Color,terms> right{};double total=0;
            for(size_t i=0;i<x.size();++i) {
                const auto &row=x[i];const double w=weights[i];total+=w;
                for(int a=0;a<terms;++a){const double v=row[a]*w;for(int c=0;c<3;++c)right[a][c]+=(y[i][c]-row[1+c])*v;for(int b=0;b<=a;++b)matrix[a*terms+b]+=v*row[b];}
            }
            for(int a=0;a<terms;++a)matrix[a*terms+a]+=ridge*total*(a==0?1e-3:1);
            if(!solve(matrix,right))return std::nullopt;
            tone.coefficients=right;for(int c=0;c<3;++c)tone.coefficients[1+c][c]+=1;
            // 移動的物件或過曝的像素不是同一個對應關係，降低其影響。
            std::vector<double> errors(x.size());
            for(size_t i=0;i<x.size();++i){const auto v=tone.evaluate(x[i]);for(int c=0;c<3;++c)errors[i]=std::max(errors[i],std::abs(y[i][c]-v[c]));}
            auto sorted=errors;std::nth_element(sorted.begin(),sorted.begin()+ptrdiff_t(sorted.size()/2),sorted.end());const double scale=3*(sorted[sorted.size()/2]+1e-4);
            for(size_t i=0;i<weights.size();++i){const double e=errors[i]/scale;weights[i]=base[i]/(1+e*e);}
        }
        return tone;
    }
    /// 輸入與輸出皆為線性光。
    photocore::Pixel display(photocore::Pixel p) const {
        const auto v=evaluate(basis(encode(p.r/peak),encode(p.g/peak),encode(p.b/peak)));
        return {float(decode(v[0])),float(decode(v[1])),float(decode(v[2])),p.a};
    }
};

/// 貼片改用相機顯影的顏色；linear 與 display 為同一張照片的兩份顯影。舊紀錄的貼片不換算。
inline std::vector<RepairPatch> adapted_patches(std::vector<RepairPatch> patches,const photocore::Image &linear,const photocore::Image &display) {
    using photocore::Pixel;
    if(linear.width!=display.width || linear.height!=display.height)return patches;
    auto colors=[](const photocore::Image &image,double left,double top,double width,double height,int count,bool averaged,std::vector<Pixel> &out) {
        const int w=int(image.width),h=int(image.height),reach=averaged?1:0;const float share=1.f/((2*reach+1)*(2*reach+1));
        for(int j=0;j<count;++j)for(int i=0;i<count;++i) {
            const int x=int(left+(i+.5)*width/count),y=int(top+(j+.5)*height/count);Pixel sum{0,0,0,1};
            for(int b=-reach;b<=reach;++b)for(int a=-reach;a<=reach;++a) {
                const auto &p=image.pixels[size_t(std::clamp(y+b,0,h-1))*w+std::clamp(x+a,0,w-1)];sum.r+=p.r*share;sum.g+=p.g*share;sum.b+=p.b*share;
            }
            out.push_back(sum);
        }
    };
    const double W=double(linear.width),H=double(linear.height);
    for(auto &patch:patches) {
        const double x=patch.x*W,y=(1-patch.y-patch.height)*H,w=patch.width*W,h=patch.height*H,dx=std::max(32.,w/2),dy=std::max(32.,h/2);
        if(!patch.detailed || !std::isfinite(x+y+w+h) || w<=0 || h<=0)continue;
        const double left=std::max(0.,std::floor(x-dx)),top=std::max(0.,std::floor(y-dy)),right=std::min(W,std::ceil(x+w+dx)),bottom=std::min(H,std::ceil(y+h+dy));
        if(right-left<8 || bottom-top<8)continue;
        std::vector<Pixel> from,to;
        for(auto [image,out]:{std::pair{&linear,&from},std::pair{&display,&to}}) {
            colors(*image,left,top,right-left,bottom-top,RepairTone::local_grid,true,*out);colors(*image,0,0,W,H,RepairTone::global_grid,false,*out);
        }
        const auto tone=RepairTone::fitted(from,to,size_t(RepairTone::local_grid)*RepairTone::local_grid);if(!tone)continue;
        const float gain=float(patch.gain);
        photocore::film_cpu::update_pixels(patch.image,[&](Pixel &p,size_t){p=tone->display({p.r*gain,p.g*gain,p.b*gain,p.a});});patch.gain=1;
    }
    return patches;
}
}
