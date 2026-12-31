import CoreImage

/// 旋轉與液化的取樣。雙線性內插會把相鄰像素混在一起，拉直一次照片細節就少 15～29%；
/// Lanczos（每側三個像素）保留 97% 以上，再限制在鄰近 4×4 像素的範圍內，明暗交界不會出現黑邊與白邊。
/// 與 engine/cpp/geometry.hpp 的 sample_detail 逐式相同。
public enum PhotoDetailSampler {
    /// 取樣點超出這個範圍才會讀到的像素數；ROI 必須多留這麼多。
    public static let reach: CGFloat = 4

    /// p 是由影像左下像素中心算起的座標。共同因子 sin(πf) 在正規化時抵消，不必計算。
    public static let metalFunctions = """
    static void photoDetailWeights(float f, thread float *w) {
        for(int i=0;i<6;i++)w[i]=0.0f;
        if(f<1e-4f){w[2]=1.0f;return;}
        if(f>1.0f-1e-4f){w[3]=1.0f;return;}
        float s=sin(f*1.0471975512f), c=0.8660254038f*cos(f*1.0471975512f);
        w[0]=(c-0.5f*s)/((f+2.0f)*(f+2.0f)); w[1]=-(c+0.5f*s)/((f+1.0f)*(f+1.0f)); w[2]=s/(f*f);
        w[3]=(c-0.5f*s)/((f-1.0f)*(f-1.0f)); w[4]=-(c+0.5f*s)/((f-2.0f)*(f-2.0f)); w[5]=s/((f-3.0f)*(f-3.0f));
        float total=w[0]+w[1]+w[2]+w[3]+w[4]+w[5];
        for(int i=0;i<6;i++)w[i]/=total;
    }
    static float4 photoDetailSample(coreimage::sampler src, float2 origin, float2 last, float2 p) {
        p=clamp(p,float2(0.0f),last);
        float2 base=floor(p); float wx[6], wy[6];
        photoDetailWeights(p.x-base.x,wx); photoDetailWeights(p.y-base.y,wy);
        float4 sum=float4(0.0f), low=float4(INFINITY), high=float4(-INFINITY);
        for(int j=0;j<6;j++) {
            float4 row=float4(0.0f);
            for(int i=0;i<6;i++) {
                float4 v=src.sample(src.transform(origin+clamp(base+float2(i-2,j-2),float2(0.0f),last)));
                row+=v*wx[i];
                if(i>0&&i<5&&j>0&&j<5){low=min(low,v);high=max(high,v);}
            }
            sum+=row*wy[j];
        }
        return clamp(sum,low,high);
    }
    """

    private static let kernel: CIKernel? = try? CIKernel.kernels(withMetalString: """
    #include <metal_stdlib>
    #include <CoreImage/CoreImage.h>
    using namespace metal; using namespace coreimage;
    \(metalFunctions)
    [[ stitchable ]] float4 photoDetailTransform(coreimage::sampler src, float4 extent, float4 inverse, float2 shift, destination dest) {
        float2 center=extent.xy+extent.zw*0.5f, d=dest.coord()-center;
        float2 p=float2(inverse.x*d.x+inverse.y*d.y,inverse.z*d.x+inverse.w*d.y)+shift+extent.zw*0.5f-0.5f;
        return photoDetailSample(src,extent.xy+0.5f,extent.zw-1.0f,p);
    }
    """).first

    private static let reduceKernel: CIKernel? = try? CIKernel.kernels(withMetalString: """
    #include <metal_stdlib>
    #include <CoreImage/CoreImage.h>
    using namespace metal; using namespace coreimage;
    static float photoDetailLanczos(float t) {
        t=fabs(t)*M_PI_F;
        return t<1e-3f ? 1.0f : t>=3.0f*M_PI_F ? 0.0f : 3.0f*sin(t)*sin(t/3.0f)/(t*t);
    }
    [[ stitchable ]] float4 photoDetailReduce(coreimage::sampler src, float2 axis, float scale, float last, destination dest) {
        float2 position=dest.coord();
        float center=dot(position,axis)*scale-0.5f;
        int first=int(ceil(center-3.0f*scale)), end=int(floor(center+3.0f*scale));
        float4 sum=float4(0.0f), low=float4(INFINITY), high=float4(-INFINITY); float total=0.0f;
        for(int i=first;i<=end;i++) {
            float t=(float(i)-center)/scale, weight=photoDetailLanczos(t);
            float4 v=src.sample(src.transform(mix(position,float2(clamp(float(i),0.0f,last)+0.5f),axis)));
            sum+=v*weight; total+=weight;
            if(fabs(t)<1.5f){low=min(low,v);high=max(high,v);}
        }
        return clamp(sum/total,low,high);
    }
    """).first

    public static var isAvailable: Bool { kernel != nil && reduceKernel != nil }

    /// 縮小成預覽。Core Image 的仿射縮小會留下假紋，細節也比匯出的成品少，因此改用 Lanczos。
    /// 先縮寬再縮高，中間圖只有「成品寬 × 原圖高」；系統的 Lanczos 濾鏡會讓大檔 RAW 的尖峰記憶體多 1 GB 以上。
    /// RAW 的亮部可達白點的數倍，結果限制在鄰近像素的範圍內，亮點旁才不會有黑邊。
    public static func reduced(_ image: CIImage, to size: CGSize) -> CIImage {
        let extent = image.extent, target = CGRect(origin: .zero, size: size)
        let source = image.transformed(by: .init(translationX: -extent.minX, y: -extent.minY))
        guard size.width < extent.width, size.height < extent.height,
              let narrow = reduced(source, to: size.width, axis: CIVector(x: 1, y: 0)),
              let result = reduced(narrow, to: size.height, axis: CIVector(x: 0, y: 1)) else {
            return source.clampedToExtent().transformed(by: .init(scaleX: size.width / extent.width, y: size.height / extent.height)).cropped(to: target)
        }
        return result
    }

    private static func reduced(_ source: CIImage, to length: CGFloat, axis: CIVector) -> CIImage? {
        let extent = source.extent, horizontal = axis.x == 1, full = horizontal ? extent.width : extent.height
        let scale = full / length, margin = 3 * scale + 1
        return reduceKernel?.apply(extent: CGRect(x: 0, y: 0, width: horizontal ? length : extent.width, height: horizontal ? extent.height : length),
            roiCallback: { _, area in
                (horizontal ? CGRect(x: area.minX * scale - margin, y: area.minY, width: area.width * scale + 2 * margin, height: area.height)
                            : CGRect(x: area.minX, y: area.minY * scale - margin, width: area.width, height: area.height * scale + 2 * margin))
                    .intersection(extent)
            }, arguments: [source, axis, scale, full - 1])
    }

    /// 結果留在原本的範圍內；沒有旋轉時原樣傳回，不重新取樣。
    public static func transformed(_ image: CIImage, by transform: CGAffineTransform) -> CIImage {
        let extent = image.extent
        guard !transform.isIdentity else { return image }
        guard !extent.isInfinite, extent.width >= 1, extent.height >= 1, let kernel else { return image.transformed(by: transform).cropped(to: extent) }
        // 以影像中心為原點，大尺寸照片的單精度座標才夠準。
        let inverse = transform.inverted(), center = CGPoint(x: extent.midX, y: extent.midY).applying(inverse)
        return kernel.apply(extent: extent, roiCallback: { _, area in
            let source = area.applying(inverse).insetBy(dx: -reach, dy: -reach).intersection(extent)
            return source.isNull ? extent : source
        }, arguments: [image, CIVector(cgRect: extent), CIVector(x: inverse.a, y: inverse.c, z: inverse.b, w: inverse.d),
                       CIVector(x: center.x - extent.midX, y: center.y - extent.midY)]) ?? image.transformed(by: transform).cropped(to: extent)
    }
}
