// 同一份測例分別編譯至修改前後的 C++ CPU 來源；輸出每例像素摘要，由外層逐位元比對。
// 只使用兩份來源都有的正式入口，不在此複製任何影像演算法。
#include "render_pipeline.hpp"
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <fstream>
#include <iostream>
#include <new>
#include <set>
using namespace photocore;
using Json=nlohmann::json;
// 片種調色後來多了效果參數；兩份來源各用自己的簽章。
template<class P> auto filmCharacter(Image image,const film_cpu::Effects &effects,const P &profile,int)
    -> decltype(film_cpu::character(std::move(image),effects,profile)) {return film_cpu::character(std::move(image),effects,profile);}
template<class P> Image filmCharacter(Image image,const film_cpu::Effects &,const P &profile,long) {return film_cpu::character(std::move(image),profile);}
// 以全域配置器記錄同時存活的位元組數；與負載及作業系統的分頁回收無關，每次結果相同。
// 消毒器有自己的配置器，因此只在量測版本啟用。
#ifdef FILMDEVELOP_TRACK_MEMORY
namespace {
std::atomic<long long> liveBytes{0},peakBytes{0},allocatedBytes{0};
constexpr std::size_t memoryHeader=alignof(std::max_align_t)<16?16:alignof(std::max_align_t);
void *trackedAllocate(std::size_t size) {
    void *block=std::malloc(size+memoryHeader);if(!block)throw std::bad_alloc();
    std::memcpy(block,&size,sizeof(size));const long long live=liveBytes.fetch_add((long long)size)+(long long)size;allocatedBytes.fetch_add((long long)size);
    long long peak=peakBytes.load();while(live>peak && !peakBytes.compare_exchange_weak(peak,live)){}
    return static_cast<char *>(block)+memoryHeader;
}
void trackedRelease(void *pointer) noexcept {
    if(!pointer)return;
    void *block=static_cast<char *>(pointer)-memoryHeader;std::size_t size;std::memcpy(&size,block,sizeof(size));liveBytes.fetch_sub((long long)size);std::free(block);
}
}
void *operator new(std::size_t size){return trackedAllocate(size);}
void *operator new[](std::size_t size){return trackedAllocate(size);}
void operator delete(void *pointer) noexcept {trackedRelease(pointer);}
void operator delete[](void *pointer) noexcept {trackedRelease(pointer);}
void operator delete(void *pointer,std::size_t) noexcept {trackedRelease(pointer);}
void operator delete[](void *pointer,std::size_t) noexcept {trackedRelease(pointer);}
#endif
namespace {
// 128-bit FNV-1a 的兩個獨立 64-bit 分支；尺寸也納入摘要。
std::string digest(const Image &image) {
    uint64_t a=1469598103934665603ULL,b=0x9ae16a3b2f90404fULL;
    auto add=[&](const void *data,size_t count) {
        const auto *p=static_cast<const unsigned char *>(data);
        for(size_t i=0;i<count;++i){a=(a^p[i])*1099511628211ULL;b=(b+p[i])*0x100000001b3ULL;b^=b>>29;}
    };
    const uint64_t size[]{image.width,image.height};add(size,sizeof(size));add(image.pixels.data(),image.pixels.size()*sizeof(Pixel));
    char text[33];std::snprintf(text,sizeof(text),"%016llx%016llx",(unsigned long long)a,(unsigned long long)b);return text;
}
struct Random {
    uint32_t state;
    float next() {state=state*1664525U+1013904223U;return float((state>>8)&0xffff)/65535.f;}
};
// 平滑場景加雜訊、膚色區、HDR 亮點與暗部；edges 另加入透明、負值與次正規值。
Image fixture(size_t width,size_t height,bool edges,uint32_t seed=0x71342) {
    Image result(width,height);Random random{seed};
    for(size_t y=0;y<height;++y)for(size_t x=0;x<width;++x) {
        const float u=(x+.5f)/width,v=(y+.5f)/height,n=random.next()-.5f;
        float r=.02f+.9f*u*u+.03f*n,g=.02f+.7f*v*u+.12f*(1-u)+.03f*n,b=.03f+.8f*(1-v)*(1-u)+.03f*(random.next()-.5f),a=1;
        const float dx=u-.35f,dy=v-.45f;
        if(dx*dx+dy*dy<.03f){r=.55f+.12f*n;g=.36f+.10f*n;b=.25f+.08f*n;}
        if(u>.8f && v<.2f){r*=6;g*=5;b*=4.5f;}
        if(v>.92f){r*=.01f;g*=.012f;b*=.015f;}
        if(edges) {
            const uint32_t pick=(random.state>>5)%97;
            if(pick==0){r=g=b=a=0;}
            else if(pick==1){r=-.05f;g=.02f;b=-.01f;}
            else if(pick==2){a=.37f;r*=a;g*=a;b*=a;}
            else if(pick==3){r=g=b=.18f;}
            else if(pick==4){r=0;g=-0.f;b=std::numeric_limits<float>::denorm_min();}
            else if(pick==5){a=1e-6f;r*=a;g*=a;b*=a;}
        }
        result.pixels[y*width+x]={r,g,b,a};
    }
    return result;
}
Image coverage(size_t width,size_t height,uint32_t seed) {
    Image result(width,height);Random random{seed};
    for(size_t y=0;y<height;++y)for(size_t x=0;x<width;++x) {
        const double u=(x+.5)/width-.38,v=(y+.5)/height-.5,d=std::sqrt(u*u+v*v);
        const float value=float(std::clamp((.34-d)*9+.03*(random.next()-.5),0.,1.));result.pixels[y*width+x]={value,value,value,1};
    }
    return result;
}
Json liquify_mesh(size_t w,size_t h,bool dense) {
    const size_t spacing=4,columns=(w-2)/spacing+2,rows=(h-2)/spacing+2;Json dx=Json::array(),dy=Json::array();
    for(size_t y=0;y<rows;++y)for(size_t x=0;x<columns;++x) {
        const double u=double(std::min(x*spacing,w-1))/(w-1),v=double(std::min(y*spacing,h-1))/(h-1);
        const bool edge=!x||!y||x==columns-1||y==rows-1;
        const double falloff=dense?u*(1-u)*v*(1-v)*16:std::max(0.,1-((u-.4)*(u-.4)+(v-.5)*(v-.5))/.02);
        dx.push_back(edge?0.:float(.012*falloff));dy.push_back(edge?0.:float(-.009*falloff));
    }
    return {{"version",1},{"referenceWidth",w},{"referenceHeight",h},{"spacing",spacing},{"columns",columns},{"rows",rows},{"dx",dx},{"dy",dy}};
}
}
int main(int argc,char **argv) {try {
    if(argc<4)throw std::runtime_error("需要底片資料、catalog.json、模式 verify|bench，可加篩選字串");
    film_cpu::Database data(argv[1]);Json file;std::ifstream(argv[2])>>file;const bool bench=std::string(argv[3])=="bench";
    const std::string filter=argc>4?argv[4]:"";
    Json catalog,mono,neutral;std::vector<std::string> ids;
    for(const auto &style:file.at("styles")) {
        const std::string id=style.at("id");ids.push_back(id);catalog[id]=style.at("adjustment");mono[id]=style.at("isMonochrome");
        if(id=="original")neutral=style.at("adjustment");
    }
    Json report=Json::array();
    struct Extra {bool preview=true;bool subject=false,depth=false;int patches=0;std::optional<Json> liquify;std::optional<filmdevelop::contract::RenderPolicy> policy;};
    auto run=[&](const std::string &name,const Image &input,const std::string &style,const Json &patch,const Extra &extra) {
        if(!filter.empty() && name.find(filter)==std::string::npos)return;
        filmdevelop::contract::RenderJob job;job.preview=extra.preview;job.previewMaxPixel=2048;job.recipe.style=style;job.recipe.adjustment=catalog.at(style);
        // 空的 {} 會成為 null，而 merge_patch(null) 會清掉整份配方。
        if(!patch.is_null())job.recipe.adjustment.merge_patch(patch);
        job.recipe.liquify=extra.liquify;job.policy=extra.policy;
        std::vector<filmdevelop::RepairPatch> patches;
        for(int i=0;i<extra.patches;++i)patches.push_back({.2+.25*i,.3,.21,.24,i?1.3:.9,fixture(61,47,false,91+i),coverage(53,59,17+i)});
        std::optional<Image> subject,depth;
        if(extra.subject)subject=coverage(200,150,5);
        if(extra.depth)depth=fixture(160,120,false,77);
        Json item={{"case",name},{"width",input.width},{"height",input.height}};std::vector<double> samples,processor;
        try {
            const bool large=input.pixels.size()>8000000;
            const int repeats=bench?(large?2:4):1,warm=bench&&!large?1:0;
            for(int i=0;i<repeats;++i) {
#ifdef FILMDEVELOP_TRACK_MEMORY
                // 來源影像由呼叫端持有，不計入；差值就是處理一張照片額外需要的峰值。
                const long long before=liveBytes.load(),allocated=allocatedBytes.load();peakBytes=before;
#endif
                const auto start=std::chrono::steady_clock::now();const auto clock=std::clock();
                const auto output=filmdevelop::render_style(input,input,job,neutral,mono,data,{},patches,subject?&*subject:nullptr,depth?&*depth:nullptr);
                const double ms=std::chrono::duration<double,std::milli>(std::chrono::steady_clock::now()-start).count();
#ifdef FILMDEVELOP_TRACK_MEMORY
                if(bench){item["peakBytes"]=peakBytes.load()-before;item["allocatedBytes"]=allocatedBytes.load()-allocated;}
#endif
                if(i>=warm){samples.push_back(ms);processor.push_back(1000.*double(std::clock()-clock)/CLOCKS_PER_SEC);}
                if(i+1==repeats){item["outputWidth"]=output.width;item["outputHeight"]=output.height;item["digest"]=digest(output);}
            }
        } catch(const std::exception &e) {item["error"]=e.what();}
        if(bench && !samples.empty()){item["samples"]=samples;item["processorSamples"]=processor;std::sort(samples.begin(),samples.end());item["milliseconds"]=samples[samples.size()/2];}
        report.push_back(std::move(item));
    };
    const Json optics={{"filmEffects",{{"emulsion_mtf",60},{"bloom_amount",45},{"halation_amount",50}}}};
    const Json grain={{"grain",45},{"shadowGrain",60}};
    const Json grainRich={{"grain",70},{"highlightGrain",30},{"filmEffects",{{"grain_clumping",55},{"grain_chroma",70},{"grain_distribution",60},{"grain_size",1.8}}}};
    const Json develop={{"filmEffects",{{"development_amount",55},{"development_time",60},{"development_diffusion",.4}}}};
    const Json chemistry={{"filmEffects",{{"developer_chemistry",{{"contrast",1.2},{"speedEV",.4},{"compensation",40},{"grain",50},{"acutance",60},{"red",6},{"blue",-5}}}}}};
    const Json zones={{"sourceToneZones",{{"shadows",{{"base_tone",25},{"tint",-20},{"contrast",30},{"shadows",40},{"softness",35},{"fade",30}}},
        {"midtones",{{"base_tone",-15},{"contrast",-20},{"highlights",20}}},{"highlights",{{"tint",15},{"highlights",60},{"softness",20},{"fade",15}}}}}};
    const Json tone={{"contrast",35},{"brightness",62},{"shadowIntensity",60},{"midtoneIntensity",35},{"highlightIntensity",50},{"shadowWarmth",-30},{"highlightWarmth",40}};
    const Json color={{"exposure",20},{"highlightExposure",-30},{"midtoneExposure",12},{"shadowExposure",35},{"whiteBalanceWarmth",25},{"whiteBalanceTint",-15},{"vibrance",40},{"saturation",-20}};
    const Json hdr={{"hdrAmount",90},{"hdrToneCurve",{{"black",2},{"shadows",30},{"midtones",55},{"highlights",80},{"white",95},{"detail",30}}}};
    const Json lens={{"devignette",60},{"vignette",45}};
    const Json skin={{"skinWhitening",70},{"skinSmoothing",80},{"skinWarmth",-40},{"denoise",60}};
    const Json calibration={{"colorCalibration",{{"rows",{{1.05,-.03,.01,.02,-.01,.0},{-.02,1.02,.0,.01,.01,-.02},{.01,-.04,1.06,.0,.02,-.03}}},{"stage","input"}}}};
    Json calibrationOutput=calibration;calibrationOutput["colorCalibration"]["stage"]="output";
    auto combined=[](std::initializer_list<Json> parts){Json value=Json::object();for(const auto &p:parts)value.merge_patch(p);return value;};
    const Json light=combined({{{"filmEffects",{{"emulsion_mtf",60},{"bloom_amount",45}}}},develop,chemistry,zones,tone,color,hdr,lens,skin,calibration,{{"intensity",80}}});
    // 顆粒場長邊固定為 2000–3000，與輸入尺寸無關；完整顆粒只在代表案例執行。
    const Json everything=combined({light,optics,grainRich});
    const std::vector<std::pair<std::string,Json>> recipes{{"default",Json::object()},{"optics",optics},{"grain",grain},{"grainRich",grainRich},{"develop",develop},{"chemistry",chemistry},
        {"zones",zones},{"tone",tone},{"color",color},{"hdr",hdr},{"lens",lens},{"skin",skin},{"calibration",calibration},{"calibrationOutput",calibrationOutput},{"everything",everything}};
    const std::vector<std::string> representatives{"original","autoDetection","filmPortra400","filmVelvia50","filmHP5","fujiClassicChrome","japaneseBWStandard","gr3-negative"};
    const Extra masked{true,true,true,0,{},{}};
    if(bench) {
        const auto preview=fixture(1536,1024,false);
        for(const auto &[name,recipe]:recipes)run("filmPortra400/"+name,preview,"filmPortra400",recipe,{});
        run("japaneseColor1/default",preview,"japaneseColor1",{},{});run("fujiClassicChrome/default",preview,"fujiClassicChrome",{},{});
        run("filmHP5/default",preview,"filmHP5",{},{});
        run("original/rotation",preview,"original",{{"cropAspectRatio","threeTwo"},{"cropRotation",7.5},{"cropScale",90}},{});
        run("original/frame",preview,"original",{{"frameEnabled",true},{"frameStyle","whitePaperWide"},{"dateEnabled",true}},{});
        run("filmPortra400/backgroundBlur",preview,"filmPortra400",{{"backgroundBlur",70}},masked);
        const auto camera=fixture(6000,4000,false);const Extra exporting{false,false,false,0,{},{}};
        run("filmPortra400/export24MP",camera,"filmPortra400",combined({grain,optics}),exporting);
        run("original/export24MP",camera,"original",{},exporting);run("fujiClassicChrome/export24MP",camera,"fujiClassicChrome",{},exporting);
        run("filmPortra400/export24MP-everything",camera,"filmPortra400",everything,{false,true,true,2,{},{}});
    } else {
        const auto opaque=fixture(337,251,false),edges=fixture(337,251,true);
        for(const auto &id:ids) {
            run("style/"+id,opaque,id,{},{});run("style-edges/"+id,edges,id,{{"intensity",90}},{});run("style-low/"+id,opaque,id,{{"intensity",12}},{});
            run("style-all/"+id,opaque,id,light,masked);
        }
        const std::set<std::string> heavy{"optics","grain","grainRich","everything"};
        for(const auto &id:representatives)for(const auto &[name,recipe]:recipes) {
            const bool field=heavy.count(name)>0;
            if(field && id!="filmPortra400" && id!="filmHP5")continue;
            if(!field || name!="grain")run("recipe-edges/"+id+"/"+name,edges,id,recipe,masked);
            if(!field || name=="grain")run("recipe/"+id+"/"+name,opaque,id,recipe,{});
        }
        for(const auto &size:std::vector<std::pair<size_t,size_t>>{{1,1},{1,57},{57,1},{2,3},{3,2},{16,9},{33,1100},{1100,33},{800,533}})
            for(const std::string id:{"filmPortra400","original","fujiClassicChrome"}) {
                const auto name=std::to_string(size.first)+"x"+std::to_string(size.second);
                run("size/"+name+"/"+id,fixture(size.first,size.second,true,size.first*31+7),id,light,masked);
                run("size-frame/"+name+"/"+id,fixture(size.first,size.second,true,size.first*17+3),id,{{"frameEnabled",true},{"frameStyle","cleanInset"}},{});
            }
        for(const char *source:{"film","paper"})for(const char *scanner:{"off","neutral"})for(const char *light:{"reference","tungsten"})for(const char *id:{"filmPortra400","filmVelvia50","filmHP5","filmVision500T"})
            run(std::string("scan/")+source+"/"+scanner+"/"+light+"/"+id,opaque,id,{{"filmEffects",{{"scanner_source",source},{"scanner_profile",scanner},{"print_illuminant",data.lights.count(light)?light:"reference"},{"scan_flare",40},{"paper_scatter",35},{"paper_profile","warmFiber"},{"coupler_amount",50},{"layer_response",40},{"silver_retention",20},{"print_exposure",.4},{"print_exposure_shadows",.8}}}},{});
        for(const auto &size:std::vector<std::pair<size_t,size_t>>{{1,1},{57,1},{16,9},{33,1100}})
            run("size-grain/"+std::to_string(size.first)+"x"+std::to_string(size.second),fixture(size.first,size.second,true,size.first*31+7),"filmPortra400",{{"grain",80},{"filmEffects",{{"grain_size",4},{"grain_distribution",50},{"halation_amount",70},{"halation_threshold",10}}}},{});
        const std::vector<std::array<double,4>> fields{{8,4,0,1},{8,.5,100,1},{36,1,0,0},{36,4,100,1},{36,.5,0,1},{120,4,100,0},{120,.5,100,1},{120,1,0,1}};
        for(const auto &[sizeMM,grainSize,distribution,previewing]:fields) {
            const bool preview=previewing>0;
            Extra e;e.preview=preview;
            run("emulsion/"+std::to_string(int(sizeMM))+"/"+std::to_string(grainSize)+"/"+std::to_string(int(distribution))+(preview?"/preview":"/full"),edges,"filmPortra400",
                {{"grain",80},{"filmEffects",{{"film_width_mm",sizeMM},{"grain_size",grainSize},{"grain_distribution",distribution},{"grain_clumping",100-distribution},{"grain_chroma",distribution},{"halation_amount",80},{"halation_threshold",20}}}},e);
        }
        for(const char *style:{"whitePaperThin","whitePaperWide","whitePaperPolaroid","blackLine","filmStrip","cleanInset","film35"})for(const char *date:{"numeric","slash","compact","japanese","dateBack"})
            run(std::string("frame/")+style+"/"+date,opaque,"original",{{"frameEnabled",true},{"frameStyle",style},{"dateEnabled",true},{"dateStyle",date}},{});
        run("frame/date-only",opaque,"original",{{"dateEnabled",true}},{});
        for(const char *aspect:{"original","threeTwo","oneOne","fourThree","sixteenNine","free"})for(double rotation:{0.,-12.5,45.}) {
            const Json crop={{"cropAspectRatio",aspect},{"cropRotation",rotation},{"cropScale",83},{"cropWidth",71},{"cropHeight",64},{"cropHorizontalPosition",30},{"cropVerticalPosition",-45}};
            const std::string name=std::string(aspect)+"/"+std::to_string(int(rotation));
            run("crop/"+name,edges,"original",crop,{});run("crop-patch/"+name,opaque,"filmPortra400",crop,{true,true,true,3,{},{}});
        }
        for(bool dense:{false,true}) {
            const auto mesh=liquify_mesh(337,251,dense);
            run(std::string("liquify/")+(dense?"dense":"sparse"),edges,"original",{},{true,true,true,2,mesh,{}});
            run(std::string("liquify-crop/")+(dense?"dense":"sparse"),opaque,"filmPortra400",{{"cropAspectRatio","oneOne"},{"cropRotation",9}},{true,true,true,2,mesh,{}});
        }
        for(double blur:{1.,35.,100.}){run("blur/"+std::to_string(int(blur)),opaque,"original",{{"backgroundBlur",blur}},masked);run("blur-nodepth/"+std::to_string(int(blur)),edges,"original",{{"backgroundBlur",blur}},{true,true,false,0,{},{}});}
        // 貼片與日期戳記的範圍小於整張影像；以大尺寸確保各自的分列平行路徑確實執行。
        for(bool transparent:{false,true}) {
            const auto wide=fixture(1701,1103,transparent,transparent?41:43);const std::string suffix=transparent?"/edges":"";
            run("large/patches"+suffix,wide,"original",{},{false,true,true,3,{},{}});
            run("large/patches-crop"+suffix,wide,"filmPortra400",{{"cropAspectRatio","fourThree"},{"cropRotation",-21.5},{"cropScale",77}},{false,true,true,3,{},{}});
            run("large/liquify"+suffix,wide,"original",{},{false,true,true,2,liquify_mesh(567,368,true),{}});
            run("large/blur"+suffix,wide,"original",{{"backgroundBlur",80}},{false,true,true,0,{},{}});
            for(const char *style:{"whitePaperPolaroid","filmStrip","cleanInset","film35"})run(std::string("large/frame/")+style+suffix,wide,"original",{{"frameEnabled",true},{"frameStyle",style},{"dateEnabled",true},{"dateStyle","japanese"}},{});
            for(const char *id:{"original","filmPortra400","filmVelvia50","filmHP5","fujiClassicChrome","gr3-negative"})run(std::string("large/light/")+id+suffix,wide,id,light,{false,true,true,2,{},{}});
        }
        filmdevelop::contract::RenderPolicy policy{};policy.highlightProtection=true;policy.modernExposure=true;policy.hdr=true;
        run("policy/modern",edges,"filmPortra400",combined({color,hdr,{{"filmEffects",{{"print_exposure",1.2}}}}}),{false,false,false,0,{},policy});
        policy.highlightProtection=policy.modernExposure=policy.hdr=false;
        run("policy/off",edges,"filmPortra400",combined({color,hdr,{{"filmEffects",{{"print_exposure",1.2}}}}}),{false,false,false,0,{},policy});
        // 無效參數必須維持相同拒絕訊息，不能因工作者執行緒而改變例外。
        run("invalid/calibration",opaque,"original",{{"colorCalibration",{{"rows",{{99,0,0,0,0,0},{0,1,0,0,0,0},{0,0,1,0,0,0}}},{"stage","input"}}}},{});
        run("invalid/zones",opaque,"original",{{"sourceToneZones","x"}},{});run("invalid/style",opaque,"original",{{"cropAspectRatio","x"}},{});
        run("invalid/paper",opaque,"filmPortra400",{{"filmEffects",{{"scanner_source","paper"},{"paper_profile","x"}}}},{});
        // 直接呼叫公開的階段函式，涵蓋管線固定參數不會走到的分支。
        auto direct=[&](const std::string &name,auto calculate){if(filter.empty()||name.find(filter)!=std::string::npos)report.push_back({{"case",name},{"digest",digest(calculate())}});};
        for(const auto *source:{&opaque,&edges})for(double sigma:{.25,.8,1.5,4.,12.,60.,400.})for(bool clampEdges:{false,true})
            direct("gaussian/"+std::to_string(sigma)+"/"+std::to_string(clampEdges)+(source==&edges?"/edges":""),[&]{return film_cpu::gaussian(*source,sigma,clampEdges);});
        for(const auto *source:{&opaque,&edges})for(double scale:{.05,.21,.5,.73,.99})for(bool clampEdges:{false,true})
            direct("lanczos/"+std::to_string(scale)+"/"+std::to_string(clampEdges)+(source==&edges?"/edges":""),[&]{return film_cpu::resize_lanczos(*source,scale,clampEdges);});
        for(int radius:{1,3,17,64,900})direct("box_mean/"+std::to_string(radius),[&]{return film_cpu::box_mean(edges,radius);});
        for(const auto &size:std::vector<std::pair<size_t,size_t>>{{1,1},{40,600},{337,251},{911,700}}){direct("coefficients/"+std::to_string(size.first),[&]{return film_cpu::sample_coefficients(edges,size.first,size.second);});}
        // 遮罩與散景在長邊超過 1024 時改用縮小影像；窄長、極小與大尺寸各走不同的取樣路徑。
        for(const auto &size:std::vector<std::pair<size_t,size_t>>{{1,1},{5,3},{337,251},{70,1300},{1301,867}}) {
            const auto image=fixture(size.first,size.second,true,size.first*13+size.second),subject=coverage(size.first,size.second,29),depth=fixture(size.first,size.second,false,61);
            const std::string name="/"+std::to_string(size.first)+"x"+std::to_string(size.second);
            direct("skin_mask"+name,[&]{return film_cpu::skin_mask(image);});direct("skin_mask/subject"+name,[&]{return film_cpu::skin_mask(image,&subject);});
            for(double radius:{1.,3.,21.,80.}) {
                direct("skin_smooth/"+std::to_string(int(radius))+name,[&]{return film_cpu::skin_smooth(image,subject,radius,.8);});
                direct("smooth_channels/"+std::to_string(int(radius))+name,[&]{return film_cpu::smooth_channels(image,radius,.004);});
            }
            for(double amount:{.006,.04,.35,1.})for(bool focus:{false,true})
                direct("background_blur/"+std::to_string(amount)+(focus?"/focus":"")+name,[&]{return film_cpu::background_blur(image,subject,depth,amount,focus);});
        }
        // 管線會先歸零底片印相曝光；直接呼叫才會涵蓋非零曝光與各種紙面後處理。
        for(const char *id:{"filmPortra400","filmVelvia50","filmHP5"})for(const Json &effects:std::vector<Json>{{{"coupler_amount",70},{"coupler_radius",.6}},
            {{"print_exposure",1.3},{"coupler_amount",40}},{{"print_exposure",-.8},{"print_exposure_shadows",.5},{"paper_white",88}},{{"paper_scatter",60},{"print_contrast",70}},{{"scanner_profile","neutral"},{"print_exposure_highlights",-2}}})
            direct(std::string("spectral/")+id+"/"+effects.dump(),[&]{return filmCharacter(film_cpu::spectral(edges,film_cpu::Effects{effects},.7,data.profiles.at(id),data),film_cpu::Effects{effects},data.profiles.at(id),0);});
    }
    std::cout<<Json{{"cases",report}}.dump(1)<<'\n';return 0;
} catch(const std::exception &e){std::cerr<<e.what()<<'\n';return 1;}}
