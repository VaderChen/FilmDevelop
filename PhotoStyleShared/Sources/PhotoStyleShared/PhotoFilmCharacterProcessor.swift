import CoreImage

/// Output rendering recipes applied only to film looks, before the user's intensity mix.
/// Point operations remain on the GPU; no readback or full-frame analysis is needed.
public enum PhotoFilmCharacterProcessor {
    /// 曲線、感光光譜與染料都採用原廠資料的正片，反差與彩度已由底片本身決定；再套用這裡的調色會重複計算，
    /// 因此隨感光層校正淡出。紅外片的可見光端是推測值，仍保留。
    static func fades(_ stock: PhotoFilmStock) -> Bool {
        PhotoFilmDyeData.measured(stock) != nil && stock != .filmAerochrome
    }
    static func recipe(_ stock: PhotoFilmStock, calibration: Double) -> (SIMD2<Double>, SIMD4<Double>)? {
        guard let (tone, palette) = recipe(stock) else { return nil }
        let keep = fades(stock) ? 1 - min(1, max(0, calibration / 100)) : 1
        if keep == 1 { return (tone, palette) }
        return keep == 0 ? nil : (.init(1, 0) + (tone - .init(1, 0)) * keep, .init(1, 1, 0, 0) + (palette - .init(1, 1, 0, 0)) * keep)
    }
    static func recipe(_ stock: PhotoFilmStock) -> (SIMD2<Double>, SIMD4<Double>)? {
        // Tone: luminance contrast, midtone warmth.
        // Palette: warm/cool hue saturation, shadow/highlight warmth.
        switch stock {
        case .filmPortra160: return (.init(0.96, 0.06), .init(0.90, 0.76, 0, 0.02))
        case .filmPortra400: return (.init(1, 0.07), .init(1.00, 0.88, -0.01, 0.03))
        case .filmPortra800: return (.init(1.06, 0.09), .init(1.10, 0.94, -0.025, 0.04))
        case .filmEktar100: return (.init(1.04, 0), .init(1.04, 1.14, 0, 0))
        case .filmVision50D: return (.init(1, 0), .init(1.02, 1.06, -0.015, 0.025))
        case .filmVision250D: return (.init(0.96, 0), .init(0.94, 0.98, -0.045, 0.035))
        case .filmVision200T: return (.init(1.02, 0), .init(1.04, 1.08, -0.055, 0.04))
        case .filmVision500T: return (.init(0.94, 0), .init(1.02, 0.96, -0.10, 0.065))
        case .filmEktachrome100: return (.init(0.96, 0), .init(1.05, 1.05, 0, 0))
        case .filmVelvia50: return (.init(1.12, 0), .init(1.18, 1.32, 0, 0))
        case .filmProvia100F: return (.init(1.02, 0), .init(1, 1.02, 0, 0))
        case .filmHP5: return (.init(1.06, 0), .init(1, 1, 0, 0))
        case .filmFP4: return (.init(0.98, 0), .init(1, 1, 0, 0))
        case .filmOrtho80: return (.init(1.10, 0), .init(1, 1, 0, 0))
        case .filmSFX200: return (.init(1.08, 0), .init(1, 1, 0, 0))
        case .filmInfrared400: return (.init(1.16, 0), .init(1, 1, 0, 0))
        case .filmDelta3200: return (.init(0.92, 0), .init(1, 1, 0, 0))
        case .filmBleachBypass: return (.init(1.08, 0), .init(0.80, 0.80, 0, 0))
        case .filmLomoPurple: return (.init(1.04, 0), .init(1.08, 1.16, 0, 0))
        case .filmLomoTurquoise, .filmSwitchAzure: return (.init(1.04, 0), .init(1, 1, 0, 0))
        case .filmKodachrome64: return (.init(1.04, 0.03), .init(1.14, 1.00, 0, 0.03))
        case .filmPro400H: return (.init(0.94, 0), .init(0.92, 0.96, -0.05, 0.02))
        case .filmSuperia400: return (.init(1.04, 0.02), .init(1.08, 1.06, -0.06, 0.03))
        case .filmTriX400: return (.init(1.12, 0), .init(1, 1, 0, 0))
        case .filmAcros100: return (.init(1.04, 0), .init(1, 1, 0, 0))
        case .filmPhoenix200: return (.init(1.06, 0.04), .init(1.12, 1.06, -0.08, 0.06))
        case .filmAerochrome: return (.init(1, 0), .init(1.15, 1.30, 0, 0))
        case .filmAstia100F: return (.init(0.96, 0.02), .init(0.94, 0.92, 0, 0.01))
        case .filmTechnicolor: return (.init(1.06, 0.06), .init(1.18, 1.10, -0.03, 0.05))
        case .filmTechnicolorTwoColor: return (.init(1.02, 0.05), .init(1.08, 1.00, 0, 0.05))
        case .filmRedscale: return (.init(1, 0), .init(1, 1, 0, 0))
        case .filmCollodion: return (.init(1.16, 0), .init(1, 1, 0, 0))
        case .filmReala100: return (.init(1, 0), .init(1.02, 1.03, 0, 0))
        case .filmDoubleX: return (.init(1.08, 0), .init(1, 1, 0, 0))
        case .filmTMax400: return (.init(1.02, 0), .init(1, 1, 0, 0))
        case .filmVelvia100: return (.init(1.10, 0), .init(1.26, 1.24, 0, 0))
        case .filmEternaVivid160: return (.init(1.06, 0), .init(1.14, 1.18, -0.04, 0.03))
        case .filmSuperia1600: return (.init(1.08, 0.02), .init(1.08, 1.02, -0.07, 0.04))
        case .filmTMax100: return (.init(1.04, 0), .init(1, 1, 0, 0))
        case .filmTechnicalPan, .filmHighSpeedInfrared: return (.init(1.06, 0), .init(1, 1, 0, 0))
        case .filmVerita200D: return (.init(1.02, 0.03), .init(1.08, 1.02, -0.02, 0.03))
        case .filmEktachrome7239: return (.init(0.98, 0.03), .init(0.92, 0.88, 0, 0.02))
        case .filmEktachrome64T: return (.init(1, 0), .init(1, 1, 0, 0))
        case .filmEastman5247, .filmPrint1970, .filmEastmanPrint, .filmEastman5248, .filmEktachrome100VS, .filmPortra400BW, .filmTMaxP3200,
             .filmEktachromeP1600, .filmPolaroid667, .filmPolaroid55, .filmRecording2475, .filmKonicaInfrared750, .filmNeopan1600,
             .filmKodalith, .filmCommercial, .filmSolarization, .filmLomoMetropolis, .filmKodachrome1940: return (.init(1, 0), .init(1, 1, 0, 0))
        case .filmUltra100: return (.init(1.06, 0), .init(1.18, 1.22, 0, 0))
        case .filmPortraitXPS160: return (.init(0.96, 0), .init(0.88, 0.88, 0, 0))
        case .filmUltra50: return (.init(1.06, 0), .init(1.24, 1.26, 0, 0))
        case .filmScala200: return (.init(1.06, 0), .init(1, 1, 0, 0))
        case .filmVista200: return (.init(1.05, 0), .init(1.12, 1.06, 0, 0))
        // 顏色完全由濾色片光譜或原廠曲線決定，不另外調色。
        case .filmAutochrome, .filmDufaycolor, .filmPaget, .filmPolaroidSpectra, .filmInstax, .filmPolaroid669, .filmPolaroid600, .filmCyanotype, .filmAlbumen, .filmPalladium, .filmAgfacolor: return (.init(1, 0), .init(1, 1, 0, 0))
        case .filmCrossProcess, .filmGold200, .filmCineStill800T, .filmPolaroidSX70: return nil
        }
    }

    private static let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    static let kernel = PhotoGPUColorKernel.make("filmCharacter",
        parameters: "__sample source, vec2 tone, vec4 palette, float mono", body: """
        float alpha=source.a;
        if(alpha<=0.0) return vec4(0.0);
        vec3 rgb=max(source.rgb/alpha,vec3(0.0));
        vec3 w=vec3(0.2126,0.7152,0.0722);
        float before=dot(rgb,w), y=before;
        if(y>0.0 && y<1.0 && tone.x!=1.0) {
            float z=tone.x*(log(y/(1.0-y))-log(0.18/0.82))+log(0.18/0.82);
            y=1.0/(1.0+exp(-clamp(z,-80.0,80.0)));
        }
        rgb=before>1e-12 ? rgb*(y/before) : vec3(y);
        if(mono>0.5) return vec4(vec3(y)*alpha,alpha);
        // Smooth hue weighting: no hard color regions and no per-channel clipping.
        float warm=smoothstep(-0.25,0.25,(rgb.r-rgb.b)/max(0.02,y));
        rgb=vec3(y)+(rgb-y)*mix(palette.y,palette.x,warm);
        float shadows=smoothstep(0.0,0.012,y)*(1.0-smoothstep(0.025,0.18,y));
        float highlights=smoothstep(0.25,0.70,y)*(1.0-smoothstep(0.85,1.0,y));
        float mid=smoothstep(0.025,0.18,y)*(1.0-smoothstep(0.3,0.65,y));
        // Fit saturation first so the subsequent temperature operation has valid RGB.
        vec3 d=rgb-y;
        float scale=1.0, ceiling=max(1.0,y);
        for(int c=0;c<3;++c) {
            if(d[c]<0.0) scale=min(scale,y/-d[c]);
            if(d[c]>0.0) scale=min(scale,(ceiling-y)/d[c]);
        }
        rgb=vec3(y)+d*max(0.0,scale);
        float warmth=palette.z*shadows+palette.w*highlights+tone.y*mid;
        rgb*=exp2(vec3(0.35,0.10,-0.4)*warmth);
        rgb*=y/max(1e-12,dot(rgb,w));
        d=rgb-y; scale=1.0;
        for(int c=0;c<3;++c) {
            if(d[c]<0.0) scale=min(scale,y/-d[c]);
            if(d[c]>0.0) scale=min(scale,(ceiling-y)/d[c]);
        }
        return vec4((vec3(y)+d*max(0.0,scale))*alpha,alpha);
        """)

    public static func apply(to image: CIImage, stock: PhotoFilmStock, calibration: Double = 0) -> CIImage {
        guard let (tone, palette) = recipe(stock, calibration: calibration), let kernel,
              let linear = image.matchedFromWorkingSpace(to: space),
              let result = kernel.apply(extent: image.extent, arguments: [
                linear, CIVector(x:tone.x,y:tone.y),
                CIVector(x:palette.x,y:palette.y,z:palette.z,w:palette.w),
                stock.isMonochrome ? 1.0 : 0.0
              ]) else { return image }
        return result.matchedToWorkingSpace(from: space) ?? image
    }
}
