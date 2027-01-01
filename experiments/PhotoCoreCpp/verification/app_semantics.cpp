// 主體、景深及多影像 ABI 的 GPU／CPU 對照：含 HDR、alpha、焦平面與無效輸入。
#include "PhotoCompute.h"
#include "render_pipeline.hpp"
#include "film_infrared.hpp"
#include "film_curve.hpp"
#include <fstream>
#include <cstring>
#include <iostream>
#include <memory>
using namespace photocore;
using Json=nlohmann::json;
void require(bool valid,const char *message){if(!valid)throw std::runtime_error(message);}
int main(int argc,char **argv){try{
 require(argc==4,"需資料、shader、配方目錄");char error[2048]{};
 std::unique_ptr<void,decltype(&photo_compute_destroy)> engine(photo_compute_create(argv[1],argv[2],error,sizeof(error)),photo_compute_destroy);require(bool(engine),error);
 film_cpu::Database data(argv[1]);Json sourceCatalog;std::ifstream(argv[3])>>sourceCatalog;Json catalog,mono,neutral;
 for(const auto &style:sourceCatalog.at("styles")){std::string id=style.at("id");catalog[id]=style.at("adjustment");mono[id]=style.at("isMonochrome");if(id=="original")neutral=style.at("adjustment");
  require(data.tone_mappings.count(id)==1,"目錄中的風格缺少三區色調資料，分區滑桿會失敗");}
 constexpr size_t width=128,height=96;Image source(width,height),subject(width,height),depth(width,height);
 for(size_t y=0;y<height;++y)for(size_t x=0;x<width;++x){double dx=(x+.5)/width-.5,dy=(y+.5)/height-.5,distance=std::hypot(dx,dy),m=1-film_cpu::smooth(.24,.32,distance),noise=((x*431+y*733)%127)/127.-.5;float alpha=x<3?float(x)/3:1;
  source.pixels[y*width+x]=film_cpu::pixel(film_cpu::V(.48+dx*.35+noise*.04,.28+dy*.25+noise*.04,.16+noise*.04)*(x>120?3.:1)*alpha,alpha);
  subject.pixels[y*width+x]=film_cpu::pixel(film_cpu::V(m),1);depth.pixels[y*width+x]=film_cpu::pixel(film_cpu::V(1-distance),1);}
 filmdevelop::ComputeImage compute=[&](const Image &image,const Json &plan,const std::vector<Image> &inputs){Image result(image.width,image.height);std::vector<PhotoComputeImageView> views;for(const auto &a:inputs)views.push_back({reinterpret_cast<const float *>(a.pixels.data()),uint32_t(a.width),uint32_t(a.height)});auto text=plan.dump();require(photo_compute_process_inputs(engine.get(),text.c_str(),reinterpret_cast<const float *>(image.pixels.data()),reinterpret_cast<float *>(result.pixels.data()),uint32_t(image.width),uint32_t(image.height),views.data(),uint32_t(views.size()),error,sizeof(error))==0,error);return result;};
 Json report=Json::array();
 for(const auto &style:{"original","filmEktachrome100","japaneseBWSoft"})for(const auto &effect:{"skin","denoise","depth","combined"}) {
  filmdevelop::contract::RenderJob job;job.recipe.style=style;job.recipe.adjustment=catalog.at(style);job.preview=true;job.previewMaxPixel=2048;
  auto &a=job.recipe.adjustment;if(std::string(effect)=="skin" || std::string(effect)=="combined"){a["skinWhitening"]=60;a["skinSmoothing"]=80;a["skinWarmth"]=-35;}
  if(std::string(effect)=="denoise" || std::string(effect)=="combined")a["denoise"]=75;
  if(std::string(effect)=="depth" || std::string(effect)=="combined")a["backgroundBlur"]=80;
  auto cpu=filmdevelop::render_style(source,source,job,neutral,mono,data,{}, {},&subject,&depth);
  auto gpu=filmdevelop::render_style(source,source,job,neutral,mono,data,compute,{},&subject,&depth);
  double maximum=0,squared=0,change=0;
  for(size_t i=0;i<source.pixels.size();++i){auto x=film_cpu::rgb(cpu.pixels[i]),y=film_cpu::rgb(gpu.pixels[i]);for(int c=0;c<3;++c){double delta=std::abs(x[c]-y[c]);maximum=std::max(maximum,delta);squared+=delta*delta;change+=std::abs(y[c]-film_cpu::rgb(source.pixels[i])[c]);}require(std::abs(cpu.pixels[i].a-gpu.pixels[i].a)<1e-5,"GPU 改變 alpha");}
  double rmse=std::sqrt(squared/(source.pixels.size()*3));std::cout<<style<<" "<<effect<<" max="<<maximum<<" rmse="<<rmse<<std::endl;
  require(maximum<.003 && rmse<.0005,"主體／景深 CPU 與 GPU 不一致");require(change>.1,"調整未產生效果");report.push_back({{"style",style},{"effect",effect},{"maxError",maximum},{"rmse",rmse}});
 }
 // 裁切框落在像素中間時，最外一列不得變成半透明的暗線。
 for(const auto &aspect:{"source","free","threeTwo","oneOne","fourThree","sixteenNine"})for(int scale:{37,77,100})for(int position:{-58,0,31})for(int rotation:{0,-17}) {
  Image flat(301,203);std::fill(flat.pixels.begin(),flat.pixels.end(),Pixel{.2f,.2f,.2f,1});
  Json a=neutral;a["cropAspectRatio"]=aspect;a["cropScale"]=scale;a["cropWidth"]=scale;a["cropHeight"]=scale-6;a["cropHorizontalPosition"]=position;a["cropVerticalPosition"]=-position;a["cropRotation"]=rotation;
  for(auto p:filmdevelop::CropGeometry(flat.width,flat.height,a).apply(flat).pixels)require(p.a>.99999f && std::abs(p.r-.2f)<1e-5f,"裁切邊緣出現半透明像素");
 }
 // 分區淡化包含全量及混合區域，必須同時維持 GPU／CPU 一致與灰階次序。
 Image ramp(1025,1);for(size_t i=0;i<ramp.width;++i)ramp.pixels[i]=film_cpu::pixel(film_cpu::V(double(i)/(ramp.width-1)),1);
 for(int intensity:{50,75,100})for(int bits=1;bits<8;++bits) {
  filmdevelop::contract::RenderJob job;job.recipe.style="original";job.recipe.adjustment=neutral;job.preview=true;job.previewMaxPixel=2048;
  auto &a=job.recipe.adjustment;a["intensity"]=intensity;a["sourceToneZones"]={{"shadows",{{"fade",(bits&1)?100:0}}},{"midtones",{{"fade",(bits&2)?100:0}}},{"highlights",{{"fade",(bits&4)?100:0}}}};
  auto cpu=filmdevelop::render_style(ramp,ramp,job,neutral,mono,data);
  auto gpu=filmdevelop::render_style(ramp,ramp,job,neutral,mono,data,compute);
  double maximum=0;for(size_t i=0;i<ramp.width;++i)for(int c=0;c<3;++c) {
   maximum=std::max(maximum,std::abs(film_cpu::rgb(cpu.pixels[i])[c]-film_cpu::rgb(gpu.pixels[i])[c]));
   // 完整 SDR 流程允許白點剪裁成 1；曲線內部仍須保有次序與細節。
   if(i && film_cpu::rgb(gpu.pixels[i])[c]<=film_cpu::rgb(gpu.pixels[i-1])[c]
        && film_cpu::rgb(gpu.pixels[i])[c]<1-1e-6) {
    std::cerr<<"fade intensity="<<intensity<<" zones="<<bits<<" x="<<i<<" channel="<<c<<" previous="<<film_cpu::rgb(gpu.pixels[i-1])[c]<<" current="<<film_cpu::rgb(gpu.pixels[i])[c]<<" cpu="<<film_cpu::rgb(cpu.pixels[i])[c]<<std::endl;
    throw std::runtime_error("GPU 淡化反轉或壓平灰階");
   }
  }
  require(maximum<.00002,"分區淡化 CPU／GPU 不一致");
 }
 for(double exposure:{.5,.25,.125,.0625}) {
  Image dark(32,32);for(auto &p:dark.pixels)p=film_cpu::pixel(film_cpu::V(.457,.234,.162)*exposure,1);
  filmdevelop::contract::RenderJob job;job.recipe.style="original";job.recipe.adjustment=neutral;job.recipe.adjustment["skinWhitening"]=100;job.preview=true;job.previewMaxPixel=2048;
  auto cpu=filmdevelop::render_style(dark,dark,job,neutral,mono,data);
  auto gpu=filmdevelop::render_style(dark,dark,job,neutral,mono,data,compute);
  for(size_t i=0;i<dark.pixels.size();++i) {
   require(gpu.pixels[i].r>dark.pixels[i].r+.005,"GPU 欠曝膚色美白失效");
   for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[i])[c]-film_cpu::rgb(gpu.pixels[i])[c])<.0001,"欠曝膚色 CPU／GPU 不一致");
  }
 }
 // 每張照片的顆粒、灰塵與濾色粒排列：依編號改變，沒有編號或配方未選用時與先前完全相同；CPU 與 GPU 一致。
 for(const char *stock:{"filmPortra400","filmAutochrome"}) {
  Image flat(360,240);for(auto &p:flat.pixels)p={.18f,.18f,.18f,1};
  const auto render=[&](double variation,std::optional<std::int64_t> seed) {
   filmdevelop::contract::RenderJob job;job.recipe.style=stock;job.recipe.adjustment=neutral;job.preview=true;job.previewMaxPixel=2048;job.input.frameSeed=seed;
   Json effects=data.profiles.at(stock).defaults;effects["effects_revision"]=3;effects["film_dust"]=80;effects["frame_variation"]=variation;
   job.recipe.adjustment["filmEffects"]=effects;job.recipe.adjustment["intensity"]=100;job.recipe.adjustment["grain"]=60;
   const auto cpu=filmdevelop::render_style(flat,flat,job,neutral,mono,data),gpu=filmdevelop::render_style(flat,flat,job,neutral,mono,data,compute);
   double sum=0;for(size_t i=0;i<flat.pixels.size();++i)for(int c=0;c<3;++c)sum+=std::abs(film_cpu::rgb(cpu.pixels[i])[c]-film_cpu::rgb(gpu.pixels[i])[c]);
   require(sum/double(flat.pixels.size()*3)<2e-4,"照片編號的 CPU／GPU 排列不同");
   return cpu;
  };
  const auto identical=[](const Image &x,const Image &y){return std::memcmp(x.pixels.data(),y.pixels.data(),x.pixels.size()*sizeof(Pixel))==0;};
  const auto shared=render(0,{}),first=render(1,0xdeadbeefLL);
  require(identical(shared,render(1,{}))&&identical(shared,render(0,77)),"沒有編號或未選用時排列改變");
  require(identical(first,render(1,0xdeadbeefLL))&&!identical(first,shared)&&!identical(first,render(1,77)),"排列沒有跟著照片編號");
 }
 // 直接執行單一算法，防止完整 SDR 輸出掩蓋黑位、HDR 與 alpha 問題。
 auto operation=[](const char *stage,const Json &adjustment,double strength=1.) {
  return Json{{"schema",1},{"stage",stage},{"effects",Json::object()},{"adjustment",adjustment},{"strength",strength},{"style","original"},{"monochrome",false},{"hdr",true}};
 };
 // 層間效應：CPU 與 GPU 一致；均勻灰階不變；彩色與灰階相鄰處須有變化；黑白片種不受影響。
 Image patches(96,64);for(size_t y=0;y<patches.height;++y)for(size_t x=0;x<patches.width;++x) {
  const double alpha=x<8?double(x)/8:1.,level=y<32?.18:.45;
  patches.pixels[y*patches.width+x]=film_cpu::pixel((x<48?film_cpu::V(level):film_cpu::V(level*1.5,level*.7,level*.4))*alpha,alpha);
 }
 for(const char *stock:{"filmPortra400","filmVelvia50","filmLomoPurple","filmHP5"})for(double radius:{0.,1.}) {
  const auto &profile=data.profiles.at(stock);std::vector<Image> cpu(2,Image(1,1)),gpu=cpu;
  for(size_t i=0;i<2;++i) {
   Json effects={{"interimage_amount",i?80:0},{"coupler_radius",radius},{"scanner_profile","neutral"}};
   auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   cpu[i]=film_cpu::spectral(patches,film_cpu::Effects{effects},1,profile,data);
   gpu[i]=compute(patches,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<patches.pixels.size();++k){auto x=film_cpu::rgb(cpu[i].pixels[k]),y=film_cpu::rgb(gpu[i].pixels[k]);for(int c=0;c<3;++c)require(std::abs(x[c]-y[c])<.0001,"層間效應 CPU／GPU 不一致");}
  }
  double gray=0,color=0;
  for(size_t y=0;y<patches.height;++y)for(size_t x=0;x<patches.width;++x) {
   const size_t k=y*patches.width+x;const bool uniform=x>=12 && x<40 && (y<24 || y>=40),colored=x>=60;
   for(int c=0;c<3;++c){const double delta=std::abs(film_cpu::rgb(cpu[1].pixels[k])[c]-film_cpu::rgb(cpu[0].pixels[k])[c]);if(uniform)gray=std::max(gray,delta);if(colored)color=std::max(color,delta);}
  }
  require(gray<1e-5,"層間效應改變均勻灰階");require(profile.mono?color==0:color>.01,"層間效應的作用範圍不符");
 }
 // 相片調色：CPU 與 GPU 一致；白色不變；硫化先轉換亮部並降低密度，硒只提高最暗處的密度。
 Image wedge(97,4);for(size_t y=0;y<wedge.height;++y)for(size_t x=0;x<wedge.width;++x)
  wedge.pixels[y*wedge.width+x]=film_cpu::pixel(film_cpu::V(std::pow(10,-double(x)/32)),y==3?.5:1);
 for(const char *toner:{"sepia","selenium","gold","blue"})for(int amount:{25,100}) {
  Json effects={{"print_toner",toner},{"toner_amount",amount}};
  auto request=operation("printToner",Json::object());request["effects"]=effects;request["monochrome"]=true;request["strength"]=1;
  const auto settings=*film_cpu::print_toner(film_cpu::Effects{effects},1);
  auto cpu=wedge;film_cpu::update_pixels(cpu,[&](Pixel &p,size_t){p=film_cpu::tone_print(p,settings);});
  const auto gpu=compute(wedge,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
  double maximum=0;for(size_t k=0;k<cpu.pixels.size();++k)for(auto [a,b]:{std::pair{cpu.pixels[k].r,gpu.pixels[k].r},{cpu.pixels[k].g,gpu.pixels[k].g},{cpu.pixels[k].b,gpu.pixels[k].b}})maximum=std::max(maximum,double(std::abs(a-b)));
  auto density=[&](size_t x){const auto &p=cpu.pixels[x];return -std::log10(.2125*p.r+.7154*p.g+.0721*p.b);};
  auto warmth=[&](size_t x){return std::log10(cpu.pixels[x].r/cpu.pixels[x].b)/(double(x)/32);};
  std::cout<<"toner "<<toner<<" "<<amount<<" max="<<maximum<<" D1="<<density(32)<<" D2.5="<<density(80)<<" warmth 0.25/2="<<warmth(8)<<"/"<<warmth(64)<<std::endl;
  require(maximum<2e-6,"相片調色 CPU／GPU 不一致");
  require(cpu.pixels[0].r==1 && cpu.pixels[0].b==1,"相片調色改變白色");
  const std::string name=toner;
  if(name=="sepia")require(density(32)<1 && warmth(8)>0 && (amount==100 || warmth(8)>2*warmth(64)),"硫化調色方向錯誤");
  if(name=="blue")require(density(32)>1 && warmth(8)<0,"鐵藍調色方向錯誤");
  if(name=="selenium" || name=="gold")require(std::abs(density(32)-1)<.003,"中間調密度改變");
  if(name=="selenium" && amount==100)require(std::abs(density(80)-2.5-.19)<.01,"硒的最大密度增量錯誤");
 }
 // 正片染色：CPU 與 GPU 一致；白色成為片基的顏色，各階調的色比相同，濃度 0 不改變影像。
 for(const char *tint:{"candleflame","nocturne","aquagreen"})for(int amount:{0,40,100}) {
  Json effects={{"base_tint",tint},{"base_tint_amount",amount}};
  auto request=operation("baseTint",Json::object());request["effects"]=effects;request["monochrome"]=true;request["strength"]=1;
  const auto settings=film_cpu::base_tint(film_cpu::Effects{effects},1);
  require(settings.has_value()==(amount>0),"濃度 0 仍有染色");
  auto cpu=wedge;if(settings)film_cpu::update_pixels(cpu,[&](Pixel &p,size_t){p=film_cpu::tint_base(p,*settings);});
  const auto gpu=compute(wedge,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
  double maximum=0;for(size_t k=0;k<cpu.pixels.size();++k)for(auto [a,b]:{std::pair{cpu.pixels[k].r,gpu.pixels[k].r},{cpu.pixels[k].g,gpu.pixels[k].g},{cpu.pixels[k].b,gpu.pixels[k].b}})maximum=std::max(maximum,double(std::abs(a-b)));
  std::cout<<"tint "<<tint<<" "<<amount<<" max="<<maximum<<std::endl;
  require(maximum<2e-6,"正片染色 CPU／GPU 不一致");
  const auto &white=cpu.pixels[0],&dark=cpu.pixels[64];
  require(std::abs(dark.r/dark.b-white.r/white.b)<1e-4*white.r/white.b && std::max({white.r,white.g,white.b})==1,"染色在亮部與暗部的色比不同");
 }
 // 紅暈光環：CPU 與 GPU 一致；亮點旁有較暗的間隙，其外才是光環；總能量與單一高斯相同。
 Image lights(600,400);for(size_t y=0;y<lights.height;++y)for(size_t x=0;x<lights.width;++x)
  lights.pixels[y*lights.width+x]=film_cpu::pixel(film_cpu::V(std::hypot(double(x)-300,double(y)-200)<=1.5?40:.02),1);
 {
  std::vector<Image> cpu(3,Image(1,1)),gpu=cpu;
  for(size_t i=0;i<3;++i) {
   Json effects={{"halation_amount",100},{"halation_base",0},{"halation_ring",i*50}};
   auto request=operation("emulsion",Json::object());request["effects"]=effects;
   cpu[i]=film_cpu::emulsion(lights,film_cpu::Effects{effects},Json::object(),1,false,false,false);
   gpu[i]=compute(lights,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   double maximum=0;for(size_t k=0;k<lights.pixels.size();++k)for(int c=0;c<3;++c)
    maximum=std::max(maximum,std::abs(film_cpu::rgb(cpu[i].pixels[k])[c]-film_cpu::rgb(gpu[i].pixels[k])[c]));
   std::cout<<"halation ring="<<i*50<<" max="<<maximum<<std::endl;require(maximum<.002,"紅暈光環 CPU／GPU 不一致");
  }
  // 顆粒關閉時光環應平滑；單一高斯則沿用晶體遮擋。
  auto roughness=[&](const Image &image){double sum=0;size_t count=0;for(size_t y=190;y<210;++y)for(size_t x=308;x<316;++x){
    sum+=std::abs(image.pixels[y*image.width+x].r-image.pixels[y*image.width+x+1].r)/std::max(image.pixels[y*image.width+x].r-.02f,1e-4f);++count;}return sum/count;};
  require(roughness(cpu[2])<.4,"關閉顆粒後光環仍有斑點");
  // 片基 0.13 mm、片幅 36 mm：此圖每毫米 16.7 像素，光環內緣約 4 像素。
  auto mean=[&](const Image &image,double inner,double outer){double sum=0;size_t count=0;
   for(size_t y=0;y<image.height;++y)for(size_t x=0;x<image.width;++x){const double r=std::hypot(double(x)-300,double(y)-200);
    if(r>=inner && r<outer){sum+=image.pixels[y*image.width+x].r-.02;++count;}}return sum/count;};
  require(mean(cpu[2],4,6)>mean(cpu[2],2.2,3)*1.5,"光環與亮點之間沒有間隙");
  require(mean(cpu[2],8,16)>mean(cpu[0],8,16)*3,"光環沒有長尾");
  // 大面積亮區內部的返照只剩平均值，兩種分布的總量應相同；亮區外緣的差別只在分布形狀。
  Image field(600,400);for(size_t y=0;y<field.height;++y)for(size_t x=0;x<field.width;++x)field.pixels[y*field.width+x]=film_cpu::pixel(film_cpu::V(x<300?2:.02),1);
  double total[2]={};for(int i=0;i<2;++i) {
   Json effects={{"halation_amount",100},{"halation_base",0},{"halation_ring",i*100}};
   const auto out=film_cpu::emulsion(field,film_cpu::Effects{effects},Json::object(),1,false,false,false);
   for(size_t k=0;k<field.pixels.size();++k)total[i]+=out.pixels[k].r-field.pixels[k].r;
  }
  std::cout<<"halation total plain="<<total[0]<<" ring="<<total[1]<<std::endl;
  require(std::abs(total[1]/total[0]-1)<.03,"光環改變返照總量");
 }
 // 原廠清晰度：CPU 與 GPU 一致；沒有資料的片種與數位風格不變。
 for(const char *stock:{"filmPortra400","filmTriX400","filmPolaroidSX70","original"}) {
  auto request=operation("lightScatter",Json::object());request["effects"]={{"film_sharpness",100},{"film_width_mm",8}};request["stock"]=stock;
  const auto profile=data.profiles.find(stock);
  const auto cpu=film_cpu::light_scatter(lights,film_cpu::Effects{request["effects"]},1,profile==data.profiles.end()?nullptr:&profile->second);
  const auto gpu=compute(lights,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
  double maximum=0,change=0;for(size_t k=0;k<lights.pixels.size();++k)for(int c=0;c<3;++c) {
   const double value=film_cpu::rgb(cpu.pixels[k])[c];
   maximum=std::max(maximum,std::abs(value-film_cpu::rgb(gpu.pixels[k])[c]));change=std::max(change,std::abs(value-film_cpu::rgb(lights.pixels[k])[c]));
  }
  std::cout<<"sharpness "<<stock<<" max="<<maximum<<" change="<<change<<std::endl;
  require(maximum<.001,"清晰度 CPU／GPU 不一致");require((change>.1)==(profile!=data.profiles.end() && profile->second.sharpness.has_value()),"清晰度的作用範圍不符");
 }
 // 長時間曝光：損失與原廠補償表相同；關閉或沒有資料時與共用公式逐位元相同；CPU 與 GPU 一致。
 {const auto lost=[&](const char *stock,double seconds,double share=100){const Json e{{"reciprocity_amount",100},{"reciprocity_data",share},{"exposure_seconds",seconds}};return film_cpu::reciprocity(film_cpu::Effects{e},data.profiles.at(stock));};
  const auto near=[](double a,double b){return std::abs(a-b)<2e-3;};
  require(near(lost("filmTriX400",10).loss[0],2)&&near(lost("filmTriX400",100).loss[1],3)&&near(lost("filmTriX400",100).contrast,1.19),"Tri-X 長曝");
  require(near(lost("filmTMax100",100).loss[0],1)&&near(lost("filmTMax400",100).loss[0],1.5)&&near(lost("filmHP5",10).loss[0],.786),"黑白片長曝");
  const auto provia=lost("filmProvia100F",240).loss;require(near(provia[1],1./3)&&near(provia[0],.2503)&&near(provia[2],.2503),"Provia 長曝");
  for(double seconds:{.0002,.01,1.,120.})for(double c:{0,1,2})require(lost("filmProvia100F",seconds).loss[size_t(c)]==0,"Provia 兩分鐘內不應失效");
  require(near(lost("filmVelvia50",16).loss[1],2./3-.1/std::log10(2.))&&near(lost("filmAerochrome",.1).loss[0],1),"偏色方向");
  double previous=-1;for(double seconds=.1;seconds<3600;seconds*=1.3){const double now=lost("filmPortra400",seconds).loss[1];require(now>=previous,"損失應隨時間增加");previous=now;}
  Image ramp(9,2);for(size_t y=0;y<ramp.height;++y)for(size_t x=0;x<ramp.width;++x)ramp.pixels[y*ramp.width+x]=film_cpu::pixel(film_cpu::V(.18*std::pow(2.,double(x)-5),.18*std::pow(2.,(double(x)-5)*.9),.15*std::pow(2.,double(x)-5)),1);
  for(const char *stock:{"filmPortra400","filmTriX400","filmVelvia50","filmPolaroidSX70","filmAutochrome"})for(double seconds:{.0001,.5,30.,3600.}) {
   const auto &profile=data.profiles.at(stock);
   const auto run=[&](double amount,double share){Json effects=profile.defaults;effects["reciprocity_amount"]=amount;effects["reciprocity_data"]=share;effects["exposure_seconds"]=seconds;auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
    const auto cpu=film_cpu::spectral(ramp,film_cpu::Effects{effects},1,profile,data),gpu=compute(ramp,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
    for(size_t k=0;k<ramp.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"長曝 CPU／GPU 不一致");
    return cpu;};
   const auto same=[](const Image &a,const Image &b){for(size_t k=0;k<a.pixels.size();++k)for(int c=0;c<3;++c)if(film_cpu::rgb(a.pixels[k])[c]!=film_cpu::rgb(b.pixels[k])[c])return false;return true;};
   require(same(run(0,0),run(0,100)),"未啟用時不應改變影像");
   if(profile.reciprocity.empty())require(same(run(100,0),run(100,100)),"沒有資料的底片應沿用共用公式");
  }
 }
 // 沖洗溫度：只有即影即有受影響；低溫三層變慢、藍層最少，高溫相反；20°C 不變；CPU 與 GPU 一致。
 {const auto heat=[&](const char *stock,double celsius){const Json e{{"developer_temperature",celsius}};return film_cpu::heat(film_cpu::Effects{e},data.profiles.at(stock));};
  const auto cold=heat("filmPolaroidSpectra",13),hot=heat("filmPolaroidSpectra",35),normal=heat("filmPolaroidSpectra",20);
  require(cold.loss[1]>cold.loss[0]&&cold.loss[0]>cold.loss[2]&&cold.loss[2]>0&&hot.loss[1]<hot.loss[0]&&hot.loss[0]<hot.loss[2]&&hot.loss[2]<0,"沖洗溫度的方向");
  for(int c=0;c<3;++c)require(normal.loss[c]==0&&normal.gain[c]==1&&heat("filmPolaroidSX70",35).loss[c]==0&&heat("filmPortra400",10).gain[c]==1,"沒有溫度資料時不應改變");
  Image steps(9,2);for(size_t y=0;y<steps.height;++y)for(size_t x=0;x<steps.width;++x)steps.pixels[y*steps.width+x]=film_cpu::pixel(film_cpu::V(.18*std::pow(2.,double(x)-5),.18*std::pow(2.,(double(x)-5)*.9),.15*std::pow(2.,double(x)-5)),1);
  // 四款即影即有各層有自己的曲線：最大密度不同、中灰仍為中性，其他底片沒有這項資料。
  require(data.profiles.at("filmProvia100F").layer_curves.empty()&&data.profiles.at("filmPolaroidSX70").layer_curves.empty(),"分層曲線只屬於有資料的片種");
  for(const char *stock:{"filmPolaroidSpectra","filmInstax","filmPolaroid669","filmPolaroid600"}) {const auto &profile=data.profiles.at(stock);
  require(profile.layer_curves.size()==3&&std::max({profile.layer_curves[0][3],profile.layer_curves[1][3],profile.layer_curves[2][3]})==profile.curve[3]&&profile.layer_curves[2][3]<profile.curve[3],"分層曲線的最大密度");
  for(double celsius:{10.,13.,20.,31.,40.}) {Json effects=profile.defaults;effects["developer_temperature"]=celsius;effects["reciprocity_amount"]=60;effects["exposure_seconds"]=20;effects["layer_response"]=celsius>30?50:0;auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=false;
   const auto cpu=film_cpu::spectral(steps,film_cpu::Effects{effects},1,profile,data),gpu=compute(steps,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<steps.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"即影即有 CPU／GPU 不一致");}}
  // 黑白撕拉片：直接得到中性的正片；667 低溫變慢、高溫變快，55 沒有溫度資料。
  require(heat("filmPolaroid667",13).loss[0]>0&&heat("filmPolaroid667",35).loss[0]<0&&heat("filmPolaroid55",35).loss[0]==0,"黑白撕拉片的沖洗溫度");
  for(const char *stock:{"filmPolaroid667","filmPolaroid55"}) {const auto &profile=data.profiles.at(stock);
  require(profile.mono&&profile.reversal&&profile.layer_curves.empty(),"黑白撕拉片的類別");
  for(double celsius:{13.,20.,35.}) {Json effects=profile.defaults;effects["developer_temperature"]=celsius;effects["reciprocity_amount"]=100;effects["exposure_seconds"]=celsius>30?.01:20;auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=true;
   const auto cpu=film_cpu::spectral(steps,film_cpu::Effects{effects},1,profile,data),gpu=compute(steps,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<steps.pixels.size();++k) {const auto value=film_cpu::rgb(cpu.pixels[k]);require(std::abs(value[0]-value[1])<1e-6&&std::abs(value[1]-value[2])<1e-6,"黑白撕拉片應為中性");
    for(int c=0;c<3;++c)require(std::abs(value[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"黑白撕拉片 CPU／GPU 不一致");}}}
 }
 // 增感／減感：CPU 與 GPU 一致；中灰不變、反差逐級增加；0 級與沒有欄位相同，不適用的底片不受影響。
 Image grays(15,2);for(size_t y=0;y<grays.height;++y)for(size_t x=0;x<grays.width;++x)grays.pixels[y*grays.width+x]=film_cpu::pixel(film_cpu::V(.18*std::pow(2.,(double(x)-9)*.5)),1);
 for(const char *stock:{"filmPortra800","filmTriX400","filmVelvia50","filmScala200","filmRedscale"})for(const char *scanner:{"off","neutral"})for(int calibration:{0,100}) {
  const auto &profile=data.profiles.at(stock);double previous=0;Image normal(1,1);
  const auto light=[](const Image &image,size_t i){return film_cpu::dot(film_cpu::rgb(image.pixels[i]),film_cpu::V(.2126,.7152,.0722));};
  Json effects=profile.defaults;effects["scanner_profile"]=scanner;effects["layer_calibration"]=calibration;
  normal=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data);
  for(double stops:{-1.,0.,1.,2.}) {
   effects["push_processing"]=stops;auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data),gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   double difference=0;
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c){difference=std::max(difference,std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(normal.pixels[k])[c]));require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"增感 CPU／GPU 不一致");}
   if(stops==0||profile.push.empty()){require(difference==0,"正常沖洗或不適用的底片被改變");continue;}
   const double contrast=std::log2(light(cpu,11)/light(cpu,7)),middle=light(cpu,9)/light(normal,9);
   require(contrast>previous,"增感沒有增加反差");require(std::abs(middle-1)<.12,"增感改變中灰亮度");previous=contrast;
  }
 }
 // 拍攝曝光：CPU 與 GPU 一致；少曝的最暗處升高、多曝的暗部打開；0 級與不適用的底片不受影響。
 for(const char *stock:{"filmPortra400","filmGold200","filmPhoenix200","filmTriX400","filmVelvia50","filmRedscale"})for(const char *scanner:{"off","neutral"})for(int calibration:{0,100})for(double push:{0.,1.}) {
  const auto &profile=data.profiles.at(stock);const bool applies=!profile.push.empty()&&!profile.reversal;
  const auto light=[](const Image &image,size_t i){return film_cpu::dot(film_cpu::rgb(image.pixels[i]),film_cpu::V(.2126,.7152,.0722));};
  Json effects=profile.defaults;effects["scanner_profile"]=scanner;effects["layer_calibration"]=calibration;effects["push_processing"]=push;
  const Image normal=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data);
  for(double stops:{-2.,0.,1.5,4.}) {
   effects["shooting_exposure"]=stops;auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data),gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   double difference=0;
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c){difference=std::max(difference,std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(normal.pixels[k])[c]));require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"拍攝曝光 CPU／GPU 不一致");}
   if(stops==0||!applies){require(difference==0&&film_cpu::exposed_grain(film_cpu::Effects{effects},profile)==1,"正常曝光或不適用的底片被改變");continue;}
   const size_t shadow=stops<0?0:3;
   require(light(cpu,shadow)>light(normal,shadow),stops<0?"少曝的暗部沒有變灰":"多曝的暗部沒有打開");
   require((film_cpu::exposed_grain(film_cpu::Effects{effects},profile)>1)==((stops>0)==profile.mono),"拍攝曝光的顆粒方向不符");
  }
 }
 // 染料褪色：CPU 與 GPU 一致；0 年與沒有欄位相同；幻燈片轉紅、相紙白底泛黃、負片的中灰不變，沒有生色染料的底片不受影響。
 for(const char *stock:{"filmProvia100F","filmKodachrome64","filmPortra400","filmHP5","filmAutochrome","filmTechnicolor","filmPolaroidSX70"})for(const char *scanner:{"off","neutral"}) {
  const auto &profile=data.profiles.at(stock);const bool paper=!profile.reversal&&std::string(scanner)=="off";
  Json effects=profile.defaults;effects["scanner_profile"]=scanner;effects["layer_calibration"]=0;
  const Image normal=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data);
  for(double years:{0.,24.}) {
   effects["dye_fading"]=years;auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data),gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   double difference=0;
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c){difference=std::max(difference,std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(normal.pixels[k])[c]));require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"褪色 CPU／GPU 不一致");}
   if(years==0||!profile.fading){require(difference==0,"新片或不適用的底片被改變");continue;}
   const auto change=[&](size_t i){const auto x=film_cpu::rgb(cpu.pixels[i]),y=film_cpu::rgb(normal.pixels[i]);return film_cpu::V(x.x/y.x,x.y/y.y,x.z/y.z);};
   require(difference>1e-4,"褪色沒有作用");
   if(std::string(stock)=="filmProvia100F"){const auto dark=change(5);require(dark.x>1.3*dark.y&&dark.x>1.2*dark.z,"褪色的幻燈片沒有轉紅");}
   if(paper){const auto white=change(14);require(white.z<.85&&white.x>.98,"褪色的相紙沒有泛黃");}
   if(!profile.reversal&&!paper)for(int c=0;c<3;++c)require(std::abs(change(9)[c]-1)<.02,"褪色負片的中灰改變");
  }
 }
 // 相片的保存濕度與展示照度：CPU 與 GPU 一致；濕度 100、照度 0 與沒有欄位相同；乾燥較不泛黃，見光偏青綠；幻燈片與掃描負片不受影響。
 for(const char *stock:{"filmPrint1970","filmPortra400","filmProvia100F"})for(const char *scanner:{"off","neutral"}) {
  const auto &profile=data.profiles.at(stock);const bool paper=!profile.reversal&&std::string(scanner)=="off";
  Json effects=profile.defaults;effects["scanner_profile"]=scanner;effects["layer_calibration"]=0;effects["scanner_source"]=paper?"paper":"film";effects["dye_fading"]=10;effects.erase("fading_humidity");
  const Image normal=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data);
  for(const auto &[humidity,lux]:{std::pair{100.,0.},{0.,0.},{100.,1300.},{30.,120.}}) {
   effects["fading_humidity"]=humidity;effects["display_light"]=lux;auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data),gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   double difference=0;
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c){difference=std::max(difference,std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(normal.pixels[k])[c]));require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"保存條件 CPU／GPU 不一致");}
   if(!paper||(humidity==100&&lux==0)){require(difference==0,"不適用的保存條件改變了照片");continue;}
   const auto middle=film_cpu::rgb(cpu.pixels[9]),before=film_cpu::rgb(normal.pixels[9]),white=film_cpu::rgb(cpu.pixels[14]),yellowed=film_cpu::rgb(normal.pixels[14]);
   if(lux==0)require(white.z/white.x>yellowed.z/yellowed.x,"乾燥保存的相紙沒有比較不泛黃");
   if(lux>1000)require(middle.y/middle.x>1.1*before.y/before.x,"見光的相片沒有偏青綠");
  }
 }
 // 第三版的電影拷貝：青染料先褪、黃其次，洋紅幾乎不動；潮濕較快；片基不泛黃、沒有見光褪色；第二版沿用相紙的褪色。
 for(const char *paperKind:{"cinema","cinemaPremier","cinemaEterna"}) {
  const auto &profile=data.profiles.at("filmEastmanPrint");
  Json effects=profile.defaults;effects["scanner_profile"]="off";effects["scanner_source"]="paper";effects["paper_profile"]=paperKind;effects["effects_revision"]=3;
  const auto render=[&](double years,double humidity,double lux,int revision) {
   effects["dye_fading"]=years;effects["fading_humidity"]=humidity;effects["display_light"]=lux;effects["effects_revision"]=revision;
   auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]="filmEastmanPrint";request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data),gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"電影拷貝褪色 CPU／GPU 不一致");
   return cpu;
  };
  const auto fresh=render(0,0,0,3),dry=render(30,0,0,3),humid=render(30,100,0,3),lit=render(30,0,1300,3),old=render(30,0,0,2);
  const auto at=[](const Image &image,size_t k){return film_cpu::rgb(image.pixels[k]);};
  const auto middle=at(dry,9),before=at(fresh,9);
  require(middle.x/before.x>1.5*middle.y/before.y&&middle.z/before.z>middle.y/before.y&&middle.x/before.x>middle.z/before.z,"褪色的電影拷貝沒有只剩洋紅");
  require(at(humid,9).x>at(dry,9).x,"潮濕保存的電影拷貝沒有褪得更快");
  double light=0,revision=0;
  for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c){light=std::max(light,std::abs(at(lit,k)[c]-at(dry,k)[c]));revision=std::max(revision,std::abs(at(old,k)[c]-at(dry,k)[c]));}
  require(light==0,"展示照度改變了電影拷貝");require(revision>.01,"第二版的電影拷貝改用了新速率");
 }
 // 第四版的感光層顯影差異只作用在底片：顯影階段不再改變原片的白色，底片仍有各層的偏色；第三版沿用原本的做法。CPU 與 GPU 相同。
 {
  const auto &profile=data.profiles.at("filmGold200");Json effects=profile.defaults;
  Image white(4,4);for(auto &p:white.pixels)p=film_cpu::pixel(film_cpu::V(.95),1);
  const auto developed=[&](int revision){
   effects["effects_revision"]=revision;
   return film_cpu::rgb(film_cpu::chemistry(white,film_cpu::Effects{effects},1,false,&profile).pixels[0]);
  };
  const auto before=developed(3),after=developed(4);
  require(before.z-before.x>.02&&std::abs(after.z-after.x)<1e-5,"原片的白色仍被顯影劑染色");
  const auto film=[&](int revision){
   effects["effects_revision"]=revision;auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]="filmGold200";
   const auto cpu=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data),gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"感光層顯影差異 CPU／GPU 不一致");
   return cpu;
  };
  const auto old=film(3),now=film(4);double change=0;
  for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c)change=std::max(change,std::abs(film_cpu::rgb(old.pixels[k])[c]-film_cpu::rgb(now.pixels[k])[c]));
  require(change>.002,"感光層的顯影差異沒有作用在底片");
 }
 // 第三版的正片負沖：灰階反差高於正常沖洗的正片與第二版，中間調偏綠，兩端接近中性；CPU 與 GPU 相同。
 {
  const auto render=[&](const char *stock,int revision) {
   const auto &profile=data.profiles.at(stock);Json effects=profile.defaults;effects["effects_revision"]=revision;
   auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::spectral(grays,film_cpu::Effects{effects},1,profile,data),gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"正片負沖 CPU／GPU 不一致");
   return cpu;
  };
  const auto crossed=render("filmCrossProcess",3),released=render("filmCrossProcess",2),slide=render("filmEktachrome100",3);
  const auto spread=[](const Image &image){double low=1e9,high=-1e9;for(size_t k=0;k<image.pixels.size();++k){const auto v=film_cpu::rgb(image.pixels[k]);const double y=std::cbrt(std::max(0.,.2126*v.x+.7152*v.y+.0722*v.z));low=std::min(low,y);high=std::max(high,y);}return high-low;};
  require(spread(crossed)>spread(released)*1.1&&spread(crossed)>=spread(slide)*.99,"正片負沖的反差沒有高於正常沖洗");
  double green=0;for(size_t k=0;k<crossed.pixels.size();++k){const auto v=film_cpu::rgb(crossed.pixels[k]);green=std::max(green,v.y-v.x);}
  require(green>.02,"正片負沖的中間調沒有偏綠");
 }
 // 沖印店掃描：壓低亮部、提亮暗部，全白、全黑與透明處不動；只修正一致的色偏，綠地、黑白底片與相片掃描不受影響；CPU 與 GPU 相同。
 {
  const auto scene=[&](film_cpu::V tint,double top=.72) {
   Image image(300,200);
   for(size_t y=0;y<200;++y)for(size_t x=0;x<300;++x){const double texture=1+.25*std::sin(x*.35)*std::cos(y*.29),level=y<80?top:.03;film_cpu::V v=tint*(level*(top>.8&&y<80?1:texture));
    image.pixels[y*300+x]=film_cpu::pixel(film_cpu::V(std::min(v.x,1.),std::min(v.y,1.),std::min(v.z,1.)),1);}
   image.pixels[0]={1,1,1,1};image.pixels[1]={0,0,0,1};image.pixels[2]={0,0,0,0};image.pixels[3]={.3f,.3f,.3f,.5f};return image;
  };
  const auto render=[&](const Image &image,const char *stock,double dodging,double balance,const char *origin) {
   const auto &profile=data.profiles.at(stock);Json effects=profile.defaults;effects["scan_dodging"]=dodging;effects["scan_balance"]=balance;effects["scanner_source"]=origin;
   auto request=operation("labScan",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::lab_scan(image,film_cpu::Effects{effects},1,&profile),gpu=compute(image,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<image.pixels.size();++k){require(cpu.pixels[k].a==gpu.pixels[k].a,"沖掃改變了透明度");for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"沖掃 CPU／GPU 不一致");}
   return cpu;
  };
  const auto same=[](const Image &a,const Image &b){return std::memcmp(a.pixels.data(),b.pixels.data(),a.pixels.size()*sizeof(Pixel))==0;};
  const auto mean=[](const Image &image,size_t first,size_t last){film_cpu::V sum(0);for(size_t k=first*300;k<last*300;++k)sum=sum+film_cpu::rgb(image.pixels[k]);return sum/double((last-first)*300);};
  const Image plain=scene(film_cpu::V(1)),amber=scene(film_cpu::V(1.25,.95,.5)),lawn=scene(film_cpu::V(.75,1.1,.4));
  require(same(render(plain,"filmPortra400",0,0,"film"),plain)&&same(render(plain,"filmPortra400",100,100,"paper"),plain),"關閉或相片掃描時仍有作用");
  const auto half=render(plain,"filmPortra400",50,0,"film"),full=render(plain,"filmPortra400",100,0,"film");
  require(mean(full,0,60).y<mean(half,0,60).y&&mean(half,0,60).y<mean(plain,0,60).y-.005,"沒有壓低亮部");
  require(mean(full,120,200).y>mean(half,120,200).y&&mean(half,120,200).y>mean(plain,120,200).y*1.1,"沒有提亮暗部");
  require(std::memcmp(&full.pixels[0],&plain.pixels[0],3*sizeof(Pixel))==0,"全白、全黑或透明處改變");
  const Image backdrop=scene(film_cpu::V(1),.85);require(mean(render(backdrop,"filmPortra400",100,0,"film"),0,60).y>.82,"接近全白的背景被壓成灰色");
  const auto warm=[&](const Image &image){const auto v=mean(image,120,200);return v.x/v.z;};
  const auto balanced=render(amber,"filmPortra400",0,100,"film");
  require(warm(balanced)<.8*warm(amber)&&warm(balanced)>1.1,"偏暖的色偏沒有部分修正");
  require(same(render(plain,"filmPortra400",0,100,"film"),plain)&&same(render(lawn,"filmPortra400",0,100,"film"),lawn)&&same(render(amber,"filmTriX400",0,100,"film"),amber),"中性、綠地或黑白照片被修正");
 }
 // 底片上的灰塵與刮痕：負片變白、正片變黑，沒有痕跡的像素逐位元不變；裁切不移動痕跡；CPU 與 GPU 相同。
 {
  Image image(1200,800);for(size_t i=0;i<image.pixels.size();++i){const double v=double(i%1200)/1200;image.pixels[i]=film_cpu::pixel(film_cpu::V(v,v*v,1.2*v),1);}
  image.pixels[5]={0,0,0,0};
  const auto render=[&](const char *stock,double dust,double scratches,const Json &frame,const Image &source) {
   const auto &profile=data.profiles.at(stock);Json effects=profile.defaults;effects["film_dust"]=dust;effects["film_scratches"]=scratches;effects["effects_revision"]=3;effects.update(frame);
   auto request=operation("filmDust",Json::object());request["effects"]=effects;request["originX"]=frame.value("_origin_x",0);request["originY"]=frame.value("_origin_y",0);request["stock"]=stock;request["monochrome"]=false;
   const auto cpu=film_cpu::film_dust(source,film_cpu::Effects{effects},1,&profile),gpu=compute(source,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<source.pixels.size();++k){require(cpu.pixels[k].a==gpu.pixels[k].a,"灰塵改變了透明度");for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"灰塵 CPU／GPU 不一致");}
   return cpu;
  };
  require(std::memcmp(render("filmPortra400",0,0,Json::object(),image).pixels.data(),image.pixels.data(),image.pixels.size()*sizeof(Pixel))==0,"關閉時仍有灰塵");
  for(const bool dark:{false,true}) {
   const auto marked=render(dark?"filmVelvia50":"filmPortra400",100,100,Json::object(),image);size_t changed=0;
   for(size_t k=0;k<image.pixels.size();++k){if(std::memcmp(&marked.pixels[k],&image.pixels[k],sizeof(Pixel))==0)continue;++changed;require(dark?marked.pixels[k].g<=image.pixels[k].g:marked.pixels[k].g>=image.pixels[k].g,"痕跡的明暗方向錯誤");}
   require(changed>3000&&changed<image.pixels.size()/10,"痕跡的數量不合理");
  }
  Image flat(1200,800);for(auto &p:flat.pixels)p={.1f,.1f,.1f,1};Image part(500,400);for(auto &p:part.pixels)p={.1f,.1f,.1f,1};
  const auto whole=render("filmPortra400",80,80,Json::object(),flat),cut=render("filmPortra400",80,80,{{"_frame_width",1200},{"_frame_height",800},{"_origin_x",300},{"_origin_y",150}},part);
  for(size_t y=0;y<400;++y)for(size_t x=0;x<500;++x)require(std::abs(cut.pixels[y*500+x].g-whole.pixels[(y+800-150-400)*1200+x+300].g)<1e-5,"裁切移動了痕跡");
 }
 // 沖印店掃描的銳化：三色同步的邊緣變俐落，各自獨立的顆粒變平順；關閉、相片掃描與透明處不變；CPU 分段計算與 GPU 相同。
 {
  Image image(900,700);unsigned state=7;const auto noise=[&]{state=state*1664525u+1013904223u;return double(state>>8)/double(1<<24)-.5;};
  for(size_t y=0;y<700;++y)for(size_t x=0;x<900;++x){const double edge=(x/100)%2?.4:.25,grain=y<350?.06:0;const double r=noise(),g=noise(),b=noise();image.pixels[y*900+x]=film_cpu::pixel(film_cpu::V(edge+grain*r,edge+grain*g,edge+grain*b),1);}
  image.pixels[5]={0,0,0,0};image.pixels[6]={.15f,.15f,.15f,.5f};
  const auto render=[&](double amount,const char *origin,double fraction) {
   const auto &profile=data.profiles.at("filmPortra400");Json effects=profile.defaults;effects["scan_sharpness"]=amount;effects["scanner_source"]=origin;effects["effects_revision"]=3;effects["frame_fraction"]=fraction;
   auto request=operation("scanSharpness",Json::object());request["effects"]=effects;request["stock"]="filmPortra400";request["monochrome"]=false;
   const auto cpu=film_cpu::scan_sharpness(image,film_cpu::Effects{effects},1,&profile),gpu=compute(image,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<image.pixels.size();++k){require(cpu.pixels[k].a==gpu.pixels[k].a,"掃描銳化改變了透明度");for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<3e-4,"掃描銳化 CPU／GPU 不一致");}
   return cpu;
  };
  const auto same=[&](const Image &a){return std::memcmp(a.pixels.data(),image.pixels.data(),image.pixels.size()*sizeof(Pixel))==0;};
  require(same(render(0,"film",1))&&same(render(100,"paper",1)),"關閉或相片掃描時仍有銳化");
  const auto full=render(100,"film",.3),half=render(50,"film",.3);
  const auto contrast=[](const Image &a){return a.pixels[600*900+100].g-a.pixels[600*900+99].g;};
  require(contrast(half)>1.1*contrast(image)&&contrast(full)>1.1*contrast(half),"邊緣沒有變俐落");
  const auto color=[](const Image &a){double sum=0,square=0,count=0;for(size_t y=40;y<310;++y)for(size_t x=130;x<170;++x){const auto &p=a.pixels[y*900+x];const double v=p.r-p.g;sum+=v;square+=v*v;++count;}return std::sqrt(square/count-sum*sum/count/count);};
  require(color(full)<.5*color(image),"彩色顆粒沒有變平順");
 }
 // 第三版的分區顆粒從第一格起就有作用；高光補償在片種預設值以下不變，其上平均增加到相同的滿值。
 for(int k=0;k<100;++k)require(film_cpu::zone_grain((k+1)/100.,.4,true)>film_cpu::zone_grain(k/100.,.4,true)+.005,"分區顆粒有沒作用的區段");
 require(film_cpu::zone_grain(.3,.4,false)==.4&&film_cpu::zone_grain(1,.4,true)==1&&film_cpu::zone_grain(0,.4,true)==.4,"分區顆粒的端點改變");
 for(const char *stock:{"filmPortra400","filmTriX400","filmProvia100F","filmEastman5247"}) {
  const auto &profile=data.profiles.at(stock);Json effects=profile.defaults;
  const double start=profile.defaults.value("developer_chemistry",Json::object()).value("compensation",0.);
  const auto strength=[&](double compensation,int revision){effects["effects_revision"]=revision;effects["developer_chemistry"]["compensation"]=compensation;return film_cpu::DeveloperResponse(film_cpu::Effects{effects},profile.mono,&profile,3000).curve.z;};
  require(strength(start,3)==strength(start,2)&&std::abs(strength(100,3)-strength(100,2))<1e-12,"高光補償的端點改變");
  const double step=(strength(100,3)-strength(start,3))/10;
  for(int k=0;k<10;++k)require(std::abs(strength(start+(100-start)*(k+1)/10,3)-strength(start+(100-start)*k/10,3)-step)<1e-9,"高光補償沒有平均增加");
 }
 // 幻燈片印成 Ilfochrome 相片：CPU 與 GPU 一致；中灰不變、灰階仍為中性、黑位較淺；負片、黑白與即影即有選用時不變。
 Image colorPatches(6,6);
 for(size_t k=0;k<colorPatches.pixels.size();++k)colorPatches.pixels[k]=film_cpu::pixel(film_cpu::V(.02+.16*double(k%6),.02+.16*double(k/6),.02+.09*double((k*7)%11)),1);
 for(const char *stock:{"filmVelvia50","filmProvia100F","filmKodachrome64","filmAutochrome","filmDufaycolor","filmAgfacolor","filmPortra400","filmScala200","filmInstax","filmCyanotype"}) {
  const auto &profile=data.profiles.at(stock);
  for(const char *scanner:{"off","neutral"})for(double calibration:{0.,100.})for(double extra:{0.,1.})for(const Image *source:{&grays,&colorPatches}) {
   Json effects=profile.defaults;effects["scanner_profile"]=scanner;effects["scanner_source"]="paper";effects["layer_calibration"]=calibration;
   if(extra>0){effects["interimage_amount"]=60;effects["silver_retention"]=20;effects["dye_fading"]=20;effects["paper_white"]=92;effects["print_illuminant"]="tungsten2856";effects["coupler_amount"]=30;}
   const Image normal=film_cpu::spectral(*source,film_cpu::Effects{effects},1,profile,data);
   effects["paper_profile"]="ilfochrome";auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::spectral(*source,film_cpu::Effects{effects},1,profile,data),gpu=compute(*source,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   double difference=0;
   for(size_t k=0;k<cpu.pixels.size();++k)for(int c=0;c<3;++c){const double x=film_cpu::rgb(cpu.pixels[k])[c];require(std::isfinite(x),"相片含非有限值");difference=std::max(difference,std::abs(x-film_cpu::rgb(normal.pixels[k])[c]));require(std::abs(x-film_cpu::rgb(gpu.pixels[k])[c])<2e-4,"幻燈片印相 CPU／GPU 不一致");}
   if(!profile.transparency){require(difference==0,"不能放大的底片受 Ilfochrome 影響");continue;}
   require(difference>.01,"幻燈片印相沒有作用");
  }
  if(!profile.transparency)continue;
  // 三層偏移歸零後，灰階必須是中性；自我遮色在灰階上不作用。
  auto even=profile;even.ev=film_cpu::V();even.gain=film_cpu::V(1);even.layer_curves.clear();even.revision.reset();
  Json effects=profile.defaults;effects["scanner_profile"]="off";effects["layer_calibration"]=0;effects["print_contrast"]=50;
  const Image slide=film_cpu::spectral(grays,film_cpu::Effects{effects},1,even,data);effects["paper_profile"]="ilfochrome";
  const Image print=film_cpu::spectral(grays,film_cpu::Effects{effects},1,even,data);
  const auto light=[](const Image &image,size_t k){return film_cpu::dot(film_cpu::rgb(image.pixels[k]),film_cpu::V(.2126,.7152,.0722));};
  require(std::abs(light(print,9)/.18-1)<.01,"相片的中灰改變");
  require(light(print,0)>std::pow(10,-2.45)&&light(print,0)<.02,"相片的黑位不符");
  for(size_t k=0;k<grays.pixels.size();++k){const auto x=film_cpu::rgb(print.pixels[k]),y=film_cpu::rgb(slide.pixels[k]);const double spread=std::max({x.x,x.y,x.z})/std::min({x.x,x.y,x.z}),before=std::max({y.x,y.y,y.z})/std::max(1e-9,std::min({y.x,y.y,y.z}));require(spread<1.01||spread<before*1.05,"灰階印相後偏色");if(k%grays.width)require(light(print,k)>=light(print,k-1)-1e-9,"相片的階調沒有遞增");}
 }
 // 電影拷貝片：CPU 與 GPU 一致，灰階遞增；2393 與 3513DI 的中灰不變、亮部偏黃綠，3513DI 的暗部偏青；黑白與反轉片沒有色偏或不受影響。
 for(const char *stock:{"filmVision500T","filmVision250D","filmEternaVivid160","filmPortra400","filmCineStill800T","filmRedscale","filmDoubleX","filmVelvia50"}) {
  const auto &profile=data.profiles.at(stock);
  for(const char *paper:{"cinema","cinemaPremier","cinemaEterna"})for(const char *scanner:{"off","neutral"})for(double extra:{0.,1.})for(const Image *source:{&grays,&colorPatches}) {
   Json effects=profile.defaults;effects["scanner_profile"]=scanner;effects["scanner_source"]="paper";const Image normal=film_cpu::spectral(*source,film_cpu::Effects{effects},1,profile,data);effects["paper_profile"]=paper;
   if(extra>0){effects["interimage_amount"]=60;effects["silver_retention"]=20;effects["dye_fading"]=20;effects["paper_density_offset"]=.6;effects["print_illuminant"]="tungsten2856";effects["push_processing"]=1;}
   auto request=operation("spectral",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=profile.mono;
   const auto cpu=film_cpu::spectral(*source,film_cpu::Effects{effects},1,profile,data),gpu=compute(*source,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   double difference=0;
   for(size_t k=0;k<cpu.pixels.size();++k)for(int c=0;c<3;++c){const double x=film_cpu::rgb(cpu.pixels[k])[c];require(std::isfinite(x),"拷貝片含非有限值");require(std::abs(x-film_cpu::rgb(gpu.pixels[k])[c])<2e-4*std::max(1.,x),"電影拷貝片 CPU／GPU 不一致");if(!(extra>0))difference=std::max(difference,std::abs(x-film_cpu::rgb(normal.pixels[k])[c]));}
   if(!(extra>0))require(profile.reversal?difference==0:difference>.005,"拷貝片的適用範圍不符");
  }
  if(profile.reversal)continue;
  // 三層偏移歸零後只剩拷貝片自己的差異。
  auto even=profile;even.ev=film_cpu::V();even.gain=film_cpu::V(1);even.layer_curves.clear();even.revision.reset();
  Json effects=profile.defaults;effects["scanner_profile"]="off";effects["interimage_amount"]=0;effects["coupler_amount"]=0;effects["layer_response"]=0;effects["print_contrast"]=50;
  const bool balanced=std::string(stock)!="filmRedscale";
  for(const char *paper:{"cinema","cinemaPremier","cinemaEterna"}) {
   effects["paper_profile"]=paper;const Image print=film_cpu::spectral(grays,film_cpu::Effects{effects},1,even,data);const bool layered=std::string(paper)!="cinema"&&!profile.mono;
   for(size_t k=1;k<grays.width;++k)require(film_cpu::rgb(print.pixels[k]).y>=film_cpu::rgb(print.pixels[k-1]).y-1e-9,"拷貝片的階調沒有遞增");
   if(!balanced)continue;
   for(size_t k=0;k<grays.pixels.size();++k) {
    const auto x=film_cpu::rgb(print.pixels[k]);const double scene=film_cpu::rgb(grays.pixels[k]).y;
    if(std::abs(scene-.18)<1e-6)for(int c=0;c<3;++c)require(std::abs(x[c]/.18-1)<.02,"拷貝片的中灰改變");
    if(!layered)require(std::max({x.x,x.y,x.z})-std::min({x.x,x.y,x.z})<.012,"2383 或黑白片印出偏色");
    else if(scene>.5&&scene<.9)require(x.x<x.y&&x.z<x.y,"拷貝片的亮部沒有偏黃綠");
    else if(scene>.02&&scene<.06&&std::string(paper)=="cinemaEterna")require(x.x<x.y&&x.x<x.z,"3513DI 的暗部沒有偏青");
   }
  }
 }
 // 紅外線底片：CPU 與 GPU 一致；中性灰只依原廠建議感度少曝光，紅濾鏡下綠葉變亮、藍天變暗、膚色略亮；其他底片不受影響，強度與濾鏡濃度連續。
 for(const char *stock:{"filmHighSpeedInfrared","filmInfrared400","filmTriX400","original"}) {
  const auto found=data.profiles.find(stock);const film_cpu::Profile *profile=found==data.profiles.end()?nullptr:&found->second;const bool mono=profile&&profile->mono;
  for(const char *filter:{"none","yellow","orange","red","green"})for(double density:{0.,60.,100.})for(double strength:{.35,1.}) {
   const Json effects={{"monochrome_filter",filter},{"monochrome_filter_strength",density}};auto request=operation("lightScatter",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=mono;request["strength"]=strength;
   for(const Image *source:{&grays,&colorPatches}) {
    const auto cpu=film_cpu::light_scatter(*source,film_cpu::Effects{effects},strength,profile),gpu=compute(*source,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
    double difference=0;
    for(size_t k=0;k<cpu.pixels.size();++k)for(int c=0;c<3;++c){const double x=film_cpu::rgb(cpu.pixels[k])[c];require(std::isfinite(x)&&std::abs(x-film_cpu::rgb(gpu.pixels[k])[c])<=2e-5*std::max(1.,x),"紅外曝光 CPU／GPU 不一致");difference=std::max(difference,std::abs(x-(source==&grays&&profile&&profile->infrared?1+(profile->infrared->metering-1)*strength:1)*film_cpu::rgb(source->pixels[k])[c]));}
    if(source==&grays||!profile||!profile->infrared)require(difference<2e-6*8,"中性灰或其他底片被紅外曝光改變");
    else require(difference>.01,"紅外曝光沒有作用");
   }
  }
  if(!profile||!profile->infrared)continue;
  const auto exposure=[&](film_cpu::V color,const char *filter,double strength){return film_cpu::InfraredExposure(film_cpu::Effects{Json{{"monochrome_filter",filter},{"monochrome_filter_strength",100}}},strength,profile).light(color);};
  const film_cpu::V leaf(.05,.10,.03),sky(.20,.35,.75),skin(.55,.35,.25);
  require(exposure(leaf,"red",1)>.18,"綠葉沒有變亮");require(exposure(sky,"red",1)<.15,"藍天沒有變暗");
  require(exposure(sky,"none",1)>2*exposure(sky,"red",1),"沒有濾鏡時藍天應該較亮");require(exposure(skin,"red",1)>.40&&exposure(skin,"red",1)<.54,"膚色的紅外曝光不符");
 }
 // 底片過期：CPU 與 GPU 一致；0 年與不適用的底片相同；暗部抬高、中灰不變（幻燈片為抬高）、亮部幾乎不變。
 for(const char *stock:{"filmPortra400","filmProvia100F","filmTriX400","filmPolaroidSX70","original"}) {
  const auto found=data.profiles.find(stock);const film_cpu::Profile *profile=found==data.profiles.end()?nullptr:&found->second;const bool mono=profile&&profile->mono;
  for(double years:{0.,2.,30.}) {
   const Json effects={{"expired_years",years}};auto request=operation("emulsion",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=mono;
   const auto cpu=film_cpu::emulsion(grays,film_cpu::Effects{effects},Json::object(),1,mono,false,false,profile);
   const auto gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   double difference=0;
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c){const double x=film_cpu::rgb(cpu.pixels[k])[c],o=film_cpu::rgb(grays.pixels[k])[c];difference=std::max(difference,std::abs(x-o));require(std::abs(x-film_cpu::rgb(gpu.pixels[k])[c])<=1e-6*std::max(1.,x),"過期底片 CPU／GPU 不一致");}
   if(years==0||!profile||!profile->storage_fog){require(difference==0,"新片或不適用的底片被改變");continue;}
   for(int c=0;c<3;++c) {
    const auto ratio=[&](size_t k){return film_cpu::rgb(cpu.pixels[k])[c]/film_cpu::rgb(grays.pixels[k])[c];};
    require(ratio(4)>1.05*ratio(9),"過期底片的暗部沒有抬高");
    const double middle=film_cpu::rgb(grays.pixels[9])[c];
    if(!profile->reversal&&std::abs(middle-.18)<1e-3)require(std::abs(ratio(9)-1)<2e-3,"過期底片的中灰改變");
   }
  }
 }
 // 預先曝光：CPU 與 GPU 一致；暗部抬高，負片的中灰亮度不變，黑白片不分補光顏色，數位風格不受影響。
 for(const char *stock:{"filmPortra400","filmAgfacolor","filmCyanotype","filmProvia100F","filmTriX400","filmPolaroidSX70","original"}) {
  const auto found=data.profiles.find(stock);const film_cpu::Profile *profile=found==data.profiles.end()?nullptr:&found->second;const bool mono=profile&&profile->mono;
  for(double color:{-100.,0.,70.})for(double years:{0.,20.}) {
   const Json effects={{"flash_exposure",25},{"flash_color",color},{"expired_years",years}};auto request=operation("emulsion",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=mono;
   const auto cpu=film_cpu::emulsion(grays,film_cpu::Effects{effects},Json::object(),1,mono,false,false,profile);
   const auto gpu=compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   const auto luminance=[](const Pixel &p){return .2126729*p.r+.7151522*p.g+.0721750*p.b;};
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<=1e-6*std::max(1.,film_cpu::rgb(cpu.pixels[k])[c]),"預先曝光 CPU／GPU 不一致");
   if(!profile){require(cpu.pixels[4].r==grays.pixels[4].r,"數位風格受預先曝光影響");continue;}
   require(luminance(cpu.pixels[4])>1.5*luminance(grays.pixels[4]),"預先曝光的暗部沒有抬高");
   if(mono)require(cpu.pixels[4].r==cpu.pixels[4].b,"黑白片的補光有顏色");
   if(years==0&&std::abs(luminance(grays.pixels[9])-.18)<1e-3)require(std::abs(luminance(cpu.pixels[9])/luminance(grays.pixels[9])-(profile->viewed_directly?1.25:1))<2e-3,"預先曝光後的中灰不符");
  }
 }
 // 漏光：CPU 與 GPU 一致；光由指定的邊緣進來、往畫面內減弱，彩色底片偏紅，黑白與即影即有不帶顏色；裁切後留在原處，數位風格不受影響。
 {
  Image gray(90,60);std::fill(gray.pixels.begin(),gray.pixels.end(),Pixel{.05f,.05f,.05f,1});
  for(const char *stock:{"filmPortra400","filmProvia100F","filmTriX400","filmPolaroidSX70","original"})for(double position:{0.,90.,235.}) {
   const auto found=data.profiles.find(stock);const film_cpu::Profile *profile=found==data.profiles.end()?nullptr:&found->second;const bool mono=profile&&profile->mono;
   Json effects={{"light_leak",60},{"light_leak_position",position},{"light_leak_spread",35}};auto request=operation("emulsion",Json::object());request["effects"]=effects;request["stock"]=stock;request["monochrome"]=mono;
   const auto cpu=film_cpu::emulsion(gray,film_cpu::Effects{effects},Json::object(),1,mono,false,false,profile);
   const auto gpu=compute(gray,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   for(size_t k=0;k<gray.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<=2e-5*std::max(1.,film_cpu::rgb(cpu.pixels[k])[c]),"漏光 CPU／GPU 不一致");
   if(!profile){require(cpu.pixels[89].r==gray.pixels[89].r,"數位風格受漏光影響");continue;}
   if(position==90) {
    const Pixel edge=cpu.pixels[30*90+89],inside=cpu.pixels[30*90+60],far=cpu.pixels[30*90];
    require(edge.r>2&&edge.r>3*inside.r&&inside.r>far.r&&far.r<.06f,"漏光的位置或減弱不符");
    require(profile->red_nearest_base?edge.r>4*edge.g&&edge.g>5*edge.b:std::abs(edge.r-edge.b)<1e-5f*edge.r,"漏光的顏色不符");
   }
   effects["_frame_width"]=90;effects["_frame_height"]=60;effects["_origin_x"]=50;effects["_origin_y"]=20;
   Image part(40,30);std::fill(part.pixels.begin(),part.pixels.end(),gray.pixels[0]);
   const auto cropped=film_cpu::emulsion(part,film_cpu::Effects{effects},Json::object(),1,mono,false,false,profile);
   for(size_t y=0;y<30;++y)for(size_t x=0;x<40;++x)require(std::abs(cropped.pixels[y*40+x].r-cpu.pixels[(y+10)*90+x+50].r)<1e-6f,"裁切後漏光移位");
  }
 }
 // 中途曝光：CPU 與 GPU 一致；最暗處反轉得比谷底亮，中灰以上不變，其他片種與強度 0 不受影響。
 for(const char *stock:{"filmSolarization","filmFP4"})for(double strength:{0.,.5,1.}) {
  const auto &profile=data.profiles.at(stock);const bool applies=profile.second_exposure&&strength>0;
  auto request=operation("emulsion",Json::object());request["effects"]=Json::object();request["stock"]=stock;request["monochrome"]=true;request["strength"]=strength;
  // 不同灰階互相隔開，擴散光不影響這裡要看的曲線。
  for(size_t k=0;k<grays.pixels.size();++k) {
   Image flat(8,8);std::fill(flat.pixels.begin(),flat.pixels.end(),grays.pixels[k]);
   const auto cpu=film_cpu::emulsion(flat,film_cpu::Effects{Json::object()},Json::object(),strength,true,false,false,&profile);
   const auto gpu=compute(flat,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
   const double x=cpu.pixels[27].g,o=flat.pixels[27].g,level=.2126729*flat.pixels[27].r+.7151522*o+.0721750*flat.pixels[27].b;
   require(std::abs(x-gpu.pixels[27].g)<=2e-6*std::max(1.,x),"中途曝光 CPU／GPU 不一致");
   if(!applies)require(std::abs(x-o)<1e-7,"中途曝光的適用範圍不符");
   else {
    if(level>.3)require(std::abs(x-o)<1e-4,"中途曝光改變了亮部");
    if(level<.002)require(x>.2*strength,"最暗處沒有反轉");
   }
  }
 }
 // 拍攝光線：CPU 與 GPU 一致；正值偏暖、負值偏藍，0 與不適用的片種完全不變。
 for(const char *stock:{"filmPortra400","filmVision500T","filmProvia100F","filmEktachrome64T","filmPolaroidSX70","filmAutochrome","filmTriX400","filmAerochrome"}) {
  const auto &profile=data.profiles.at(stock);
  const auto render=[&](double light,bool device) {
   auto request=operation("spectral",Json::object());request["stock"]=stock;request["monochrome"]=profile.mono;request["effects"]={{"scanner_profile","reference"},{"layer_calibration",100}};
   if(light!=0)request["effects"]["taking_light"]=light;
   return device?compute(grays,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{}):film_cpu::spectral(grays,film_cpu::Effects{request["effects"]},1,profile,data);
  };
  const auto plain=render(0,false);
  for(double light:{-100.,-40.,100.}) {
   const auto cpu=render(light,false),gpu=render(light,true);
   for(size_t k=0;k<grays.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<=2e-4*std::max(1.,film_cpu::rgb(cpu.pixels[k])[c]),"拍攝光線 CPU／GPU 不一致");
   const auto &before=plain.pixels[9],&after=cpu.pixels[9];
   if(!profile.taking_light){require(before.r==after.r&&before.g==after.g&&before.b==after.b,"不適用的底片受拍攝光線影響");continue;}
   const double change=(after.r/after.b)/(before.r/before.b);
   // SX-70 的彩度設定最低，偏色也最小。
   require(light>0?change>1.2:change<(light<-50?.8:.95),(std::string("拍攝光線的偏色方向不符：")+stock).c_str());
  }
 }
 // 色彩修訂：CPU 與 GPU 一致；0 與沒有修訂的片種完全不變，Gold 200 的中灰不再那麼黃，Portra 160 的掃描彩度提高。
 for(const char *stock:{"filmPortra160","filmPortra800","filmGold200","filmPolaroidSX70","filmVision500T","filmEktar100","filmFP4","filmDelta3200","filmHP5"}) {
  const auto &profile=data.profiles.at(stock);
  auto colors=grays;colors.pixels[4]={.40f,.12f,.06f,1};colors.pixels[5]={.10f,.20f,.45f,1};
  const auto render=[&](double revision,double interimage,bool device) {
   auto request=operation("spectral",Json::object());request["stock"]=stock;request["monochrome"]=profile.mono;request["effects"]={{"scanner_profile","reference"},{"layer_calibration",100}};
   if(interimage>0)request["effects"]["interimage_amount"]=interimage;
   if(revision>=0)request["effects"]["color_revision"]=revision;
   return device?compute(colors,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{}):film_cpu::spectral(colors,film_cpu::Effects{request["effects"]},1,profile,data);
  };
  const auto same=[](const Image &a,const Image &b){for(size_t k=0;k<a.pixels.size();++k)if(a.pixels[k].r!=b.pixels[k].r||a.pixels[k].g!=b.pixels[k].g||a.pixels[k].b!=b.pixels[k].b)return false;return true;};
  const auto plain=render(-1,0,false),revised=render(100,0,false);
  require(same(plain,render(0,0,false)),"色彩修訂 0 改變了影像");
  require(same(plain,revised)==!profile.revision.has_value(),(std::string("色彩修訂的適用範圍不符：")+stock).c_str());
  for(double interimage:{0.,75.})for(double revision:{40.,100.}) {
   const auto cpu=render(revision,interimage,false),gpu=render(revision,interimage,true);
   for(size_t k=0;k<colors.pixels.size();++k)for(int c=0;c<3;++c)require(std::abs(film_cpu::rgb(cpu.pixels[k])[c]-film_cpu::rgb(gpu.pixels[k])[c])<=2e-4*std::max(1.,film_cpu::rgb(cpu.pixels[k])[c]),"色彩修訂 CPU／GPU 不一致");
  }
  if(std::string(stock)=="filmGold200")require(revised.pixels[9].r/revised.pixels[9].b<.97*plain.pixels[9].r/plain.pixels[9].b,"Gold 200 的中灰仍偏黃");
  if(std::string(stock)=="filmPortra160")require(revised.pixels[4].r/revised.pixels[4].b>1.1*plain.pixels[4].r/plain.pixels[4].b,"Portra 160 的掃描彩度沒有提高");
 }
 // 底片顆粒特性：CPU 與 GPU 一致；彩色片三層獨立但亮度顆粒與平均不變，黑白片的顆粒移向亮部，數位風格不變。
 for(const char *stock:{"filmVision500T","filmEktachrome100","filmTriX400","original"}) {
  const auto found=data.profiles.find(stock);const film_cpu::Profile *profile=found==data.profiles.end()?nullptr:&found->second;const bool mono=profile && profile->mono;
  double spread[2][3]={};
  for(int zone=0;zone<3;++zone) {
   const double level[]={.02,.18,1.2};const auto flat=[&]{Image image(300,200);for(auto &p:image.pixels)p=film_cpu::pixel(film_cpu::V(level[zone]),1);return image;}();
   film_cpu::V mean[2];double correlation[2]={};
   for(int i=0;i<2;++i) {
    const Json adjustment={{"grain",40}},effects={{"grain_size",2},{"grain_chroma",22},{"film_grain",i*100}};
    auto request=operation("emulsion",adjustment);request["effects"]=effects;request["stock"]=stock;request["monochrome"]=mono;
    const auto cpu=film_cpu::emulsion(flat,film_cpu::Effects{effects},adjustment,1,mono,false,false,profile);
    const auto gpu=compute(flat,{{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",request}}})}},{});
    // 晶體剛好落在格線上時捨入方向可能不同，以平均差判定。
    double difference=0;film_cpu::V sum(0),square(0),cross(0);double light=0,light2=0;const double count=double(flat.pixels.size());
    for(size_t k=0;k<flat.pixels.size();++k) {
     const auto v=film_cpu::rgb(cpu.pixels[k])/level[zone],g=film_cpu::rgb(gpu.pixels[k])/level[zone];
     for(int c=0;c<3;++c)difference+=std::abs(v[c]-g[c])/3;
     sum+=v;square+=v*v;cross+=v*film_cpu::V(v.y,v.z,v.x);const double y=film_cpu::dot(v,film_cpu::V(.2126,.7152,.0722));light+=y;light2+=y*y;
    }
    mean[i]=sum/count;spread[i][zone]=std::sqrt(std::max(0.,light2/count-light/count*(light/count)));
    const auto deviation=[&](int c){return std::sqrt(std::max(1e-12,square[c]/count-mean[i][c]*mean[i][c]));};
    for(int c=0;c<3;++c){const int n=(c+1)%3;correlation[i]=std::max(correlation[i],(cross[c]/count-mean[i][c]*mean[i][n])/(deviation(c)*deviation(n)));}
    require(difference/count<2e-4,"底片顆粒 CPU／GPU 不一致");
    for(int c=0;c<3;++c)require(std::abs(mean[i][c]-1)<.02,"底片顆粒改變平均亮度或顏色");
   }
   std::cout<<"film grain "<<stock<<" zone="<<zone<<" sigma="<<spread[0][zone]<<"/"<<spread[1][zone]<<" correlation="<<correlation[0]<<"/"<<correlation[1]<<std::endl;
   if(!profile)require(spread[0][zone]==spread[1][zone],"數位風格不應受底片顆粒影響");
   else if(!mono) {
    require(std::abs(spread[1][zone]/spread[0][zone]-1)<.06,"三層獨立後亮度顆粒改變");
    require(correlation[0]>.9 && correlation[1]<.15,"三層顆粒沒有獨立");
   }
  }
  if(mono)require(spread[0][0]>spread[0][2]*1.6 && spread[1][2]>spread[1][0]*1.6 && std::abs(spread[1][1]/spread[0][1]-1)<.02,"黑白顆粒沒有隨銀密度增加");
 }
 // 在同一外部遮罩下直接比較新柔膚／美白，避免配方或 SDR 匯出掩蓋差異。
 Image skinSource(256,64),skinMask(256,64);
 for(size_t y=0;y<skinSource.height;++y)for(size_t x=0;x<skinSource.width;++x) {
  double detail=.06*std::sin(2*3.141592653589793*x/16)+(x%2==0?.012:-.012);
  double alpha=x<16?double(x%4)/3:1.;
  film_cpu::V color=x<128?film_cpu::V(.457,.234,.162):film_cpu::V(.12,.08,.06);
  if(y<8)color=film_cpu::V(2,.8,.3);
  if(y>55)color=film_cpu::V(-.02,.2,.1);
  skinSource.pixels[y*skinSource.width+x]=film_cpu::pixel(color*std::exp2(detail)*alpha,alpha);
  skinMask.pixels[y*skinSource.width+x]=film_cpu::pixel(film_cpu::V(x<8?0:(x<16?.5:1)),1);
 }
 double skinMaximum=0;int skinCases=0;
 for(int revision:{0,1,2})for(int smoothing:{0,50,100})for(int whitening:{0,50,100}) {
  Json adjustment={{"skinSmoothing",smoothing},{"skinWhitening",whitening}};
  Json external={{"schema",1},{"stage","external"},{"input",0}};
  auto request=operation("skinEnhancement",adjustment);request["effects"]={{"effects_revision",revision}};
  Json plan={{"schema",2},{"nodes",Json::array({
    {{"source",0},{"operation",external}},
    {{"source",0},{"secondary",1},{"operation",request}}})}};
  auto cpu=film_cpu::skin_enhance(skinSource,skinMask,adjustment,1,data,revision>=1,revision>=2),gpu=compute(skinSource,plan,{skinMask});
  double maximum=0;
  for(size_t i=0;i<skinSource.pixels.size();++i) {
   require(gpu.pixels[i].a==skinSource.pixels[i].a,"自然柔膚／美白改變 alpha");
   for(int c=0;c<3;++c) {
    double error=std::abs(film_cpu::rgb(cpu.pixels[i])[c]-film_cpu::rgb(gpu.pixels[i])[c]);maximum=std::max(maximum,error);
    if(skinMask.pixels[i].r==0)require(film_cpu::rgb(gpu.pixels[i])[c]==film_cpu::rgb(skinSource.pixels[i])[c],"GPU 改變遮罩外像素");
   }
  }
  std::cout<<"natural skin revision="<<revision<<" smoothing="<<smoothing<<" whitening="<<whitening<<" max="<<maximum<<std::endl;
  require(maximum<.0001,"自然柔膚／美白 CPU 與 GPU 不一致");skinMaximum=std::max(skinMaximum,maximum);++skinCases;
 }
 // 第二版的曝光、亮度、對比、HDR 與彩度：CPU 與 GPU 一致；亮度與對比不推動白點，提高曝光不超出白點。
 {
  Image scene(320,200);
  for(size_t y=0;y<scene.height;++y)for(size_t x=0;x<scene.width;++x) {
   const double level=std::exp2(-10+10.*x/(scene.width-1)),texture=1+.08*std::sin(x*.9)*std::cos(y*.7);
   const film_cpu::V tint[]={film_cpu::V(1),film_cpu::V(1,.62,.45),film_cpu::V(.35,.6,1),film_cpu::V(.95,.08,.05)};
   scene.pixels[y*scene.width+x]=film_cpu::pixel(tint[y*4/scene.height]*std::min(1.,level*(y%50<10?1:texture)),1);
  }
  const Json cases[]={{{"exposure",30}},{{"exposure",-40}},{{"highlightExposure",-100}},{{"shadowExposure",100}},{{"midtoneExposure",25},{"highlightExposure",-40},{"shadowExposure",50}},
   {{"contrast",100}},{{"contrast",-60},{"brightness",80}},{{"brightness",0}},{{"hdrAmount",100}},{{"vibrance",100}},{{"vibrance",-60},{"saturation",80}}};
  for(auto adjustment:cases) {
   adjustment["filmEffects"]={{"effects_revision",2}};
   Image cpu=film_cpu::digital_exposure(scene,adjustment,1,true,true);
   cpu=film_cpu::local_tone(std::move(cpu),adjustment,1,false);cpu=film_cpu::lab_adjustment(std::move(cpu),adjustment);
   auto range=adjustment;range["brightness"]=50;range["contrast"]=0;cpu=film_cpu::local_tone(std::move(cpu),range,1,true);
   Json nodes=Json::array();
   for(const char *stage:{"digitalExposure","tone","labColor","hdr"}) {
    auto request=operation(stage,adjustment);request["effects"]=adjustment["filmEffects"];request["displayReferred"]=true;request["exposureShoulder"]=true;
    nodes.push_back({{"source",nodes.size()},{"operation",request}});
   }
   const auto gpu=compute(scene,{{"schema",2},{"nodes",nodes}},{});double maximum=0;
   for(size_t i=0;i<scene.pixels.size();++i)for(int c=0;c<3;++c)maximum=std::max(maximum,std::abs(film_cpu::rgb(cpu.pixels[i])[c]-film_cpu::rgb(gpu.pixels[i])[c]));
   std::cout<<"refined edit "<<adjustment.dump().substr(0,90)<<" max="<<maximum<<std::endl;
   require(maximum<5e-4,"第二版數位修圖 CPU 與 GPU 不一致");
  }
 }
 Image coverage(35,16);const double alphas[]={0,.001,.1,.5,1};const film_cpu::V color(.4,.25,.12);
 for(size_t y=0;y<coverage.height;++y)for(size_t x=0;x<coverage.width;++x){double a=alphas[x/7];coverage.pixels[y*coverage.width+x]=film_cpu::pixel(color*a,a);}
 for(double amount:{.25,.5,1.}) {
  auto cpu=film_cpu::denoise(coverage,amount),gpu=compute(coverage,operation("denoise",{{"denoise",100}},amount),{});
  for(size_t i=0;i<coverage.pixels.size();++i) {
   require(gpu.pixels[i].a==coverage.pixels[i].a,"GPU 降噪改變覆蓋率");
   for(int c=0;c<3;++c){double value=film_cpu::straight(gpu.pixels[i])[c];require(std::abs(value-(gpu.pixels[i].a>0?color[c]:0))<1e-5,"GPU 透明邊緣降噪偏色");require(std::abs(value-film_cpu::straight(cpu.pixels[i])[c])<1e-5,"加權降噪 CPU／GPU 不一致");}
  }
 }
 for(double alpha:{.001,.25,1.})for(double value:{0.,1e-8,1e-7,1e-6,1e-5,.18,1.,2.}) {
  Image flat(32,16);for(auto &p:flat.pixels)p=film_cpu::pixel(film_cpu::V(value*alpha),alpha);
  Json adjustment={{"hdrAmount",100}};auto cpu=film_cpu::local_tone(flat,adjustment,1,true),gpu=compute(flat,operation("hdr",adjustment),{});
  double out=film_cpu::straight(gpu.pixels[8*32+16]).x,expected=film_cpu::straight(cpu.pixels[8*32+16]).x;
  require(gpu.pixels[0].a==flat.pixels[0].a,"GPU HDR 改變覆蓋率");
  require(std::abs(out-expected)<std::max(3e-11,value*1e-4),"HDR 極暗階調 CPU／GPU 不一致");
  if(value==0)require(out==0,"GPU HDR 抬升固定黑位");
  if(value>0 && value<=1e-5)require(std::abs(out-1.52*value)<value*.001+3e-11,"GPU HDR 原點斜率不正確");
 }
 for(const auto *style:{"original","filmEktachrome100"}) {
  Json adjustment={{"shadowIntensity",65},{"midtoneIntensity",65},{"highlightIntensity",65}};
  Image opaque(32,16);for(auto &p:opaque.pixels)p=film_cpu::pixel(color,1);
  auto reference=film_cpu::tone_zones(opaque,adjustment,1,false,style,data);
  for(double alpha:{.001,.25,.5,1.}) {
   Image partial=opaque;for(auto &p:partial.pixels)p=film_cpu::pixel(color*alpha,alpha);
   auto request=operation("toneZones",adjustment);request["style"]=style;
   auto cpu=film_cpu::tone_zones(partial,adjustment,1,false,style,data),gpu=compute(partial,request,{});
   for(size_t i=0;i<partial.pixels.size();++i) {
    require(gpu.pixels[i].a==partial.pixels[i].a,"分區調色改變 alpha");
    for(int c=0;c<3;++c){double expected=film_cpu::straight(reference.pixels[i])[c];require(std::abs(film_cpu::straight(cpu.pixels[i])[c]-expected)<1e-5,"CPU 分區調色依賴 alpha");require(std::abs(film_cpu::straight(gpu.pixels[i])[c]-expected)<1e-5,"GPU 分區調色依賴 alpha");}
   }
  }
 }
 auto reduced=film_cpu::denoise(source,1);double before=0,after=0;for(size_t y=10;y<85;++y)for(size_t x=10;x<110;++x){size_t i=y*width+x;before+=std::pow(source.pixels[i].r-source.pixels[i-1].r,2);after+=std::pow(reduced.pixels[i].r-reduced.pixels[i-1].r,2);}require(after<before*.5,"降噪未降低高頻噪聲");
 auto noBlur=film_cpu::background_blur(source,subject,depth,0,true);require(noBlur.pixels.size()==source.pixels.size() && std::memcmp(noBlur.pixels.data(),source.pixels.data(),source.pixels.size()*sizeof(Pixel))==0,"零強度仍套用散景");
 bool focus=false;auto mask=filmdevelop::depth_blur_mask(subject,depth,.8,&focus);require(focus && mask.pixels[height/2*width+width/2].r==0,"景深焦平面未保持清晰");
 auto blurred=film_cpu::background_blur(source,subject,mask,.8,focus);require(std::abs(blurred.pixels[height/2*width+width/2].r-source.pixels[height/2*width+width/2].r)<1e-6,"主體中心被模糊");
 // 第二版的散景：背景燈點模糊成均勻的圓，不會拆成點陣；CPU 與 GPU 一致。寬度讓圓盤半徑分別落在不縮小與縮小的範圍。
 for(size_t wide:{size_t(1024),size_t(3000)}) {
  Image night(wide,400),nobody(wide,400),far(wide,400);for(auto &p:night.pixels)p={.02f,.02f,.02f,1};for(auto &p:nobody.pixels)p={0,0,0,1};for(auto &p:far.pixels)p={1,1,1,1};
  for(size_t y=195;y<205;++y)for(size_t x=wide/2-5;x<wide/2+5;++x)night.pixels[y*wide+x]={30,20,10,1};
  Json request=operation("backgroundBlur",{{"backgroundBlur",80}});request["effects"]={{"effects_revision",2}};request["focusedDepth"]=false;
  Json first={{"schema",1},{"stage","external"},{"input",0}},second=first;second["input"]=1;
  Json plan={{"schema",2},{"nodes",Json::array({{{"source",0},{"operation",first}},{{"source",0},{"operation",second}},{{"source",0},{"secondary",1},{"tertiary",2},{"operation",request}}})}};
  auto cpu=film_cpu::background_blur(night,nobody,far,.8,false,true),gpu=compute(night,plan,{nobody,far});
  double difference=0;for(size_t i=0;i<cpu.pixels.size();++i)difference=std::max(difference,double(std::abs(cpu.pixels[i].r-gpu.pixels[i].r)));
  require(difference<.0005,"散景 CPU 與 GPU 不一致");
  const double radius=.8*24*wide/1024.;double low=1e9,high=0;
  for(int y=-int(radius*.6);y<=int(radius*.6);++y)for(int x=-int(radius*.6);x<=int(radius*.6);++x)if(x*x+y*y<radius*radius*.36){double v=cpu.pixels[size_t(200+y)*wide+size_t(long(wide)/2+x)].r;low=std::min(low,v);high=std::max(high,v);}
  require(low>.03 && high<low*1.05,"散景燈點不均勻");
 }
 for(const auto &frame:{"whitePaperThin","whitePaperWide","whitePaperPolaroid","blackLine","filmStrip","cleanInset","film35"}){
  auto a=neutral;a["frameEnabled"]=true;a["frameStyle"]=frame;auto framed=filmdevelop::decorate(source,a);filmdevelop::FrameGeometry expected(width,height,a);require(framed.width==expected.width && framed.height==expected.height,"外框尺寸不符");require(framed.width>width && framed.height>height,"外框未增加畫布");
  // 新計算的外框寬度取整數像素，照片內容必須與加框前逐像素相同；半透明處會露出底紙，不比較。
  a["filmEffects"]["effects_revision"]=2;framed=filmdevelop::decorate(source,a);filmdevelop::FrameGeometry whole(width,height,a);
  for(size_t y=0;y<height;++y)for(size_t x=0;x<width;++x){const auto &p=framed.pixels[(size_t(whole.top)+y)*framed.width+size_t(whole.left)+x],&q=source.pixels[y*width+x];if(q.a==1)require(std::abs(p.r-q.r)<1e-6 && std::abs(p.g-q.g)<1e-6 && std::abs(p.b-q.b)<1e-6,"外框改變了照片內容");}}
 for(const auto &date:{"numeric","slash","compact","japanese","dateBack"}){auto a=neutral;a["dateEnabled"]=true;a["dateStyle"]=date;auto stamped=filmdevelop::decorate(source,a);require(stamped.width==width && stamped.height==height,"日期改變畫布尺寸");double change=0;for(size_t i=0;i<source.pixels.size();++i)change+=std::abs(stamped.pixels[i].r-source.pixels[i].r);require(change>.01,"日期沒有顯示");}
 {
  // 印字日期由宿主傳入：同一天的結果固定，不同日期不同，不合法的日期拒絕。
  auto a=neutral;a["dateEnabled"]=true;a["dateStyle"]="dateBack";
  auto stamp=[&](const std::string &day){return filmdevelop::decorate(source,a,nullptr,day);};
  auto differs=[](const Image &x,const Image &y){double sum=0;for(size_t i=0;i<x.pixels.size();++i)sum+=std::abs(x.pixels[i].r-y.pixels[i].r);return sum>.01;};
  require(!differs(stamp("1998-12-31"),stamp("1998-12-31")) && differs(stamp("1998-12-31"),stamp("1998-12-30")) && differs(stamp("1987-07-04"),stamp("1987-07-24")),"印字日期沒有採用傳入的日期");
  for(const auto &bad:{"1998-02-30","1998-13-01","98-12-31","","1998-12-31T"}){bool rejected=false;try{stamp(bad);}catch(const std::invalid_argument &){rejected=true;}require(rejected,"未拒絕不合法的日期");}
  // 35 mm 底片：齒孔在長邊兩側、每格 8 孔，片寬與畫面短邊為 35：24。
  for(bool tall:{false,true}) {
   const size_t w=tall?480:720,h=tall?720:480;Image photo(w,h);std::fill(photo.pixels.begin(),photo.pixels.end(),Pixel{.2f,.2f,.2f,1});
   auto b=neutral;b["frameEnabled"]=true;b["frameStyle"]="film35";b["filmEffects"]["effects_revision"]=3;const auto framed=filmdevelop::decorate(photo,b);
   require((tall?framed.width:framed.height)==700 && (tall?framed.height:framed.width)==760,"35 mm 底片尺寸不符");
   const size_t length=tall?framed.height:framed.width;
   for(size_t across:{size_t(20*(2.01+1.397)),size_t(700-20*(2.01+1.397))}){int holes=0;bool inside=false;
    for(size_t at=0;at<length;++at){const bool lit=(tall?framed.pixels[at*framed.width+across]:framed.pixels[across*framed.width+at]).r>.4;holes+=lit && !inside;inside=lit;}
    require(holes==8,"35 mm 底片齒孔數量不符");}
  }
 }
 // 重複曝光：兩次的光量在感光前相加。同一張疊兩次等於單次曝光；兩張交換、比例互換的結果相同。
 {
  constexpr size_t w=120,h=80;Image first(w,h),other(w,h),black(w,h),white(w,h);
  for(size_t y=0;y<h;++y)for(size_t x=0;x<w;++x) {
   first.pixels[y*w+x]={float(x)/w*.95f,float(y)/h*.95f,.3f,1};other.pixels[y*w+x]={y<h/2?.9f:.02f,x<w/3?.8f:.05f,.1f,1};
   black.pixels[y*w+x]={0,0,0,1};white.pixels[y*w+x]={1,1,1,1};
  }
  auto second=[](const Image &image,double share){filmdevelop::SecondExposure value;value.image=&image;value.share=share;return value;};
  auto distance=[](const Image &p,const Image &q){double most=0;for(size_t i=0;i<p.pixels.size();++i){const auto a=film_cpu::rgb(p.pixels[i]),b=film_cpu::rgb(q.pixels[i]);for(int c=0;c<3;++c)most=std::max(most,std::abs(a[c]-b[c]));}return most;};
  require(distance(filmdevelop::expose_twice(first,second(first,.4),false),first)<1e-5,"同一張疊兩次應等於單次曝光");
  require(distance(filmdevelop::expose_twice(first,second(other,.3),false),filmdevelop::expose_twice(other,second(first,.7),false))<1e-5,"兩次曝光的順序不應影響結果");
  require(distance(filmdevelop::expose_twice(first,second(other,0),false),first)==0,"比例為 0 時應維持原片");
  // 沒有光的第二次曝光不會加亮；場景線性的主照片因此剛好剩下一半。
  for(const auto &p:filmdevelop::expose_twice(white,second(black,.5),true).pixels)require(std::abs(p.r-.5f)<1e-6,"場景線性的比例不符");
  for(const auto &p:filmdevelop::expose_twice(black,second(white,.5),true).pixels)require(p.r>1.9f && p.r<2.1f,"圖檔純白換算為場景亮度時超出 RAW 的範圍");
  // 放大兩倍後，位置 +1 露出第二張的左側與下側；翻轉後改為右側。
  auto moved=second(other,1);moved.scale=2;moved.x=1;moved.y=1;
  auto placed=filmdevelop::expose_twice(black,moved,false);
  require(placed.pixels[5*w+5].r<.1f && placed.pixels[5*w+5].g>.7f,"第二張的位置方向不符");
  moved.mirror=true;placed=filmdevelop::expose_twice(black,moved,false);require(placed.pixels[5*w+5].g<.1f,"第二張的翻轉方向不符");
  // 縮小後的邊緣不得混入黑邊。
  Image large(w*3+1,h*3+2);std::fill(large.pixels.begin(),large.pixels.end(),Pixel{.5f,.5f,.5f,1});
  for(const auto &p:filmdevelop::expose_twice(black,second(large,1),false).pixels)require(std::abs(p.r-.5f)<1e-4f && p.a==1,"第二張的邊緣不完整");
  for(const auto &style:{"original","filmPortra400","filmTriX400"}) {
   filmdevelop::contract::RenderJob job;job.recipe.style=style;job.recipe.adjustment=catalog.at(style);job.recipe.adjustment["cropAspectRatio"]="oneOne";job.recipe.adjustment["cropRotation"]=7;job.recipe.adjustment["devignette"]=40;job.preview=true;job.previewMaxPixel=2048;
   const auto exposure=second(other,.5);
   const auto cpu=filmdevelop::render_style(first,first,job,neutral,mono,data,{},{},nullptr,nullptr,nullptr,false,&exposure),gpu=filmdevelop::render_style(first,first,job,neutral,mono,data,compute,{},nullptr,nullptr,nullptr,false,&exposure);
   const auto single=filmdevelop::render_style(first,first,job,neutral,mono,data);
   require(distance(cpu,gpu)<.003,"重複曝光的 CPU 與 GPU 不一致");require(distance(cpu,single)>.1,"第二張沒有作用");
  }
 }
 std::cout<<Json{{"passed",true},{"cases",report},{"naturalSkinCases",skinCases},{"naturalSkinMaxError",skinMaximum},{"denoiseEnergyRatio",after/before},{"fadeCases",21},{"underexposedSkinCases",4},{"coverageDenoiseCases",3},{"hdrToeCases",24},{"toneZoneAlphaCases",8},{"frameCases",7},{"dateCases",5}}.dump()<<std::endl;
 return 0;
}catch(const std::exception &e){std::cerr<<e.what()<<std::endl;return 1;}}
