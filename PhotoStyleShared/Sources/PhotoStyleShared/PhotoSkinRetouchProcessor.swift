import CoreImage

/// 柔膚專用的多尺度亮度處理；皮膚底色沿用來源 Lab a/b，不連帶修改降噪。
enum PhotoSkinRetouchProcessor {
    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    private static let helpers = PhotoLabAdjustmentProcessor.helpers + """
    vec3 skinLuminance(vec3 rgb, float targetY) {
        float fy=exposureLabF(dot(rgb,vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371)));
        float x=dot(rgb,vec3(0.41239079926595934,0.35758433938387796,0.1804807884018343));
        float z=dot(rgb,vec3(0.01933081871559185,0.11919477979462599,0.9505321522496607));
        vec2 ab=vec2(500.0*(exposureLabF(x/0.9504559270516716)-fy),
            200.0*(fy-exposureLabF(z/1.0890577507598784)));
        float targetF=exposureLabF(targetY);
        vec3 result=labColorRGB(targetF,ab);
        float lower=min(0.0,min(rgb.r,min(rgb.g,rgb.b)));
        // 純黃、純青由灰色增加彩度的途中會超出 1 最多約 0.03；餘裕需高於此值，否則搜尋會停在幾乎無彩的位置。
        float upper=max(1.0,max(rgb.r,max(rgb.g,rgb.b)))+0.035;
        if(min(result.r,min(result.g,result.b))<lower || max(result.r,max(result.g,result.b))>upper) {
            float lo=0.0,hi=1.0;
            for(int i=0;i<16;++i) {
                float mid=(lo+hi)*0.5;
                vec3 candidate=labColorRGB(targetF,ab*mid);
                if(min(candidate.r,min(candidate.g,candidate.b))>=lower && max(candidate.r,max(candidate.g,candidate.b))<=upper) lo=mid;
                else hi=mid;
            }
            result=labColorRGB(targetF,ab*lo);
        }
        return result;
    }
    """

    private static let whiteningKernel = PhotoGPUColorKernel.make("naturalSkinWhitening",
        parameters: "__sample source, __sample mask, float amount", body: """
        float weight=clamp(mask.r,0.0,1.0)*0.68*amount;
        if(source.a<=0.0 || weight<=0.0) return source;
        vec3 rgb=source.rgb/source.a;
        float y=dot(rgb,vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371));
        if(y<=0.0 || y>=1.0) return source;
        float lightness=(116.0*exposureLabF(y)-16.0)/100.0;
        // 提亮幅度增加 25%；k 至多 1.02，最小斜率仍為 0.66，黑白端點固定。
        float target=lightness+1.5*weight*lightness*(1.0-lightness)*(1.0-lightness);
        float targetY=exposureLabInverse((100.0*target+16.0)/116.0);
        return vec4(skinLuminance(rgb,targetY)*source.a,source.a);
        """, helpers: helpers)

    private static let statisticsKernel = PhotoGPUColorKernel.make("skinLogStatistics",
        parameters: "__sample source, __sample mask", body: """
        if(source.a<=0.0) return vec4(0.0);
        float y=max(0.0,dot(source.rgb/source.a,vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371)));
        float value=log2(y+0.00001), weight=source.a*clamp(mask.r,0.0,1.0);
        return vec4(value*weight,value*value*weight,0.0,weight);
        """)

    private static let smoothingKernel = PhotoGPUColorKernel.make("naturalSkinSmoothing",
        parameters: "__sample source, __sample fine, __sample coarse, __sample mask, float amount, float epsilon, float revised", body: """
        float weight=clamp(mask.r,0.0,1.0)*amount;
        if(source.a<=0.0 || weight<=0.0 || fine.a<=0.00000001 || coarse.a<=0.00000001) return source;
        vec3 rgb=source.rgb/source.a;
        float y=dot(rgb,vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371));
        if(y<=0.0) return source;
        float value=log2(y+0.00001), mf=fine.r/fine.a, mc=coarse.r/coarse.a;
        float vf=max(0.0,fine.g/fine.a-mf*mf), vc=max(0.0,coarse.g/coarse.a-mc*mc);
        float fineDelta=(mf-value)*epsilon/(vf+epsilon);
        float coarseDelta=(mc-value)*epsilon/(vc+epsilon);
        // 多尺度差異保留微紋理；高頻只允許有限減弱，不將其一律視為雜訊。
        float attenuation=0.12+0.23*smoothstep(0.35,0.85,vf/max(vc,0.000001));
        attenuation=mix(attenuation,1.0,revised*0.6*amount);
        float delta=coarseDelta-(1.0-attenuation)*fineDelta;
        // 只朝局部底層靠近，避免殘差重建造成反向銳化與邊界光暈。
        delta=clamp(delta,min(0.0,mc-value),max(0.0,mc-value));
        float protection=1.0-smoothstep(mix(0.025,0.07,revised),mix(0.12,0.30,revised),vc);
        delta*=weight*protection;
        if(abs(delta)<0.0000001) return source;
        float targetY=max(0.0,exp2(value+delta)-0.00001);
        return vec4(skinLuminance(rgb,targetY)*source.a,source.a);
        """, helpers: helpers)

    private static let signalKernel = PhotoGPUColorKernel.make("skinLogLuminance", parameters: "__sample source", body: """
        float value=log2(max(0.0,dot(source.rgb/max(source.a,1.0e-20),vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371)))+0.00001);
        return vec4(value,value,value,1.0);
        """)

    private static let softeningKernel = PhotoGPUColorKernel.make("skinSoftening",
        parameters: "__sample source, __sample signal, __sample base, __sample mask, float amount", body: """
        float weight=clamp(mask.r,0.0,1.0)*amount;
        if(source.a<=0.0 || weight<=0.0) return source;
        vec3 rgb=source.rgb/source.a;
        if(dot(rgb,vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371))<=0.0) return source;
        float detail=signal.r-base.r;
        float delta=-0.85*weight*detail*exp(-4.0*detail*detail);
        if(abs(delta)<0.0000001) return source;
        return vec4(skinLuminance(rgb,max(0.0,exp2(signal.r+delta)-0.00001))*source.a,source.a);
        """, helpers: helpers)

    /// 第二版磨皮。原本的視窗是固定像素數，半身照的視窗會同時蓋到眼睛、鼻孔與鬍子，變異數超過保護門檻而整張臉都不處理；
    /// 上限 64 像素又讓原尺寸匯出比預覽弱。這裡改以導向濾波取得膚色底層，範圍是短邊的固定比例，與解析度無關；
    /// 與底層相差半級以上的是五官、鬍鬚與輪廓，差得越多保留越多。拉到底仍留下約 15% 的紋理，不會像塑膠。
    static func soften(_ image: CIImage, mask: CIImage, amount: Double, renderContext: CIContext? = nil) -> CIImage {
        let extent = image.extent
        guard !extent.isEmpty, !extent.isInfinite, let linear = image.matchedFromWorkingSpace(to: space), let signalKernel, let softeningKernel else { return image }
        let shift = CGAffineTransform(translationX: -extent.minX, y: -extent.minY), source = linear.transformed(by: shift)
        guard let signal = signalKernel.apply(extent: source.extent, arguments: [source]) else { return image }
        let base = PhotoFastGuidedFilter.smooth(signal, maximumSampleShortEdge: 256, epsilon: 0.35, renderContext: renderContext)
        guard let output = softeningKernel.apply(extent: source.extent, arguments: [source, signal, base, mask.transformed(by: shift), amount])?
                .transformed(by: shift.inverted()).cropped(to: extent) else { return image }
        return output.matchedToWorkingSpace(from: space) ?? image
    }

    static func whiten(_ image: CIImage, mask: CIImage, amount: Double) -> CIImage {
        guard let linear = image.matchedFromWorkingSpace(to: space), let whiteningKernel,
              let output = whiteningKernel.apply(extent: image.extent, arguments: [linear, mask, amount]) else { return image }
        return output.matchedToWorkingSpace(from: space) ?? image
    }

    static func smooth(_ image: CIImage, mask: CIImage, radius: Double, amount: Double, revised: Bool = false) -> CIImage {
        guard let linear = image.matchedFromWorkingSpace(to: space), let statisticsKernel, let smoothingKernel,
              let statistics = statisticsKernel.apply(extent: image.extent, arguments: [linear, mask]) else { return image }
        // 只需兩張加權統計圖，無需多份 RGB 平滑圖或 CPU 讀回。
        let sampled = statistics.insertingIntermediate(cache: false)
        let fine = PhotoBoxMeanFilter.apply(sampled, radius: max(1, min(64, (radius * 0.35).rounded())))
        let coarse = PhotoBoxMeanFilter.apply(sampled, radius: max(2, min(64, (radius * 3).rounded())))
        // 強度連續增加至滿值，不提前封頂；紋理與結構保護維持原式。
        guard let output = smoothingKernel.apply(extent: image.extent,
            arguments: [linear, fine, coarse, mask, revised ? amount * (2 - amount) : amount * 0.78,
                // 修訂後門檻隨強度平方增加：高段能撫平膚質的明暗起伏，五官與輪廓的變異數遠高於門檻，仍受保護。
                revised ? 0.002 + 0.16 * amount * amount : 0.002 + amount * 0.018, revised ? 1 : 0]) else { return image }
        return output.matchedToWorkingSpace(from: space) ?? image
    }
}
