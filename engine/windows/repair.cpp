#include "repair.hpp"
#include "repair_detail.hpp"
#include <array>
#include <cmath>
#include <sstream>
namespace filmdevelop {
using namespace photocore;
using namespace photocore::film_cpu;
namespace {
constexpr int edge=512;
constexpr size_t area=size_t(edge)*edge;
/// 處理器執行一次模型需要數秒，分段數較 macOS 少；每段較大時由細節補回清晰度。
constexpr int maximum_windows=8;
/// 工作影像的像素上限（約 256 MB）。
constexpr double maximum_area=16e6;

/// 以模型修補一張小圖。小圖置中，四周以邊緣延伸補滿畫布。
Image predict(const Image &small,const repair::Hole &hole,const std::filesystem::path &directory,NeuralRuntime &runtime) {
    const int w=int(small.width),h=int(small.height),left=(edge-w)/2,top=(edge-h)/2;
    Tensor photo{"image",{1,3,edge,edge},std::vector<float>(area*3)},paint{"mask",{1,1,edge,edge},std::vector<float>(area)};
    for(int y=0;y<edge;++y)for(int x=0;x<edge;++x) {
        const int row=y-top,column=x-left;const size_t i=size_t(y)*edge+x;
        const auto &p=small.pixels[size_t(std::clamp(row,0,h-1))*w+std::clamp(column,0,w-1)];
        const float rgb[3]{p.r,p.g,p.b};for(int c=0;c<3;++c)photo.values[c*area+i]=std::round(std::clamp(rgb[c],0.f,1.f)*255)/255;
        if(row>=0 && column>=0 && row<h && column<w && hole[size_t(row)*w+column])paint.values[i]=1;
    }
    auto output=runtime.run(directory/L"lama_fp32.onnx",{photo,paint});
    if(output.size()!=1 || output[0].shape!=std::vector<int64_t>{1,3,edge,edge})throw Failure("invalidModel","修復模型輸出尺寸不符");
    Image result(small.width,small.height);
    for(int y=0;y<h;++y)for(int x=0;x<w;++x) {
        const size_t i=size_t(y+top)*edge+x+left;float rgb[3];
        for(int c=0;c<3;++c){rgb[c]=output[0].values[c*area+i]/255;if(!std::isfinite(rgb[c]))throw Failure("invalidModel","修復模型輸出含非有限數值");rgb[c]=std::clamp(rgb[c],0.f,1.f);}
        result.pixels[size_t(y)*w+x]={rgb[0],rgb[1],rgb[2],1};
    }
    return result;
}
}
Json repair_photo(const Image &source,const Json &strokes,const std::filesystem::path &directory,NeuralRuntime &runtime,Codec &codec) {
    if(!strokes.is_array() || strokes.empty() || strokes.size()>128)throw Failure("invalidMask","請先在照片上塗抹要修復的區域。");
    size_t count=0;std::vector<repair::Stroke> lines;
    for(const auto &stroke:strokes) {
        double radius=stroke.at("radius").get<double>();const auto &points=stroke.at("points");
        if(!std::isfinite(radius) || radius<=0 || radius>.5 || !points.is_array() || points.empty())throw Failure("invalidMask","修復筆刷資料不符");
        count+=points.size();if(count>20000)throw Failure("invalidMask","修復筆刷資料過大");
        repair::Stroke line{radius*source.width,{}};
        for(const auto &point:points) {
            double x=point.at("x").get<double>(),y=point.at("y").get<double>();
            if(!std::isfinite(x)||!std::isfinite(y)||x<0||x>1||y<0||y>1)throw Failure("invalidMask","修復座標不符");
            line.points.push_back({x*source.width,y*source.height});
        }
        lines.push_back(std::move(line));
    }
    auto result=repair::repaired(source,lines,edge,maximum_windows,maximum_area,[&](const Image &small,const repair::Hole &hole){return predict(small,hole,directory,runtime);});
    // 貼片遮罩讀取時不做 ICC 轉換，將覆蓋率直接保存為 8 bit 樣本。
    update_pixels(result.mask,[](Pixel &p,size_t){const float v=repair::decoded(p.r,1);p={v,v,v,1};});
    GUID uuid{};checked(CoCreateGuid(&uuid),"無法建立修復紀錄識別");wchar_t text[40]{};StringFromGUID2(uuid,text,40);std::wstring identity(text);identity=identity.substr(1,identity.size()-2);
    // 貼片隨照片的編輯紀錄保存，每次預覽都會傳給引擎；帶顆粒的 PNG 是 JPEG 的數倍大。
    return {{"id",utf8(identity)},{"x",result.x},{"y",result.y},{"width",result.width},{"height",result.height},
        {"linearGain",result.gain},{"imageData",base64(codec.encode(result.image,"jpeg",8,.95))},{"maskData",base64(codec.encode(result.mask,"png",8,1))}};
}
}
