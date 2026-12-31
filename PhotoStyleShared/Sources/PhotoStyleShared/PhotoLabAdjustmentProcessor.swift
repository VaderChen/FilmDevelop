import CoreImage

/// D65 Lab color edits in one pointwise GPU pass; neutral settings bypass it.
public enum PhotoLabAdjustmentProcessor {
    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    static let helpers = PhotoExposureColor.kernel + """
    vec3 labColorRGB(float fy, vec2 ab) {
        vec3 xyz=vec3(0.9504559270516716*exposureLabInverse(fy+ab.x/500.0),
            exposureLabInverse(fy),1.0890577507598784*exposureLabInverse(fy-ab.y/200.0));
        return vec3(dot(xyz,vec3(3.240969941904521,-1.537383177570093,-0.498610760293)),
            dot(xyz,vec3(-0.9692436362808796,1.8759675015077202,0.04155505740717559)),
            dot(xyz,vec3(0.05563007969699366,-0.20397695888897652,1.0569715142428786)));
    }
    """
    static let colorKernel = PhotoGPUColorKernel.make("labColorAdjustment",
        parameters: "__sample source, float vibrance, float saturation", body: """
        if(source.a<=0.0) return vec4(0.0);
        vec3 rgb=source.rgb/source.a;
        float y=dot(rgb,vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371));
        float fy=exposureLabF(y);
        float x=dot(rgb,vec3(0.41239079926595934,0.35758433938387796,0.1804807884018343));
        float z=dot(rgb,vec3(0.01933081871559185,0.11919477979462599,0.9505321522496607));
        vec2 ab=vec2(500.0*(exposureLabF(x/0.9504559270516716)-fy),
            200.0*(fy-exposureLabF(z/1.0890577507598784)));
        float muted=1.0-smoothstep(0.0,100.0,length(ab));
        float gain=max(0.0,1.0+saturation)*max(0.0,1.0+vibrance*muted);
        // 銳化會讓最暗的彩色邊緣亮度略低於零。Lab 在此是線性的，去飽和照樣成立；
        // 跳過會留下孤立色點。增加彩度則必定超出色域，維持原色。
        if(y<=0.0 && gain>=1.0) return source;
        ab*=gain;
        vec3 result=labColorRGB(fy,ab);
        // 增加彩度才可能超出色域；沿同一色相由原色往外找邊界，保留 L 與 HDR 亮度。
        // 由中性灰找起會先遇到純黃、純青途中略微超界的區間而退回灰色，形成孤立亮點；
        // 上限的餘裕則避免最亮通道剛好在邊界的顏色在「不動」與「全加」之間跳動。
        float lower=min(0.0,min(rgb.r,min(rgb.g,rgb.b)));
        float upper=max(1.0,max(rgb.r,max(rgb.g,rgb.b)))+0.035;
        if(gain>1.0 && (min(result.r,min(result.g,result.b))<lower || max(result.r,max(result.g,result.b))>upper)) {
            float lo=1.0/gain,hi=1.0;
            for(int i=0;i<12;++i) {
                float mid=(lo+hi)*0.5;
                vec3 candidate=labColorRGB(fy,ab*mid);
                if(min(candidate.r,min(candidate.g,candidate.b))>=lower && max(candidate.r,max(candidate.g,candidate.b))<=upper) lo=mid;
                else hi=mid;
            }
            result=labColorRGB(fy,ab*lo);
        }
        return vec4(result*source.a,source.a);
        """, helpers: helpers)

    /// 第二版：鮮豔度提高時保護膚色色相，臉不會先變橘；接近色域邊界時彩度漸緩，花瓣與天空的層次不會被切平。
    private static let refinedKernel = PhotoGPUColorKernel.make("labColorRefined",
        parameters: "__sample source, float vibrance, float saturation", body: """
        if(source.a<=0.0) return vec4(0.0);
        vec3 rgb=source.rgb/source.a;
        float y=dot(rgb,vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371));
        float fy=exposureLabF(y);
        float x=dot(rgb,vec3(0.41239079926595934,0.35758433938387796,0.1804807884018343));
        float z=dot(rgb,vec3(0.01933081871559185,0.11919477979462599,0.9505321522496607));
        vec2 ab=vec2(500.0*(exposureLabF(x/0.9504559270516716)-fy),
            200.0*(fy-exposureLabF(z/1.0890577507598784)));
        float chroma=length(ab);
        float muted=1.0-smoothstep(0.0,80.0,chroma);
        // 膚色約在 50°；以夾角的餘弦判斷，不需要反三角函數。12° 內全部保護，38° 外完全不保護。
        float skin=vibrance>0.0 ? smoothstep(0.7880107536,0.9781476007,dot(ab,vec2(0.6427876097,0.7660444431))/max(chroma,1.0e-6))
            *(1.0-smoothstep(45.0,75.0,chroma)) : 0.0;
        float gain=max(0.0,1.0+saturation)*max(0.0,1.0+vibrance*muted*(1.0-0.65*skin));
        if(gain<=1.0) return vec4(labColorRGB(fy,ab*gain)*source.a,source.a);
        if(y<=0.0) return source;
        float lower=min(0.0,min(rgb.r,min(rgb.g,rgb.b)));
        float upper=max(1.0,max(rgb.r,max(rgb.g,rgb.b)))+0.035;
        // 沿同一色相找出色域容得下的倍率，再以四次方的柔和上限接近它。
        float wanted=gain-1.0;
        float room=3.0*wanted;
        vec3 far=labColorRGB(fy,ab*(1.0+room));
        if(min(far.r,min(far.g,far.b))<lower || max(far.r,max(far.g,far.b))>upper) {
            float lo=0.0,hi=room;
            for(int i=0;i<12;++i) {
                float mid=(lo+hi)*0.5;
                vec3 candidate=labColorRGB(fy,ab*(1.0+mid));
                if(min(candidate.r,min(candidate.g,candidate.b))>=lower && max(candidate.r,max(candidate.g,candidate.b))<=upper) lo=mid;
                else hi=mid;
            }
            room=lo;
        }
        float ratio=wanted/max(room,1.0e-6);
        ratio*=ratio;
        return vec4(labColorRGB(fy,ab*(1.0+wanted/sqrt(sqrt(1.0+ratio*ratio))))*source.a,source.a);
        """, helpers: helpers)

    private static let lightnessKernel = PhotoGPUColorKernel.make("labRestoreChroma",
        parameters: "__sample source, __sample adjusted", body: """
        if(source.a<=0.0) return vec4(0.0);
        vec3 rgb=source.rgb/source.a;
        vec3 target=adjusted.rgb/max(adjusted.a,1.0e-20);
        vec3 weights=vec3(0.21263900587151027,0.7151686787677559,0.07219231536073371);
        float y=dot(rgb,weights), targetY=max(0.0,dot(target,weights));
        // 亮度趨近零時，保留 a/b 等於各通道加上相同的亮度差。超出色域的暗色
        // 以此銜接到零與負亮度，否則亮度剛好跨過零的像素會變成孤立黑點。
        vec3 shifted=rgb+vec3(targetY-max(y,0.0));
        if(y<=1.0e-20) return vec4(shifted*source.a,source.a);
        vec3 result=exposureLabLuminance(rgb,y,targetY/y,0.0);
        if(min(rgb.r,min(rgb.g,rgb.b))<0.0) result=mix(shifted,result,smoothstep(0.0,0.002,y));
        return vec4(result*source.a,source.a);
        """, helpers: PhotoExposureColor.kernel)

    public static func apply(to image: CIImage, vibrance: Double, saturation: Double, refined: Bool = false) -> CIImage {
        let v = vibrance.isFinite ? min(100,max(-100,vibrance))/100 : 0
        let s = saturation.isFinite ? min(100,max(-100,saturation))/100 : 0
        guard v != 0 || s != 0, let colorKernel = refined ? refinedKernel : colorKernel,
              let linear = image.matchedFromWorkingSpace(to: space),
              let output = colorKernel.apply(extent: image.extent, arguments: [linear,v,s]) else { return image }
        return output.matchedToWorkingSpace(from: space) ?? image
    }

    /// Keep an existing tone model's resulting luminance, reconstruct with source Lab a/b.
    /// Spatial detail, masks and tone curves are unchanged; no CPU readback is added.
    public static func replacingLightness(of source: CIImage, with adjusted: CIImage) -> CIImage {
        guard source !== adjusted, let lightnessKernel,
              let linear = source.matchedFromWorkingSpace(to: space),
              let target = adjusted.matchedFromWorkingSpace(to: space),
              let output = lightnessKernel.apply(extent: source.extent, arguments: [linear,target]) else { return source }
        return output.matchedToWorkingSpace(from: space) ?? source
    }
}
