import CoreGraphics
import CoreImage
import Foundation

/// FP32, 13-band negative/print/view simulation. RGB is explicitly matched to
/// extended linear sRGB on entry and back to the caller's working space on exit.
/// The original radiance basis and calibrated virtual scanner are documented in
/// PhotoFilmSpectralProfile; this is not measured stock or CIE spectral recovery.
public enum PhotoFilmSpectralProcessor {
    private static let linearSRGB = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!

    public static func apply(
        to image: CIImage,
        stock: PhotoFilmStock,
        effects: PhotoFilmEffects = .neutral,
        strength: Double = 1,
        deferScannerRendering: Bool = false
    ) -> CIImage {
        var e = effects.clamped()
        // 相片掃描先完成光學印相與紙材，再對正像掃描；不再反解負片染料。
        if e.scannerSource == .paper && e.scannerProfile != .off && (!stock.isReversal || e.printsTransparency(stock)) {
            var printing = e
            printing.scannerProfile = .off
            let paper = apply(to: image, stock: stock, effects: printing, strength: strength)
            return deferScannerRendering ? paper : PhotoPositiveScannerProcessor.apply(to: paper, effects: e)
        }
        let image = PhotoDeveloperChemistryProcessor.applyLayers(to: PhotoFilmEffectsProcessor.applyExposure(to: image, effects: e), effects: e, stock: stock)
        e.clearPrintExposure()
        guard let kernel = compiled.kernel,
              let index = PhotoFilmStock.allCases.firstIndex(of: stock),
              let linear = image.matchedFromWorkingSpace(to: linearSRGB) else { return image }
        // 幻燈片印成相片時，放大機的光源直接作用在相紙上。
        let printsTransparency = e.scannerProfile == .off && e.printsTransparency(stock)
        let printIlluminant = e.resolvedPrintLight(monochrome: stock.isMonochrome)
        let compensatesPrintLight = (e.scannerProfile != .off || stock.isReversal) && !printsTransparency && printIlluminant != .reference
        let amount = strength.isFinite ? min(1, max(0, strength)) : 0
        let filterIndex = PhotoFilmEffects.MonochromeFilter.allCases.firstIndex(of: e.monochromeFilter) ?? 0
        let profile = PhotoFilmSpectralProfile.all[index].calibrated(e.layerCalibration ?? 0).pushed(e.pushProcessing ?? 0).exposed(e).printed(on: e).timed(e).revised(e)
        let shift = profile.reversalShift
        let curves = PhotoFilmMaterialProcessor.layerCurves(profile, amount: e.layerResponse, revised: e.revised)
        let paper = PhotoFilmMaterialProcessor.paper(profile, effects: e)
        // 黑白片的專業沖印只換曲線，感光層仍取底片自己的表。
        let cinema = PhotoFilmPrintMaterial.cinema(e.paperProfile)
        let measuredPaper = profile.printCurve != nil && (cinema != nil || !profile.monochrome)
        let materialIndex = printsTransparency ? 2 : (cinema?.index ?? 0)
        let printMaterial = measuredPaper ? PhotoFilmStock.allCases.count + materialIndex : index
        let layers = profile.printLayers ?? .zero
        // 核心內的片種常數是修訂前的數值；修訂後的三層曝光併入曝光損失，彩度以倍率傳入。
        let released = PhotoFilmSpectralProfile.all[index]
        let reciprocity = PhotoFilmReciprocity.offset(profile, effects: e) - (profile.layerEV - released.layerEV)
        let radius = max(image.extent.width,image.extent.height) * e.couplerRadius / 100 * e.frameScale
        let guide = e.couplerAmount > 0 && radius > 0
            ? linear.clampedToExtent().applyingFilter("CIGaussianBlur",parameters:[kCIInputRadiusKey:radius]).cropped(to:image.extent) : linear
        let light = PhotoFilmIllumination.spectrum(e.scannerIlluminant, wavelengths: PhotoFilmSpectralProfile.wavelengths)
        let calibration = PhotoFilmScanner.calibration(profile, light:light)
        let fading = PhotoFilmFading.change(profile, effects: e, light: light)
        func vector(_ value: SIMD3<Double>) -> CIVector { CIVector(x:value.x,y:value.y,z:value.z) }
        let scanRows = (0..<3).map { r in vector(.init(calibration.inverse.columns.0[r], calibration.inverse.columns.1[r], calibration.inverse.columns.2[r])) }
        let warmth = deferScannerRendering ? SIMD2<Double>.zero : e.scannerProfile.warmth
        let style = deferScannerRendering ? SIMD4<Double>(1, 1, 0, 0) : e.scannerProfile.rendering
        let interimage = PhotoFilmInterimage.strength(profile, effects: e)
        let mosaic = PhotoFilmMosaic.settings(stock, effects: e, size: image.extent.size), plate = e.gridStart
        // 修訂後的反差在相紙（paper 的斜率）或掃描曲線內完成，輸出不再套用次方；直接觀看的幻燈片除外。
        let silver = e.revised ? e.extraSilver : 0, scanning = e.scannerProfile != .off
        let grade = e.printGrade(monochrome: profile.monochrome), develops = e.revised && (scanning || !stock.isReversal || printsTransparency)
        let anchor = scanning ? PhotoFilmScanner.silverAnchor(profile, effects: e, light: light, calibration: calibration) : 0
        let filterAmount = e.filterAmount(strength: amount), shoulder = PhotoFilmScanner.shoulder(stock, effects: e)
        // 膚色的感光層修正，第二版才使用。
        let skinLift = e.refined ? profile.skinLift * (e.layerCalibration ?? 0) / 100 : .zero
        let settings: [Any] = [Double(index),
            CIVector(x: Double(PhotoFilmEffects.Illuminant.allCases.firstIndex(of: printIlluminant)!),
                     y: Double(PhotoFilmEffects.Illuminant.allCases.firstIndex(of: e.viewIlluminant)!), z: e.highlightProtectionEnabled ? 1 : 0),
            CIVector(x: Double(profile.layerMapping.rawValue), y: develops ? 1 : grade,
                     z: e.revised ? -filterAmount : filterAmount, w: Double(filterIndex)),
            CIVector(x:e.scannerProfile == .off ? 0 : 1,
                     y:Double(PhotoFilmEffects.Illuminant.allCases.firstIndex(of:e.scannerIlluminant)!),
                     z:calibration.slope, w:e.flare),
            CIVector(x:anchor, y:develops ? grade : 1, z:deferScannerRendering ? 1 : e.scanSaturation/50, w:e.scanDensityCorrection/100),
            CIVector(x:shoulder, y:deferScannerRendering ? 0 : (e.scanMidtoneWarmth + warmth.x)/100, z:deferScannerRendering ? 0 : (e.scanHighlightWarmth + warmth.y)/100, w:(e.layerCalibration ?? 0)/100),
            CIVector(x:style.x,y:style.y,z:style.z,w:profile.scannerChroma / released.scannerChroma),
            vector(calibration.base), vector(calibration.middle), scanRows[0], scanRows[1], scanRows[2],
            CIVector(x:curves[0].x,y:curves[0].y,z:curves[0].z,w:curves[0].w),
            CIVector(x:curves[1].x,y:curves[1].y,z:curves[1].z,w:curves[1].w),
            CIVector(x:curves[2].x,y:curves[2].y,z:curves[2].z,w:curves[2].w),
            CIVector(x:paper.x,y:paper.y,z:paper.z,w:paper.w),
            vector(reciprocity), e.couplerAmount/100, e.extraSilver,
            CIVector(x:profile.toe,y:profile.shoulder,z:profile.bend,w:profile.maxDensity),
            CIVector(x:profile.layerGain.x,y:profile.layerGain.y,z:profile.layerGain.z,w:shift),
            vector(profile.printExposure(silver: silver)), CIVector(x:profile.middleDensity,y:calibration.black,z:profile.printGamma,w:Double(printMaterial * 13)),
            vector(profile.printBlack(light: PhotoFilmIllumination.spectrum(printIlluminant, wavelengths: PhotoFilmSpectralProfile.wavelengths), silver: silver)),
            vector(PhotoFilmMaterialProcessor.paperTail(profile, effects: e)),
            CIVector(x:layers.x,y:layers.y,z:layers.z,w:layers.w), profile.printLayers == nil ? 0 : PhotoFilmMaterialProcessor.printScale(profile),
            CIVector(x:skinLift.x,y:skinLift.y),
            // 鑲嵌以影像左上角為原點，與其他平台相同。
            CIVector(x:mosaic.x,y:mosaic.y,z:mosaic.y > 0 ? image.extent.minX - plate.x / mosaic.x : image.extent.minX,w:mosaic.y > 0 ? image.extent.maxY + plate.y / mosaic.x : image.extent.maxY)
        ]
        let displays = fading.displayed != .one
        let fades = fading.remaining != .one || printsTransparency, faded: [Any] = fades ? [vector(fading.remaining), vector(fading.shift)] + (displays ? [vector(fading.displayed)] : []) : []
        let sources: [Any] = [linear] + PhotoFilmSpectralReconstruction.planes
        func render(_ kernel: CIKernel, _ arguments: [Any]) -> CIImage? {
            kernel.apply(extent: image.extent, roiCallback: { input, rect in
                input == 0 || input >= 6 ? rect : PhotoFilmSpectralReconstruction.extent
            }, arguments: arguments)
        }
        let result: CIImage
        if interimage == .zero {
            guard let kernel = printsTransparency ? transparencyPrintKernel : shoulder > 0 ? (fades ? highlightFadingKernel : highlightKernel) : (displays ? displayKernel : fades ? fadingKernel : kernel),
                  let output = render(kernel, sources + [guide] + settings + faded) else { return image }
            result = output
        } else {
            // 抑制劑由顯影後的密度釋放，再於乳劑內擴散；先求整張釋放量，模糊後才套用。
            guard let kernels = interimageKernels, let main = printsTransparency ? transparencyPrintInterimageKernel : shoulder > 0 ? (fades ? highlightFadingInterimageKernel : highlightInterimageKernel) : (displays ? displayInterimageKernel : fades ? fadingInterimageKernel : kernels.main), let released = render(kernels.release, sources + [linear] + settings) else { return image }
            let arrived = radius > 0
                ? released.clampedToExtent().applyingFilter("CIGaussianBlur",parameters:[kCIInputRadiusKey:radius]).cropped(to:image.extent) : released
            guard let output = render(main, sources + [guide] + settings + faded + [arrived, vector(interimage)]) else { return image }
            result = output
        }
        var output = (result.matchedToWorkingSpace(from: linearSRGB) ?? image).cropped(to: image.extent)
        // 掃描／正片略過光學負片印相，改在成品套用光源色彩補償。
        // 曝光已在輸入亮度階段完成，此處只處理光源與黑白轉換。
        // 反差與掃描設定已在 kernel 計算，不重複套用。
        if compensatesPrintLight {
            var lighting = PhotoFilmEffects.neutral
            lighting.printIlluminant = e.printIlluminant
            output = PhotoFilmEffectsProcessor.applyPrint(to: output, effects: lighting)
            if stock.isMonochrome {
                output = PhotoImageEffectsProcessor.monochrome(output, profile: .desaturate)
            }
        }
        return PhotoFilmMaterialProcessor.printMaterial(to:output,effects:e,stock:stock)
    }

    static var kernelIsAvailable: Bool { compiled.kernel != nil }
    static var kernelCompilationError: String? { compiled.error }
    /// 先行編譯底片核心。可在解碼照片時於背景呼叫，算圖時便不必等待。
    /// 指定片種與設定時，只編譯那張照片會用到的光譜核心。
    public static func prepare(_ stock: PhotoFilmStock? = nil, effects: PhotoFilmEffects? = nil) {
        let interimage = (effects?.interimageAmount ?? 0) > 0
        if let stock, let effects, PhotoFilmScanner.shoulder(stock, effects: effects) > 0 {
            if interimage { _ = interimageKernels; _ = highlightInterimageKernel } else { _ = highlightKernel }
        } else {
            _ = compiled.error
            if interimage { _ = interimageKernels }
        }
        // 褪色的照片改用褪色核心；沒有褪色的照片不編譯。
        if let stock, let effects, (effects.dyeFading ?? 0) > 0, PhotoFilmFading.applies(to: stock), PhotoFilmScanner.shoulder(stock, effects: effects) == 0 {
            if effects.scannerProfile == .off, !stock.isReversal, (effects.displayLight ?? 0) > 0 {
                if interimage { _ = displayInterimageKernel } else { _ = displayKernel }
            } else if interimage { _ = fadingInterimageKernel } else { _ = fadingKernel }
        }
        _ = PhotoEmulsionExposureProcessor.kernelsAreAvailable
        PhotoFilmMetalStage.prepare()
    }

    /// Bake immutable profile constants once, not once per image or per slider.
    /// The GPU still integrates spectral transmission at runtime: nonlinear
    /// Beer-Lambert and print curves prevent collapse into a single RGB matrix.
    private static let compiled: (kernel: CIKernel?, error: String?) = {
        do {
            let kernel = try CIKernel.kernels(withMetalString: source(.standard))
                .first(where: { $0.name == "filmSpectral" })
            return (kernel, kernel == nil ? "filmSpectral kernel missing" : nil)
        } catch {
            return (nil, String(describing: error))
        }
    }()

    /// 層間效應與染料褪色各用獨立的核心，第一次啟用才編譯；一般算圖的核心與數值不受影響。
    static let interimageKernels: (release: CIKernel, main: CIKernel)? = {
        guard let release = kernel(.release), let main = kernel(.interimage) else { return nil }
        return (release, main)
    }()
    static let fadingKernel = kernel(.standard, fading: true)
    static let fadingInterimageKernel = kernel(.interimage, fading: true)
    /// 相片見光褪色另用一組核心，已儲存的褪色照片維持逐位元相同。相紙不經過掃描，不需要亮部收肩的版本。
    static let displayKernel = kernel(.standard, fading: true, display: true)
    static let displayInterimageKernel = kernel(.interimage, fading: true, display: true)
    /// 幻燈片印成相片的核心一律帶有褪色參數；沒有褪色時剩餘量為 1。
    static let transparencyPrintKernel = kernel(.standard, fading: true, printing: true)
    static let transparencyPrintInterimageKernel = kernel(.interimage, fading: true, printing: true)

    /// 掃描亮部以彩色相紙為準的片種，見 PhotoFilmScanner.Highlight。
    static let highlightKernel = kernel(.standard, highlight: true)
    static let highlightFadingKernel = kernel(.standard, fading: true, highlight: true)
    static let highlightInterimageKernel = kernel(.interimage, highlight: true)
    static let highlightFadingInterimageKernel = kernel(.interimage, fading: true, highlight: true)

    private static func kernel(_ variant: Variant, fading: Bool = false, display: Bool = false, printing: Bool = false, highlight: Bool = false) -> CIKernel? {
        try? CIKernel.kernels(withMetalString: source(variant, fading: fading, display: display, printing: printing, highlight: highlight)).first(where: { $0.name == "filmSpectral" })
    }

    private enum Variant { case standard, release, interimage }

    private static func source(_ variant: Variant, fading: Bool = false, display: Bool = false, printing: Bool = false, highlight: Bool = false) -> String {
        func f(_ value: Double) -> String {
            String(format: "%.10ef", locale: Locale(identifier: "en_US_POSIX"), value)
        }
        func v3(_ v: SIMD3<Double>) -> String { "float3(\(f(v.x)),\(f(v.y)),\(f(v.z)))" }
        func v4(_ x: Double, _ y: Double, _ z: Double, _ w: Double) -> String {
            "float4(\(f(x)),\(f(y)),\(f(z)),\(f(w)))"
        }
        func array(_ type: String, _ name: String, _ values: [String]) -> String {
            "constant \(type) \(name)[\(values.count)] = {\(values.joined(separator: ","))};\n"
        }
        let profiles = PhotoFilmSpectralProfile.all
        let scannerMatrix = PhotoFilmSpectralProfile.scannerToRGB
        let scanRows = (0..<3).map { r in
            SIMD3<Double>(scannerMatrix.columns.0[r], scannerMatrix.columns.1[r], scannerMatrix.columns.2[r])
        }
        var tables = array("float3", "spScanner", PhotoFilmSpectralProfile.scanner.map(v3))
        tables += array("float3", "spScanRows", scanRows.map(v3))
        tables += array("float3", "spSensitivity", profiles.flatMap(\.sensitivity).map(v3))
        tables += array("float3", "spCalibrated", profiles.flatMap(\.calibratedSensitivity).map(v3))
        tables += array("float3", "spNegativeDyes", profiles.flatMap(\.negativeDyes).map(v3))
        tables += array("float2", "spRedRefine", profiles.map { "float2(\(f($0.redLift)),\(f($0.leafCut)))" })
        tables += array("float3", "spCalibratedDyes", profiles.flatMap(\.calibratedDyes).map(v3))
        if printing { tables += array("float3", "spEnlargingDyes", profiles.flatMap { $0.enlargingDyes.isEmpty ? $0.calibratedDyes : $0.enlargingDyes }.map(v3)) }
        tables += array("float3", "spPrintSensitivity", (profiles.flatMap(\.printSensitivity) + PhotoFilmPrintMaterial.all.flatMap(\.sensitivity)).map(v3))
        tables += array("float3", "spPrintDyes", (profiles.flatMap(\.printDyes) + PhotoFilmPrintMaterial.all.flatMap(\.dyes)).map(v3))
        tables += array("float", "spBase", profiles.flatMap(\.baseDensity).map(f))
        tables += array("float4", "spPaper", profiles.map { v4($0.printSlope, $0.printMaxDensity, $0.printBias, $0.retainedSilver) })
        tables += array("float", "spScanChroma", profiles.map { f($0.scannerChroma) })
        tables += array("float4", "spMode", profiles.map { v4($0.monochrome ? 1 : 0, $0.additive ? 2 : ($0.reversal ? 1 : 0), 0, 0) })
        tables += array("float3", "spEV", profiles.map { v3($0.layerEV) })
        tables += array("float", "spFilters", PhotoFilmEffects.MonochromeFilter.allCases.flatMap { filter in
            PhotoFilmSpectralProfile.wavelengths.map { f(PhotoFilmSpectralProfile.filterTransmission(filter, wavelength: $0)) }
        })
        tables += array("float", "spLights", PhotoFilmEffects.Illuminant.allCases.flatMap {
            PhotoFilmIllumination.spectrum($0, wavelengths: PhotoFilmSpectralProfile.wavelengths).map(f)
        })
        let developed: String
        switch variant {
        case .standard: developed = ""
        case .release: developed = "return float4(density/curve.w*alpha,alpha);"
        case .interimage: developed = """
            float3 stops = log2(max(h, float3(1.0e-7)) / 0.18);
            float4 nearby = release.sample(release.transform(dest.coord()));
            float3 arrived = nearby.a > 0 ? nearby.rgb / nearby.a : float3(0);
            float3 shift = float3(0);
            for (int c = 0; c < 3; ++c) {
                // 與這一層同曝光的灰階，三層各會釋放多少；相減後均勻灰階的偏移為零。
                float3 grayEV = stops[c] * filmGain.xyz + spEV[stock] - reciprocity;
                float3 gray = float3(spDensity(grayEV + mode.z,layerR).r,
                                     spDensity(grayEV + mode.z,layerG).g,
                                     spDensity(grayEV + mode.z,layerB).b);
                gray = clamp(gray + spDensity(float3(mode.z),curve) - reference, float3(0),float3(curve.w)) / curve.w;
                shift[c] = interimage[c] * dot(spInterimage[c], gray - arrived);
            }
            ev += shift;
            density = float3(spDensity(ev + mode.z,layerR).r,
                             spDensity(ev + mode.z,layerG).g,
                             spDensity(ev + mode.z,layerB).b);
            density = clamp(density + spDensity(float3(mode.z),curve) - reference, float3(0),float3(curve.w));
            """
        }
        // 正片的透光光譜直接曝光在相紙上；相紙越亮密度越低，所以曲線的斜率為負。
        let enlarged = !printing ? "" : """
                float3 projected = float3(0), light = exp(-2.302585092994046f * density);
                if (mode.y > 1.5f && mosaic.y > 0.0f) light = mosaicLight(light, float2(dest.coord().x-mosaic.z, mosaic.w-dest.coord().y), mosaic.xy);
                int paperBase = int(scanDensity.w);
                for (int k = 0; k < 13; ++k) {
                    float3 slide = spEnlargingDyes[base + k];
                    float transmitted = mode.y > 1.5f ? dot(slide, light) : exp(-2.302585092994046f * dot(slide, density));
                    projected += spPrintSensitivity[paperBase + k] * spLights[printLight + k] * transmitted;
                }
                float3 printEV = log2(max(projected / printReference, float3(1.0e-12f)));
                density = paper.y / (1.0f + exp(-(printEV * paper.x + paper.z)));
                density += paperTail.z * (paper.y / (1.0f + exp(-(printEV * paperTail.x + paperTail.y))) - density);
                // 自我遮色只改變黃染料，灰階的偏移為零。
                float masked = printEV.z + dot(\(v3(PhotoFilmPrintMaterial.ilfochromeMask * PhotoFilmPrintMaterial.renderedContrast)), density) / paper.y;
                density.z = paper.y * mix(1.0f / (1.0f + exp(-(masked * paper.x + paper.z))), 1.0f / (1.0f + exp(-(masked * paperTail.x + paperTail.y))), paperTail.z);
            """
        return """
        #include <metal_stdlib>
        #include <CoreImage/CoreImage.h>
        using namespace metal;
        using namespace coreimage;
        \(tables)\(variant == .interimage ? PhotoFilmInterimage.metal : "")
        \(PhotoFilmScanner.metal(highlight: highlight))
        \(PhotoFilmScanner.inversionMetal)
        \(PhotoFilmMosaic.metal)
        \(PhotoFilmEffects.shoulder.replacingOccurrences(of: "vec3", with: "float3"))
        float3 spOutputTone(float3 rgb, float4 controls, float protection) {
            rgb = 0.18f * pow(max(rgb, float3(0)) / 0.18f, float3(controls.y));
            return rgb;
        }
        float3 spSoftplus(float3 v) {
            return max(v, float3(0.0)) + log(1.0 + exp(-abs(v)));
        }
        float3 spDensity(float3 ev, float4 curve) {
            return curve.w * (spSoftplus(curve.z * (ev - curve.x)) - spSoftplus(curve.z * (ev - curve.y)))
                / (curve.z * (curve.y - curve.x));
        }
        // Hardware texture interpolation has limited fractional precision.
        // Four exact texel centres + float arithmetic keep the 12-bit budget.
        float4 spLookup(coreimage::sampler table, float2 point) {
            float2 p=floor(point-0.5f)+0.5f, f=point-p;
            return mix(mix(table.sample(table.transform(p)),table.sample(table.transform(p+float2(1,0))),f.x),
                       mix(table.sample(table.transform(p+float2(0,1))),table.sample(table.transform(p+float2(1,1))),f.x),f.y);
        }
        [[ stitchable ]] float4 filmSpectral(coreimage::sampler input,
            coreimage::sampler table0, coreimage::sampler table1, coreimage::sampler table2, coreimage::sampler table3, coreimage::sampler table4,
            coreimage::sampler dirGuide, float stockIndex, float3 lights, float4 controls,
            float4 scanSettings, float4 scanTone, float4 scanLook, float4 scanStyle,
            float3 scanBase, float3 scanMiddle, float3 scanRow0, float3 scanRow1, float3 scanRow2,
            float4 layerR, float4 layerG, float4 layerB, float4 paperControl,
            float3 reciprocity, float coupler, float retainedSilver, float4 filmCurve, float4 filmGain, float3 printReference, float4 scanDensity, float3 printBlack, float3 paperTail, float4 paperLayers, float paperScale, float2 skinLift, float4 mosaic, \(fading ? "float3 remaining, float3 fadeShift, " : "")\(display ? "float3 displayed, " : "")\(variant == .interimage ? "coreimage::sampler release, float3 interimage, " : "")destination dest) {
            float4 image = input.sample(input.transform(dest.coord()));
            float alpha = isfinite(image.a) ? clamp(image.a, 0.0, 1.0) : 0.0;
            if (alpha <= 0.0) { return float4(0.0); }
            float3 rgb = image.rgb / alpha;
            rgb = select(float3(0.0), rgb, isfinite(rgb));
            rgb = clamp(rgb, float3(0.0), float3(65536.0));
            // Normalize by max channel: colour shape uses LHTSS; intensity is
            // never quantized into a LUT axis, including HDR and 12-bit ramps.
            float amplitude = max(rgb.x, max(rgb.y, rgb.z));
            int face = rgb.x >= rgb.y && rgb.x >= rgb.z ? 0 : (rgb.y >= rgb.z ? 1 : 2);
            float2 uv = amplitude > 0.0 ? float2(rgb[(face+1)%3],rgb[(face+2)%3])/amplitude : float2(0.0);
            float n = \(PhotoFilmSpectralReconstruction.dimension).0f;
            float2 coord = float2(0.5f, float(face)*n+0.5f) + uv*(n-1.0f);
            float4 bands0 = spLookup(table0,coord)*amplitude;
            float4 bands1 = spLookup(table1,coord)*amplitude;
            float4 bands2 = spLookup(table2,coord)*amplitude;
            float4 bands3 = spLookup(table3,coord)*amplitude;
            float4 bands4 = spLookup(table4,coord)*amplitude;
            int stock = clamp(int(stockIndex), 0, \(PhotoFilmStock.allCases.count - 1));
            int base = stock * 13;
            float4 mode = spMode[stock];
            mode.z = filmGain.w;
            mode.w = controls.x;
            float4 curve = filmCurve;
            float4 paper = paperControl;
            int printLight = clamp(int(lights.x), 0, \(PhotoFilmEffects.Illuminant.allCases.count - 1)) * 13;
            int viewLight = clamp(int(lights.y), 0, \(PhotoFilmEffects.Illuminant.allCases.count - 1)) * 13;
            int filterBase = clamp(int(controls.w), 0, 4) * 13;
            float3 h = float3(0.0), norm = float3(0.0);
            for (int k = 0; k < 13; ++k) {
                float transmission = mode.x > 0.5 ? (controls.z < 0.0f ? pow(spFilters[filterBase + k], -controls.z) : mix(1.0, spFilters[filterBase + k], controls.z)) : 1.0;
                float3 sensitivity = mix(spSensitivity[base + k], spCalibrated[base + k], scanLook.w) * transmission;
                float radiance = k < 3 ? bands0[k] : (k < 6 ? bands1[k-3] : (k < 9 ? bands2[k-6] : (k < 12 ? bands3[k-9] : bands4.x)));
                h += radiance * sensitivity;
                norm += sensitivity;
            }
            h /= norm;
            float2 redRefine = spRedRefine[stock] * scanLook.w;
            h.x += redRefine.x * max(0.0f, h.x - h.y);
            h.x *= 1.0f - redRefine.y * smoothstep(0.0f, \(f(PhotoFilmSensitivityData.leafSpan)), (h.y - max(h.x, h.z)) / max(h.y, 1.0e-9f));
            float warm = rgb.x / max(rgb.y, 1.0e-9f), soft = rgb.y / max(rgb.z, 1.0e-9f);
            float skin = smoothstep(1.0f, 1.5f, warm) * (1.0f - smoothstep(3.0f, 5.0f, warm)) * smoothstep(0.75f, 1.1f, soft) * (1.0f - smoothstep(1.9f, 3.0f, soft));
            h.xz *= 1.0f + skinLift * skin;
            \(PhotoFilmLayerMapping.metal)
            float3 ev = log2(max(h, float3(1.0e-7)) / 0.18) * filmGain.xyz + spEV[stock];
            ev -= reciprocity;
            float3 density = float3(spDensity(ev + mode.z,layerR).r,
                                   spDensity(ev + mode.z,layerG).g,
                                   spDensity(ev + mode.z,layerB).b);
            float3 reference = float3(spDensity(float3(mode.z),layerR).r,
                                     spDensity(float3(mode.z),layerG).g,
                                     spDensity(float3(mode.z),layerB).b);
            density = clamp(density + spDensity(float3(mode.z),curve) - reference, float3(0),float3(curve.w));
            \(developed)
            if(coupler>0) {
                float4 guide=dirGuide.sample(dirGuide.transform(dest.coord()));
                float3 neighboring=guide.a>0 ? max(guide.rgb/guide.a,float3(0)):float3(0);
                // 有界準穩態 DIR 近似：鄰域曝光調制釋放量、跨色層飽和抑制。
                float3 activation=density*clamp((neighboring+0.02f)/(rgb+0.02f),float3(0.25f),float3(4));
                float3 inhibitor=activation/(1+activation);
                float3 cross=float3(dot(inhibitor,float3(0.1f,0.55f,0.35f)),
                                    dot(inhibitor,float3(0.4f,0.1f,0.5f)),
                                    dot(inhibitor,float3(0.55f,0.35f,0.1f)));
                density*=1-0.35f*coupler*cross;
            }
            if (scanSettings.x > 0.5) {
                int scanLight=clamp(int(scanSettings.y),0,\(PhotoFilmEffects.Illuminant.allCases.count - 1))*13;
                float3 measured=float3(0), white=float3(0);
                float3 material=mode.y>0.5 ? curve.w-density : density, open=float3(0);
                // 加色網屏：三種濾色片的透光量相加。
                if(mode.y>1.5) {
                    open=exp(-2.302585092994046f*material);
                    if(mosaic.y>0.0f) open=mosaicLight(open,float2(dest.coord().x-mosaic.z,mosaic.w-dest.coord().y),mosaic.xy);
                    open*=exp(-2.302585092994046f*retainedSilver*dot(material,float3(0.2126f,0.7152f,0.0722f)));
                }
                for(int k=0;k<13;++k) {
                    float optical=(mode.y>0.5 ? 0.0f : spBase[base+k])
                        +(mode.x>0.5 ? material.x : dot(mix(spNegativeDyes[base+k],spCalibratedDyes[base+k],scanLook.w),\(fading ? "material*remaining" : "material")))
                        +retainedSilver*dot(material,float3(0.2126f,0.7152f,0.0722f));
                    float3 sensor=spScanner[k]*spLights[scanLight+k];
                    if(mode.y>1.5) measured+=sensor*dot(spCalibratedDyes[base+k],open);
                    else measured+=sensor*exp(-2.302585092994046f*optical);
                    white+=sensor;
                }
                float3 positive;
                if(mode.y>0.5) {
                    float3 t=(measured/white+scanSettings.w)/(1+scanSettings.w);
                    positive=mode.x>0.5 ? float3(t.x) : max(float3(0),float3(dot(t,spScanRows[0]),dot(t,spScanRows[1]),dot(t,spScanRows[2])));
                    positive=0.18f*pow(max(positive,float3(1e-12f))/0.18f*exp2(scanTone.x),float3(scanTone.y));
                    // 保留銀與反差都會使白色偏離白點；兩者都是中性時不經過這裡。
                    if(scanTone.x!=0.0f || scanTone.y!=1.0f) positive=contrastShoulder(positive,scanTone.y*(1.0f+retainedSilver));
                } else {
                    float3 t=(measured/scanBase+scanSettings.w)/(1+scanSettings.w);
                    float3 logD=-log10(max(t,float3(1e-12f)))-scanMiddle\(fading ? "-fadeShift" : "");
                    float3 unmixed=float3(dot(logD,scanRow0),dot(logD,scanRow1),dot(logD,scanRow2));
                    if(mode.x<0.5f && scanTone.w>0.0f)
                        unmixed=spUnmix(logD+scanMiddle,stock,scanLight,scanDensity.x,curve.w,scanBase,scanMiddle,scanRow0,scanRow1,scanRow2);
                    float3 stops=mix(logD,unmixed,scanTone.w)/scanSettings.z;
                    if(scanDensity.y>0.0f)
                        stops=log2(max((exp2(stops)-scanDensity.y)/(1.0f-scanDensity.y),float3(1e-12f)));
                    stops+=scanTone.x;
                    positive=1/(1+exp(-clamp(-1.516347489f+stops*0.693147181f*scanTone.y,float3(-40),float3(40))));
                    positive=scanRenderIntent(positive,paper,spScanChroma[stock]*scanStyle.w,mode.x\(highlight ? ",scanLook.x" : ""));
                }
                return float4(spOutputTone(scanGrade(positive,scanTone,scanLook,scanStyle,mode.x),controls,lights.z)*alpha,alpha);
            }
            if (mode.y > 0.5) {
                // Positive reversal film goes straight to viewing, no fictitious
                // second negative. Contrast pivots around 18% transmission.
                float anchor = 0.744727494896694;
                density = max(float3(0.0), anchor + (curve.w - density - anchor));
                \(fading ? "float3 lost = density * (1.0f - remaining);" : "")
                density += retainedSilver * dot(density,float3(0.2126f,0.7152f,0.0722f));
                \(fading ? "density -= lost;" : "")
                \(enlarged)
            } else {
                float3 printH = float3(0.0);
                int printBase = int(scanDensity.w);
                for (int k = 0; k < 13; ++k) {
                    float optical = spBase[base + k] + (mode.x > 0.5 ? density.x : dot(spNegativeDyes[base + k], density))
                        + retainedSilver*dot(density,float3(0.2126f,0.7152f,0.0722f));
                    printH += spPrintSensitivity[printBase + k] * spLights[printLight + k] * exp(-2.302585092994046 * optical);
                }
                // Develop the print baseline before the shared output controls.
                float3 printEV = log2(max(printH / printReference, float3(1.0e-12)));
                if (printBlack.x > 0.0f)
                    printEV = -scanDensity.z*log2(max((exp2(-printEV/scanDensity.z)-printBlack)/(1.0f-printBlack),float3(1e-4f)));
                // 電影拷貝片的紅、藍感光層與綠層的反差不同，中灰不變。
                if (paperScale > 0.0f)
                    printEV.xz *= paperLayers.xz + paperLayers.yw * tanh(clamp(printEV.xz * paperScale, -10.0f, 10.0f));
                density = paper.y / (1.0 + exp(-(printEV * paper.x + paper.z)));
                // 原廠相紙由快、慢兩種乳劑相加而成。
                if (paperTail.z > 0.0f)
                    density += paperTail.z * (paper.y / (1.0f + exp(-(printEV * paperTail.x + paperTail.y))) - density);
                // 銀不褪色，加上銀之後再扣除褪去的染料；泛黃則增加黃染料。
                \(fading ? "float3 lost = density * (1.0f - remaining) - fadeShift;" : "")
                // 見光褪色：染料依自己吸收的光分解，亮部損失的比例較大。
                \(display ? "lost = density - log(1.0f + (exp(2.302585093f * density) - 1.0f) * displayed) / 2.302585093f * remaining - fadeShift;" : "")
                density += paper.w * dot(density, float3(0.2126, 0.7152, 0.0722));
                \(fading ? "density -= lost;" : "")
            }
            if (mode.x > 0.5) {
                float silverTransmission = exp(-2.302585092994046 * density.x);
                return float4(spOutputTone(float3(silverTransmission),controls,lights.z) * alpha, alpha);
            }
            float3 scan = float3(0.0), open = float3(0.0);
            if (\(printing ? "false" : "mode.y > 1.5")) {
                open = exp(-2.302585092994046f * density);
                if (mosaic.y > 0.0f) open = mosaicLight(open, float2(dest.coord().x-mosaic.z, mosaic.w-dest.coord().y), mosaic.xy);
            }
            for (int k = 0; k < 13; ++k) {
                float3 dyes = \(printing ? "false" : "mode.y > 0.5") ? mix(spNegativeDyes[base + k], spCalibratedDyes[base + k], scanLook.w) : spPrintDyes[int(scanDensity.w) + k];
                float transmitted = \(printing ? "false" : "mode.y > 1.5") ? dot(dyes, open) : exp(-2.302585092994046 * dot(dyes, density));
                scan += spScanner[k] * spLights[viewLight + k] * transmitted;
            }
            float3 result = float3(dot(scan, spScanRows[0]), dot(scan, spScanRows[1]), dot(scan, spScanRows[2]));
            result = max(result, float3(0.0));
            return float4(spOutputTone(result,controls,lights.z) * alpha, alpha);
        }
        """
    }
}
