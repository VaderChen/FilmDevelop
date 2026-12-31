namespace photocore::vk {
using namespace film_cpu;
Surface Pipeline::box_mean(Surface input,int radius) {
    radius=std::clamp(radius,1,64);
    std::vector<float> weights(size_t(radius)+2,1.f/float(2*radius+1));weights[0]=float(radius);
    auto scratch=context.create(input.width,input.height),out=context.create(input.width,input.height);
    context.dispatch(3,input,input,input,scratch,scratch,weights,table,0,"skin-box-x");
    context.dispatch(3,scratch,scratch,scratch,out,out,weights,table,1,"skin-box-y");return out;
}
Surface Pipeline::refine_mask(Surface image,Surface raw,double radius,double epsilon) {
    auto binary=[&](unsigned op,Surface a,Surface b,const std::vector<float> &params={}){auto out=context.create(a.width,a.height);context.dispatch(op,a,b,b,out,out,params,table,0,"skin-mask");return out;};
    auto guide=binary(57,image,raw);raw={};
    double scale=std::min(1.,1024./std::max(image.width,image.height));
    auto sampled=resample(guide,std::max(1L,std::lround(image.width*scale)),std::max(1L,std::lround(image.height*scale)));guide={};
    int r=int(std::clamp(std::round(radius*scale),1.,64.));
    auto mean=box_mean(sampled,r),diagonal=box_mean(unary(27,sampled,{},"skin-diagonal"),r),cross=box_mean(unary(58,sampled,{},"skin-cross"),r),correlation=box_mean(unary(59,sampled,{},"skin-correlation"),r);sampled={};
    diagonal=binary(60,diagonal,mean,{float(epsilon)});cross=binary(61,cross,mean);correlation=binary(62,correlation,mean);
    auto slope=context.create(mean.width,mean.height);
    context.dispatch(63,diagonal,cross,correlation,slope,slope,{float(epsilon)},table,0,"skin-mask-slope");diagonal={};cross={};correlation={};
    auto intercept=binary(64,mean,slope);mean={};
    slope=resample(box_mean(slope,r),image.width,image.height);intercept=resample(box_mean(intercept,r),image.width,image.height);
    auto out=context.create(image.width,image.height);context.dispatch(65,image,slope,intercept,out,out,{},table,0,"skin-mask-reconstruct");return out;
}
Surface Pipeline::skin_mask(Surface image,Surface person,bool revised,bool refined_) {
    auto raw=unary(56,image,{revised?1.f:0.f,refined_?1.f:0.f},"skin-mask-raw");
    if(person.buffer){auto out=context.create(image.width,image.height);context.dispatch(70,raw,person,person,out,out,{},table,0,"skin-subject-mask");raw=out;}
    auto refined=refine_mask(image,raw,std::max(2.,4*std::max(std::min(image.width,image.height)/1600.,.5)),.0004);
    auto out=context.create(image.width,image.height);context.dispatch(86,refined,raw,raw,out,out,{},table,0,"skin-mask-protection");return out;
}
Surface Pipeline::smooth_channels(Surface image,double radius,double epsilon) {
    int r=int(std::clamp(std::round(radius),1.,64.));auto prepared=unary(66,image,{},"skin-weighted-input");
    auto mean=box_mean(prepared,r),square=box_mean(unary(83,prepared,{},"skin-square"),r);prepared={};
    auto a=context.create(image.width,image.height),b=context.create(image.width,image.height);
    context.dispatch(84,mean,square,mean,a,b,{float(epsilon)},table,0,"skin-smoothing-coefficients");mean={};square={};
    a=box_mean(a,r);b=box_mean(b,r);auto out=context.create(image.width,image.height);
    context.dispatch(67,image,a,b,out,out,{},table,0,"skin-smooth");return out;
}
Surface Pipeline::denoise(Surface image,double amount,bool revised,double frame) {
    if(!revised)return smooth_channels(image,2,std::pow(amount*.08,2));
    // 先轉成近似等量雜訊的平方根編碼，見 PhotoNoiseProcessor.swift。
    const DenoiseSettings setting(amount,double(std::max(image.width,image.height))/frame);
    auto encoded=unary(98,std::move(image),{float(DenoiseSettings::chroma)},"denoise-encode");
    return unary(99,smooth_channels(std::move(encoded),setting.radius,setting.epsilon),{float(DenoiseSettings::chroma)},"denoise-decode");
}
Surface Pipeline::skin_enhance(Surface image,Surface mask,const Json &a,double strength,bool revised,bool refined) {
    double white=number(a,"skinWhitening",0,0,100)/100*strength,smoothing=number(a,"skinSmoothing",0,0,100)/100*strength,warm=number(a,"skinWarmth",0,-100,100)/100*strength;
    auto blend=[&](Surface foreground,double amount){auto out=context.create(image.width,image.height);context.dispatch(68,image,foreground,mask,out,out,{float(amount)},table,0,"skin-blend");image=out;};
    if(smoothing>.005 && refined) {
        auto signal=unary(103,image,{},"skin-log-luminance"),base=guided(signal,.35);
        auto packed=context.create(image.width,image.height);
        context.dispatch(79,base,mask,mask,packed,packed,{},table,0,"skin-pack-base");base={};
        auto out=context.create(image.width,image.height);
        context.dispatch(104,image,signal,packed,out,out,{float(smoothing)},table,0,"skin-softening");image=out;
    } else if(smoothing>.005) {
        double radius=std::max(1.,(.9+smoothing*(revised?17:5.4))*std::max(std::min(image.width,image.height)/1600.,.5));
        auto statistics=context.create(image.width,image.height);
        context.dispatch(87,image,mask,mask,statistics,statistics,{},table,0,"skin-log-statistics");
        auto fine=box_mean(statistics,int(std::clamp(std::round(radius*.35),1.,64.)));
        auto coarse=box_mean(statistics,int(std::clamp(std::round(radius*3),2.,64.)));statistics={};
        auto packed=context.create(image.width,image.height);
        context.dispatch(88,fine,mask,mask,packed,packed,{},table,0,"skin-pack-statistics");fine={};
        auto out=context.create(image.width,image.height);
        context.dispatch(89,image,packed,coarse,out,out,{float(revised?smoothing*(2-smoothing):smoothing*.78),float(revised?.002+.16*smoothing*smoothing:.002+smoothing*.018),revised?1.f:0.f},table,0,"skin-natural-smoothing");image=out;
    }
    if(white>.005) {
        auto out=context.create(image.width,image.height);
        context.dispatch(69,image,mask,mask,out,out,{float(white)},table,0,"skin-natural-whitening");image=out;
    }
    if(std::abs(warm)>.001)blend(white_balance(image,{{"whiteBalanceWarmth",warm*100}},1),1);
    return image;
}
}
namespace photocore::vk {
Surface Pipeline::skin_white_balance(Surface image,Surface mask,double strength) {
    auto sum=context.create((image.width*image.height+255)/256,1);
    context.dispatch(71,image,mask,mask,sum,sum,{},table,0,"skin-average");
    while(sum.width*sum.height>1){auto next=context.create((sum.width*sum.height+255)/256,1);context.dispatch(72,sum,sum,sum,next,next,{},table,0,"skin-reduce");sum=next;}
    auto out=context.create(image.width,image.height);context.dispatch(73,image,sum,mask,out,out,{float(image.width*image.height),float(strength)},table,0,"skin-white-balance");return out;
}
Surface Pipeline::bokeh(Surface image,double radius,bool refined) {
    if(radius<.05)return image;
    if(refined) {
        // 均勻的圓盤；縮小、逐列前綴和、合計各列、放大。見 skin_math.hpp 的 DiscBlur。
        const film_cpu::DiscShape shape(radius);const size_t step=size_t(shape.step),width=image.width,height=image.height;
        if(step>1){auto out=context.create((width+step-1)/step,(height+step-1)/step);context.dispatch(106,image,image,image,out,out,{float(step)},table,0,"disc-reduce");image=out;}
        const bool direct=radius/shape.step<4;auto sums=image;
        // 小圓盤直接逐點相加，避免單精度前綴和的誤差出現在暗部。
        if(!direct)for(size_t stride=1;stride<image.width;stride*=2)sums=unary(107,sums,{float(stride)},"disc-prefix");
        std::vector<float> parameters{float(shape.half.size()),float(shape.weight),direct?1.f:0.f};parameters.insert(parameters.end(),shape.half.begin(),shape.half.end());
        auto disc=context.create(image.width,image.height);context.dispatch(108,image,sums,sums,disc,disc,parameters,table,0,"disc-blur");sums={};image={};
        if(step==1)return disc;
        auto out=context.create(width,height);context.dispatch(109,disc,disc,disc,out,out,{float(step)},table,0,"disc-enlarge");return out;
    }
    return unary(75,image,film_cpu::bokeh_samples(radius),"lens-bokeh");
}
Surface Pipeline::background_blur(Surface image,Surface subject,Surface depth,double amount,bool focus,bool refined) {
    if(amount<=.005)return image;
    double scale=std::max(image.width,image.height)/1024.,radius=std::min(500.,amount*24*scale);
    auto mask=refine_mask(image,subject,std::max(2.,std::max(4*scale,radius*.35)),.0001);
    // 第二版連同主體外圍的一圈也不取樣；見 PhotoBackgroundBlurProcessor.swift。
    auto spread=refined?box_mean(mask,int(std::min(64.,std::round(std::max(4*scale,radius*.35))))):mask;
    auto isolated=context.create(image.width,image.height);context.dispatch(74,image,mask,spread,isolated,isolated,{refined?4.f:0.f},table,0,"isolate-background");spread={};
    auto normalized=[&](Surface blurred){auto out=context.create(image.width,image.height);context.dispatch(76,image,blurred,blurred,out,out,{},table,0,"background-normalize");return out;};
    auto nearBlur=normalized(bokeh(isolated,radius*.2,refined)),farBlur=normalized(bokeh(isolated,radius,refined));isolated={};
    auto blurred=context.create(image.width,image.height);context.dispatch(77,nearBlur,farBlur,depth,blurred,blurred,{},table,0,"background-depth");nearBlur={};farBlur={};
    auto masks=context.create(image.width,image.height);context.dispatch(79,mask,depth,depth,masks,masks,{},table,0,"background-masks");mask={};
    auto out=context.create(image.width,image.height);context.dispatch(78,image,blurred,masks,out,out,{focus?1.f:0.f},table,0,"subject-protection");return out;
}
}
