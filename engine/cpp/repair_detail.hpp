#pragma once
// 修補時決定模型要看哪些範圍，並補回原尺寸的細節。
// 與 PhotoStyleShared/PhotoRepairDetail.swift 為同一套計算；步驟、順序與亂數相同，修改時兩邊一起改。
#include "film_internal.hpp"
#include <cstdint>
#include <functional>
#include <limits>

namespace filmdevelop::repair {
using photocore::Image;
using photocore::Pixel;

struct Box {
    int x=0,y=0,width=0,height=0;
    int max_x() const {return x+width;}
    int max_y() const {return y+height;}
    bool operator==(const Box &o) const {return x==o.x && y==o.y && width==o.width && height==o.height;}
};
/// 一次交給模型的範圍 frame，以及採用結果的部分 core；單位為像素，由上往下。
struct Window {Box frame,core;};
using Hole=std::vector<uint8_t>;

constexpr double surroundings=3.5,line_surroundings=4,elongation=2.5,softness=1;
constexpr int radius=3,rounds=5;
constexpr float tolerance=.0006f;

inline int rounded(double v){return int(std::round(v));}

// MARK: 範圍

/// 縮小的塗抹處，用來快速查詢某個範圍內塗抹在哪裡。ratio 為此圖相對於工作影像的比例。
struct Probe {
    Hole hole;int width,height;Box painted;double ratio;
    /// 範圍內塗抹處的外框，四周多留一格；沒有塗抹時回傳 false。
    bool bounds(Box box,Box &result) const {
        const int a=std::max(0,int((box.x-painted.x)*ratio)-1),b=std::min(width-1,int((box.max_x()-painted.x)*ratio)+1);
        const int c=std::max(0,int((box.y-painted.y)*ratio)-1),d=std::min(height-1,int((box.max_y()-painted.y)*ratio)+1);
        int x0=std::numeric_limits<int>::max(),y0=x0,x1=-1,y1=-1;
        for(int y=c;y<=d;++y)for(int x=a;x<=b;++x)if(hole[size_t(y)*width+x]){x0=std::min(x0,x);y0=std::min(y0,y);x1=std::max(x1,x);y1=std::max(y1,y);}
        if(x1<0)return false;
        auto edge=[&](int value,int origin){return origin+int(std::floor(value/ratio));};
        const int left=std::max(box.x,edge(x0-1,painted.x)),top=std::max(box.y,edge(y0-1,painted.y));
        const int right=std::min(box.max_x(),edge(x1+2,painted.x)+1),bottom=std::min(box.max_y(),edge(y1+2,painted.y)+1);
        if(left>=right || top>=bottom)return false;
        result={left,top,right-left,bottom-top};return true;
    }
};

/// thickness 為塗抹處最寬的地方；單位與 painted 相同。
inline std::vector<Window> windows(const Probe &probe,double thickness,int image_width,int image_height,int model,int maximum) {
    const Box painted=probe.painted;
    auto frame=[&](Box core,int side) {
        auto axis=[&](int start,int length,int limit) {
            int size=std::min(limit,std::max(side,length));
            return std::pair{std::min(limit-size,std::max(0,start+length/2-size/2)),size};
        };
        auto [x,w]=axis(core.x,core.width,image_width);auto [y,h]=axis(core.y,core.height,image_height);
        return Box{x,y,w,h};
    };
    const int longest=std::max(painted.width,painted.height),whole=std::max(model,rounded(longest*surroundings));
    const std::vector<Window> single{{frame(painted,whole),painted}};
    if(whole<=model || longest<=thickness*elongation)return single;
    for(double side=std::max(double(model),thickness*line_surroundings);side<whole;side*=1.25) {
        // 線愈細，兩側需要的周圍愈少，每段就能處理愈長。
        const int step=std::max(1,int(std::min(side*.75,std::max(side*.5,side-thickness*(line_surroundings-1)))));
        std::vector<Window> result;
        // 由塗抹處的起點開始切，不從固定的格線切，避免只剩幾個像素的零頭也要執行一次模型。
        Box rest;
        for(int y=painted.y;y<painted.max_y() && probe.bounds({painted.x,y,painted.width,painted.max_y()-y},rest);) {
            y=rest.y;const int height=std::min(step,painted.max_y()-y);Box next;
            for(int x=painted.x;x<painted.max_x() && probe.bounds({x,y,painted.max_x()-x,height},next);x+=step) {
                x=next.x;Box core=next;
                if(!probe.bounds({x,y,std::min(step,painted.max_x()-x),height},core))core=next;
                result.push_back({frame(core,int(side)),core});
            }
            y+=height;
        }
        if(int(result.size())<=maximum)return result.empty()?single:result;
    }
    return single;
}

/// 塗抹處最寬的地方（像素）：到邊緣最遠距離的兩倍。
inline double thickness(const Hole &hole,int width,int height) {
    const int w=width+2,h=height+2;std::vector<float> d(size_t(w)*h);
    for(int y=0;y<height;++y)for(int x=0;x<width;++x)if(hole[size_t(y)*width+x])d[size_t(y+1)*w+x+1]=float(w+h);
    const float diagonal=std::sqrt(2.f);float best=0;
    for(int y=1;y<h-1;++y)for(int x=1;x<w-1;++x) {
        const size_t i=size_t(y)*w+x;if(d[i]<=0)continue;
        d[i]=std::min(d[i],std::min(std::min(d[i-1],d[i-w])+1,std::min(d[i-w-1],d[i-w+1])+diagonal));
    }
    for(int y=h-2;y>0;--y)for(int x=w-2;x>0;--x) {
        const size_t i=size_t(y)*w+x;if(d[i]<=0)continue;
        d[i]=std::min(d[i],std::min(std::min(d[i+1],d[i+w])+1,std::min(d[i+w+1],d[i+w-1])+diagonal));best=std::max(best,d[i]);
    }
    return double(best)*2;
}

// MARK: 影像

inline float encoded(float value,float scale) {
    const float v=std::isfinite(value)?std::min(1.f,std::max(0.f,value*scale)):0;
    return v<=.0031308f?12.92f*v:1.055f*std::pow(v,1/2.4f)-.055f;
}
inline Pixel encoded(Pixel p,float scale){return {encoded(p.r,scale),encoded(p.g,scale),encoded(p.b,scale),1};}
inline float decoded(float value,float scale) {
    const float v=std::min(1.f,std::max(0.f,value));
    return (v<=.04045f?v/12.92f:std::pow((v+.055f)/1.055f,2.4f))*scale;
}
inline Pixel decoded(Pixel p,float scale){return {decoded(p.r,scale),decoded(p.g,scale),decoded(p.b,scale),1};}
inline Pixel weighted(Pixel a,float x,Pixel b,float y){return {a.r*x+b.r*y,a.g*x+b.g*y,a.b*x+b.b*y,a.a*x+b.a*y};}
inline void add(Pixel &a,Pixel b,float weight){a.r+=b.r*weight;a.g+=b.g*weight;a.b+=b.b*weight;a.a+=b.a*weight;}

/// 座標以像素邊界為整數；邊緣延伸。
inline Pixel sample(const Image &image,double u,double v) {
    const double x=std::min(double(image.width-1),std::max(0.,u-.5)),y=std::min(double(image.height-1),std::max(0.,v-.5));
    const size_t x0=size_t(x),y0=size_t(y),x1=std::min(image.width-1,x0+1),y1=std::min(image.height-1,y0+1);const float fx=float(x-double(x0)),fy=float(y-double(y0));
    const Pixel *p=image.pixels.data();const size_t w=image.width;
    return weighted(weighted(p[y0*w+x0],1-fx,p[y0*w+x1],fx),1-fy,weighted(p[y1*w+x0],1-fx,p[y1*w+x1],fx),fy);
}

inline Image blurred(const Image &image,double sigma) {
    const int reach=int(std::ceil(sigma*3)),w=int(image.width),h=int(image.height);std::vector<float> weights;float total=0;
    for(int i=-reach;i<=reach;++i){weights.push_back(float(std::exp(-double(i*i)/(2*sigma*sigma))));total+=weights.back();}
    for(auto &v:weights)v/=total;
    Image middle(image.width,image.height),output(image.width,image.height);
    for(int y=0;y<h;++y)for(int x=0;x<w;++x) {
        Pixel v{0,0,0,0};for(int i=0;i<=2*reach;++i)add(v,image.pixels[size_t(y)*w+std::clamp(x+i-reach,0,w-1)],weights[i]);
        middle.pixels[size_t(y)*w+x]=v;
    }
    for(int y=0;y<h;++y)for(int x=0;x<w;++x) {
        Pixel v{0,0,0,0};for(int i=0;i<=2*reach;++i)add(v,middle.pixels[size_t(std::clamp(y+i-reach,0,h-1))*w+x],weights[i]);
        output.pixels[size_t(y)*w+x]=v;
    }
    return output;
}

/// 範圍縮小，每一格取涵蓋面積的平均；convert 於平均前套用到每個像素。
template<class Convert> Image reduced(const Image &image,Box box,int width,int height,const Convert &convert) {
    using Weights=std::pair<int,std::vector<float>>;
    auto axis=[](int from,int to) {
        const double k=double(from)/to;std::vector<Weights> result;
        for(int i=0;i<to;++i) {
            const double a=i*k,b=a+k;const int first=int(a),last=std::min(from,std::max(first+1,int(std::ceil(b-1e-9))));
            std::vector<float> weights;float total=0;
            for(int j=first;j<last;++j){weights.push_back(float((std::min(b,double(j+1))-std::max(a,double(j)))/k));total+=weights.back();}
            for(auto &v:weights)v/=total;
            result.push_back({first,std::move(weights)});
        }
        return result;
    };
    const auto xs=axis(box.width,width),ys=axis(box.height,height);Image output(width,height);
    photocore::film_cpu::parallel_rows(size_t(height),size_t(box.width),[&](size_t y) {
        std::vector<Pixel> line(size_t(box.width),Pixel{0,0,0,0});const auto &[top,rows]=ys[y];
        for(size_t j=0;j<rows.size();++j) {
            const Pixel *in=image.pixels.data()+(size_t(box.y+top)+j)*image.width+box.x;
            for(int x=0;x<box.width;++x)add(line[x],convert(in[x]),rows[j]);
        }
        for(int x=0;x<width;++x){Pixel v{0,0,0,0};const auto &[left,columns]=xs[x];for(size_t i=0;i<columns.size();++i)add(v,line[left+i],columns[i]);output.pixels[y*width+x]=v;}
    });
    return output;
}

/// 縮小後的塗抹處；格內只要有一點塗抹就算。
inline Hole reduced(const Hole &hole,size_t stride,Box box,int width,int height) {
    Hole output(size_t(width)*height);
    for(int y=0;y<box.height;++y) {
        const size_t row=size_t(std::min(height-1,int((y+.5)*height/box.height)))*width;const uint8_t *in=hole.data()+size_t(box.y+y)*stride+box.x;
        for(int x=0;x<box.width;++x)if(in[x])output[row+std::min(width-1,int((x+.5)*width/box.width))]=1;
    }
    return output;
}

// MARK: 修補

/// 周圍的亮部上限；RAW 的高光超過 1，整體壓低後才能交給模型。極少數的反光點不計，避免畫面被壓得過暗。
inline float level(const Image &image,const Hole &hole,Box box) {
    const int step=std::max(1,int(std::sqrt(double(box.width)*box.height/40000)));std::vector<float> values;
    for(int y=box.y;y<box.max_y();y+=step)for(int x=box.x;x<box.max_x();x+=step) {
        const size_t i=size_t(y)*image.width+x;if(hole[i])continue;
        const auto &p=image.pixels[i];const float m=std::max(p.r,std::max(p.g,p.b));if(std::isfinite(m))values.push_back(m);
    }
    std::sort(values.begin(),values.end());
    return values.empty()?1:std::max(1.f,values[std::min(values.size()-1,values.size()*199/200)]);
}

/// 塗抹處每一點最相似的來源位置，與採用其細節的比例；沒有來源的位置為 −1。
struct Matches {std::vector<int32_t> places;std::vector<float> weights;};
inline Matches matches(const Image &image,const Hole &hole) {
    const int w=int(image.width),h=int(image.height),r=radius;
    if(w<=2*r+1 || h<=2*r+1)return {};
    // 來源那一塊必須完全在塗抹範圍之外。
    std::vector<int32_t> sums(size_t(w+1)*(h+1));
    for(int y=0;y<h;++y)for(int x=0;x<w;++x)
        sums[size_t(y+1)*(w+1)+x+1]=(hole[size_t(y)*w+x]?1:0)+sums[size_t(y)*(w+1)+x+1]+sums[size_t(y+1)*(w+1)+x]-sums[size_t(y)*(w+1)+x];
    std::vector<uint8_t> allowed(size_t(w)*h);std::vector<int32_t> sources;std::vector<int> targets;
    for(int y=r;y<h-r;++y)for(int x=r;x<w-r;++x) {
        const size_t a=size_t(y-r)*(w+1),b=size_t(y+r+1)*(w+1);
        if(sums[b+x+r+1]-sums[a+x+r+1]-sums[b+x-r]+sums[a+x-r]==0){allowed[size_t(y)*w+x]=1;sources.push_back(y*w+x);}
    }
    if(sources.size()<64)return {};
    for(int i=0;i<w*h;++i)if(hole[i])targets.push_back(i);
    std::vector<int32_t> found(size_t(w)*h,-1);std::vector<float> costs(size_t(w)*h,std::numeric_limits<float>::infinity());uint64_t seed=0x9E3779B97F4A7C15ull;
    auto random=[&](int limit){seed^=seed<<13;seed^=seed>>7;seed^=seed<<17;return int(seed%uint64_t(limit));};
    const Pixel *a=image.pixels.data();
    auto cost=[&](int p,int q,float limit) {
        const int px=p%w,py=p/w,qx=q%w,qy=q/w;float total=0;
        for(int j=-r;j<=r;++j) {
            const Pixel *line=a+size_t(std::clamp(py+j,0,h-1))*w,*other=a+size_t(qy+j)*w+qx;
            for(int i=-r;i<=r;++i) {
                const Pixel &m=line[std::clamp(px+i,0,w-1)],&n=other[i];const float x=m.r-n.r,y=m.g-n.g,z=m.b-n.b;
                total+=x*x+y*y+z*z;
            }
            if(total>=limit)return std::numeric_limits<float>::infinity();
        }
        return total;
    };
    auto attempt=[&](int p,int x,int y) {
        if(x<r || y<r || x>=w-r || y>=h-r || !allowed[size_t(y)*w+x] || found[p]==y*w+x)return;
        const float value=cost(p,y*w+x,costs[p]);
        if(value<costs[p]){costs[p]=value;found[p]=y*w+x;}
    };
    for(int p:targets){const int q=sources[size_t(random(int(sources.size())))];found[p]=q;costs[p]=cost(p,q,std::numeric_limits<float>::infinity());}
    for(int round=0;round<rounds;++round) {
        const int step=round%2==0?1:-1,count=int(targets.size());
        for(int index=step>0?0:count-1;index>=0 && index<count;index+=step) {
            const int p=targets[size_t(index)],x=p%w,y=p/w;
            if(x-step>=0 && x-step<w && found[p-step]>=0){const int q=found[p-step];attempt(p,q%w+step,q/w);}
            if(y-step>=0 && y-step<h && found[p-step*w]>=0){const int q=found[p-step*w];attempt(p,q%w,q/w+step);}
            for(int reach=std::max(w,h);reach>=1;reach/=2) {
                const int q=found[p],dx=random(2*reach+1)-reach,dy=random(2*reach+1)-reach;attempt(p,q%w+dx,q/w+dy);
            }
        }
    }
    const float count=float((2*r+1)*(2*r+1));
    for(int p:targets) {
        const int x=p%w,y=p/w;float sum[3]{},squares[3]{};
        for(int j=-r;j<=r;++j)for(int i=-r;i<=r;++i) {
            const Pixel &v=a[size_t(std::clamp(y+j,0,h-1))*w+std::clamp(x+i,0,w-1)];const float c[3]{v.r,v.g,v.b};
            for(int k=0;k<3;++k){sum[k]+=c[k];squares[k]+=c[k]*c[k];}
        }
        float spread=0;for(int k=0;k<3;++k)spread+=squares[k]/count-(sum[k]/count)*(sum[k]/count);
        const float allowance=tolerance+std::max(0.f,spread/3);
        costs[p]=allowance/(allowance+costs[p]/(count*3));
    }
    return {std::move(found),std::move(costs)};
}

inline void restore(Image &image,Hole &hole,const Window &window,const Image &small,const Image &repaired,const Hole &mask,float gain) {
    const int w=int(small.width),h=int(small.height);const Box f=window.frame,c=window.core;const size_t W=image.width;
    // 塗抹掉的內容不得混進周圍的平均。
    Image filled=small;
    for(size_t i=0;i<mask.size();++i)if(mask[i])filled.pixels[i]=repaired.pixels[i];
    const Image base=blurred(filled,softness);const Matches found=matches(base,mask);
    const double kx=double(f.width)/w,ky=double(f.height)/h;const float inverse=1/gain;
    // 只寫入塗抹處、只讀取塗抹處以外，各列可獨立處理。
    photocore::film_cpu::parallel_rows(size_t(c.height),size_t(c.width),[&](size_t j) {
        const int y=c.y+int(j);const double v=(y-f.y+.5)/ky;const int row=std::min(h-1,int(v));
        for(int x=c.x;x<c.max_x();++x) {
            if(!hole[size_t(y)*W+x])continue;
            const double u=(x-f.x+.5)/kx;const int column=std::min(w-1,int(u));
            Pixel value=sample(repaired,u,v);const size_t at=size_t(row)*w+column;
            if(!found.places.empty() && found.places[at]>=0) {
                const int match=found.places[at];
                const int sx=std::clamp(x-f.x+rounded((match%w-column)*kx),0,f.width-1),sy=std::clamp(y-f.y+rounded((match/w-row)*ky),0,f.height-1);
                const Pixel detail=weighted(encoded(image.pixels[size_t(sy+f.y)*W+sx+f.x],inverse),1,sample(base,(sx+.5)/kx,(sy+.5)/ky),-1);
                const float weight=found.weights[at];
                value=weighted(weighted(sample(base,u,v),1,detail,1),weight,value,1-weight);
            }
            image.pixels[size_t(y)*W+x]=decoded(value,gain);
        }
    });
    for(int y=c.y;y<c.max_y();++y)std::fill_n(hole.begin()+ptrdiff_t(size_t(y)*W+c.x),c.width,uint8_t(0));
}

/// 依序修補各範圍。image 為線性光，hole 為同尺寸的塗抹處；完成的部分直接寫回 image，並從 hole 移除。
/// predict 收到 sRGB 編碼的小圖與塗抹處，回傳同尺寸的修補結果。
inline void fill(Image &image,Hole &hole,const std::vector<Window> &windows,int model,const std::function<Image(const Image &,const Hole &)> &predict) {
    for(const auto &window:windows) {
        const Box f=window.frame;const double scale=std::min(1.,double(model)/std::max(f.width,f.height));
        const int w=std::max(1,rounded(f.width*scale)),h=std::max(1,rounded(f.height*scale));
        const float gain=level(image,hole,f),inverse=1/gain;
        // 縮小取整格平均；直接取樣會讓細紋變成假花紋，模型便照著假花紋修補。
        const Image small=reduced(image,f,w,h,[&](Pixel p){return encoded(p,inverse);});const Hole mask=reduced(hole,image.width,f,w,h);
        const Image repaired=predict(small,mask);
        if(int(repaired.width)!=w || int(repaired.height)!=h)throw std::invalid_argument("修復模型輸出尺寸不符");
        restore(image,hole,window,small,repaired,mask,gain);
    }
}

// MARK: 塗抹處與貼片

struct Point {double x,y;};
struct Stroke {double radius;std::vector<Point> points;};

/// 每段筆畫是兩端為半圓的長條，任一橫列都只交於一段；逐列填滿，不隨半徑平方增加計算量。
inline Hole painted(const std::vector<Stroke> &strokes,double x0,double y0,double scale,int width,int height,double grow) {
    Hole output(size_t(width)*height);
    for(const auto &stroke:strokes) {
        const double r=std::max(1.,stroke.radius*scale)+grow+.5;
        for(size_t i=0;i<stroke.points.size();++i) {
            if(i==0 && stroke.points.size()>1)continue;
            const Point &p=stroke.points[i?i-1:0],&q=stroke.points[i];
            const Point a{(p.x-x0)*scale-.5,(p.y-y0)*scale-.5},b{(q.x-x0)*scale-.5,(q.y-y0)*scale-.5};
            const double dx=b.x-a.x,dy=b.y-a.y,length=std::hypot(dx,dy);
            const int top=std::max(0,int(std::ceil(std::min(a.y,b.y)-r))),bottom=std::min(height-1,int(std::floor(std::max(a.y,b.y)+r)));
            for(int y=top;y<=bottom;++y) {
                double left=std::numeric_limits<double>::infinity(),right=-left;
                auto include=[&](double from,double to){left=std::min(left,from);right=std::max(right,to);};
                for(const Point &c:{a,b}){const double d=r*r-(y-c.y)*(y-c.y);if(d>=0)include(c.x-std::sqrt(d),c.x+std::sqrt(d));}
                if(length>0) {
                    const double nx=-dy/length*r,ny=dx/length*r;
                    const Point corners[4]{{a.x+nx,a.y+ny},{b.x+nx,b.y+ny},{b.x-nx,b.y-ny},{a.x-nx,a.y-ny}};
                    for(int k=0;k<4;++k) {
                        const Point &m=corners[k],&n=corners[(k+1)%4];
                        if((m.y<=y && n.y>=y) || (n.y<=y && m.y>=y)) {
                            if(m.y==n.y)include(std::min(m.x,n.x),std::max(m.x,n.x));
                            else {const double x=m.x+(n.x-m.x)*(y-m.y)/(n.y-m.y);include(x,x);}
                        }
                    }
                }
                const int from=std::max(0,int(std::ceil(std::max(left,-1.)))),to=std::min(width-1,int(std::floor(std::min(right,double(width)))));
                if(from<=to)std::fill_n(output.begin()+ptrdiff_t(size_t(y)*width+from),to-from+1,uint8_t(1));
            }
        }
    }
    return output;
}

inline Hole widened(const Hole &mask,int w,int h,int reach) {
    auto pass=[&](const Hole &input,int count,int length,size_t line,size_t step) {
        Hole output=input;
        for(int i=0;i<count;++i) {
            int last=-reach-1;
            for(int j=0;j<length;++j){const size_t k=i*line+j*step;if(input[k])last=j;else if(j-last<=reach)output[k]=1;}
            last=length+reach+1;
            for(int j=length-1;j>=0;--j){const size_t k=i*line+j*step;if(input[k])last=j;else if(last-j<=reach)output[k]=1;}
        }
        return output;
    };
    return pass(pass(mask,h,w,size_t(w),1),w,h,1,size_t(w));
}

struct Result {
    /// 照片中的位置；以寬高為 1，y 由下往上。
    double x,y,width,height,gain;
    Image image,mask;
};

/// strokes 以照片的像素為單位。
inline Result repaired(const Image &source,const std::vector<Stroke> &strokes,int model,int maximum_windows,double maximum_area,const std::function<Image(const Image &,const Hole &)> &predict) {
    double x0=double(source.width),y0=double(source.height),x1=0,y1=0;
    for(const auto &stroke:strokes)for(const auto &p:stroke.points) {
        x0=std::min(x0,p.x-stroke.radius);y0=std::min(y0,p.y-stroke.radius);x1=std::max(x1,p.x+stroke.radius);y1=std::max(y1,p.y+stroke.radius);
    }
    x0=std::max(0.,x0);y0=std::max(0.,y0);x1=std::min(double(source.width),x1);y1=std::min(double(source.height),y1);
    if(x1<=x0 || y1<=y0)throw std::invalid_argument("修復區域不符");
    // 先以小圖量出塗抹處的寬度與位置，決定要分成幾段。
    const double probe_scale=std::min(1.,384/std::max(x1-x0,y1-y0));
    const int probe_width=std::max(1,int(std::ceil((x1-x0)*probe_scale))),probe_height=std::max(1,int(std::ceil((y1-y0)*probe_scale)));
    const Hole probe=painted(strokes,x0,y0,probe_scale,probe_width,probe_height,0);
    const double wide=thickness(probe,probe_width,probe_height)/probe_scale;
    // 工作影像保留原尺寸；範圍極大時才縮小，避免佔用過多記憶體與紀錄空間。
    double working=1;std::vector<Window> parts;Box frame,box;
    for(int attempt=0;attempt<4;++attempt) {
        const int width=std::max(1,rounded(source.width*working)),height=std::max(1,rounded(source.height*working));
        const int left=std::max(0,int(std::floor(x0*working))),top=std::max(0,int(std::floor(y0*working)));
        box={left,top,std::max(1,std::min(width,int(std::ceil(x1*working)))-left),std::max(1,std::min(height,int(std::ceil(y1*working)))-top)};
        parts=windows({probe,probe_width,probe_height,box,probe_scale/working},wide*working,width,height,model,maximum_windows);
        int fx=width,fy=height,gx=0,gy=0;
        for(const auto &w:parts){fx=std::min(fx,w.frame.x);fy=std::min(fy,w.frame.y);gx=std::max(gx,w.frame.max_x());gy=std::max(gy,w.frame.max_y());}
        frame={fx,fy,gx-fx,gy-fy};
        const double excess=double(frame.width)*frame.height/maximum_area;
        if(excess<=1)break;
        working*=std::sqrt(1/excess)*.99;
    }
    for(auto &w:parts){w.frame.x-=frame.x;w.frame.y-=frame.y;w.core.x-=frame.x;w.core.y-=frame.y;}
    box.x-=frame.x;box.y-=frame.y;
    // 來源在工作影像中的範圍；縮小時先平均。
    const int sx=std::clamp(int(frame.x/working),0,int(source.width)-1),sy=std::clamp(int(frame.y/working),0,int(source.height)-1);
    const Box area{sx,sy,std::clamp(rounded(frame.width/working),1,int(source.width)-sx),std::clamp(rounded(frame.height/working),1,int(source.height)-sy)};
    Image image=reduced(source,area,frame.width,frame.height,[](Pixel p){return p.a>0 && p.a!=1?Pixel{p.r/p.a,p.g/p.a,p.b/p.a,1}:p;});
    const double ox=frame.x/working,oy=frame.y/working;
    Hole hole=painted(strokes,ox,oy,working,frame.width,frame.height,0);
    fill(image,hole,parts,model,predict);
    // 只保存塗抹處與羽化所需的範圍。塗抹範圍外的貼片就是原片，遮罩向外多留一些，交界便不會殘留塗抹掉的東西。
    double soft=1;for(const auto &w:parts)soft=std::max(soft,double(std::max(w.frame.width,w.frame.height))/model);
    const int reach=int(std::ceil(soft*4)),left=std::max(0,box.x-reach),top=std::max(0,box.y-reach);
    const Box region{left,top,std::min(frame.width,box.max_x()+reach)-left,std::min(frame.height,box.max_y()+reach)-top};
    const double px=ox+region.x/working,py=oy+region.y/working;const size_t count=size_t(region.width)*region.height;
    const Hole sharp=painted(strokes,px,py,working,region.width,region.height,soft*1.5);
    // 多留兩個 JPEG 區塊，填入的顏色才不會滲進看得到的地方。
    const Hole kept=widened(painted(strokes,px,py,working,region.width,region.height,soft*4),region.width,region.height,32);
    Result result{px/source.width,1-(py+region.height/working)/source.height,region.width/working/source.width,region.height/working/source.height,1,
        Image(region.width,region.height),Image(region.width,region.height)};
    float peak=1;double sum[3]{};size_t used=0;
    auto at=[&](size_t i)->const Pixel &{return image.pixels[(size_t(region.y)+i/region.width)*image.width+region.x+i%region.width];};
    for(size_t i=0;i<count;++i)if(kept[i]){const auto &p=at(i);const float m=std::max(p.r,std::max(p.g,p.b));if(std::isfinite(m))peak=std::max(peak,m);}
    for(size_t i=0;i<count;++i) {
        result.mask.pixels[i]=sharp[i]?Pixel{1,1,1,1}:Pixel{0,0,0,1};if(!kept[i])continue;
        const Pixel p=encoded(at(i),1/peak);sum[0]+=p.r;sum[1]+=p.g;sum[2]+=p.b;++used;result.image.pixels[i]=decoded(p,1);
    }
    const Pixel average=used?decoded({float(sum[0]/used),float(sum[1]/used),float(sum[2]/used),1},1):Pixel{0,0,0,1};
    for(size_t i=0;i<count;++i)if(!kept[i])result.image.pixels[i]=average;
    result.mask=photocore::film_cpu::gaussian(std::move(result.mask),.8*soft,true);result.gain=peak;
    return result;
}

/// 貼片保留原尺寸；畫面較小時先平均再取樣，否則細節會變成閃爍的雜點。
inline Image fitted(Image image,double target_width,double target_height) {
    const int width=std::max(1,std::min(int(image.width),rounded(target_width))),height=std::max(1,std::min(int(image.height),rounded(target_height)));
    if(image.width<=size_t(width*1.25) && image.height<=size_t(height*1.25))return image;
    return reduced(image,{0,0,int(image.width),int(image.height)},width,height,[](Pixel p){return p;});
}
}
