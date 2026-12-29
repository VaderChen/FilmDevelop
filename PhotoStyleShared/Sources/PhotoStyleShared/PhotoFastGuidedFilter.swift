import CoreImage

enum PhotoFastGuidedFilter {
    private static let squaredKernel = PhotoGPUColorKernel.make("guidedSquared", parameters: "__sample source", body: """
        float value = source.r * source.r;
        return vec4(value, value, value, source.a);
    """)

    private static let coefficientsKernel = PhotoGPUColorKernel.make("guidedCoefficients", parameters: "__sample mean, __sample correlation, float epsilon", body: """
        float variance = max(correlation.r - mean.r * mean.r, 0.0);
        float slope = variance / (variance + epsilon);
        float intercept = mean.r * (1.0 - slope);
        return vec4(slope, intercept, 0.0, 1.0);
    """)

    private static let reconstructionKernel = CIKernel(source: """
    kernel vec4 guidedReconstruction(sampler guide, sampler coefficients, vec2 origin, vec2 scale) {
        // 先在係數像素中心求值，再做雙線性插值，固定非線性統計與上採樣的順序。
        vec2 position = (destCoord() - origin) * scale - vec2(0.5);
        vec2 corner = floor(position) + vec2(0.5);
        vec2 fraction = fract(position);
        vec4 a = sample(coefficients, samplerTransform(coefficients, corner));
        vec4 b = sample(coefficients, samplerTransform(coefficients, corner + vec2(1.0, 0.0)));
        vec4 c = sample(coefficients, samplerTransform(coefficients, corner + vec2(0.0, 1.0)));
        vec4 d = sample(coefficients, samplerTransform(coefficients, corner + vec2(1.0, 1.0)));
        vec4 coefficient = mix(mix(a, b, fraction.x), mix(c, d, fraction.x), fraction.y);
        vec4 source = sample(guide, samplerTransform(guide, destCoord()));
        float value = coefficient.r * source.r + coefficient.g;
        return vec4(value, value, value, source.a);
    }
    """)

    private static let channelsSquaredKernel = PhotoGPUColorKernel.make("guidedChannelsSquared", parameters: "__sample source", body: """
        return vec4(source.rgb * source.rgb, source.a);
    """)

    private static let channelsSlopeKernel = PhotoGPUColorKernel.make("guidedChannelsSlope", parameters: "__sample mean, __sample correlation, float epsilon", body: """
        vec3 variance = max(correlation.rgb - mean.rgb * mean.rgb, vec3(0.0));
        return vec4(variance / (variance + vec3(epsilon)), 1.0);
    """)

    private static let channelsInterceptKernel = PhotoGPUColorKernel.make("guidedChannelsIntercept", parameters: "__sample mean, __sample correlation, float epsilon", body: """
        vec3 variance = max(correlation.rgb - mean.rgb * mean.rgb, vec3(0.0));
        vec3 slope = variance / (variance + vec3(epsilon));
        return vec4(mean.rgb * (vec3(1.0) - slope), 1.0);
    """)

    private static let channelsReconstructionKernel = CIKernel(source: """
    vec3 coefficientAt(sampler field, vec2 corner, vec2 fraction) {
        vec4 a = sample(field, samplerTransform(field, corner));
        vec4 b = sample(field, samplerTransform(field, corner + vec2(1.0, 0.0)));
        vec4 c = sample(field, samplerTransform(field, corner + vec2(0.0, 1.0)));
        vec4 d = sample(field, samplerTransform(field, corner + vec2(1.0, 1.0)));
        return mix(mix(a, b, fraction.x), mix(c, d, fraction.x), fraction.y).rgb;
    }
    kernel vec4 guidedChannelsReconstruction(sampler guide, sampler slopes, sampler intercepts, vec2 origin, vec2 scale) {
        vec2 position = (destCoord() - origin) * scale - vec2(0.5);
        vec2 corner = floor(position) + vec2(0.5);
        vec2 fraction = fract(position);
        vec4 source = sample(guide, samplerTransform(guide, destCoord()));
        vec3 value = coefficientAt(slopes, corner, fraction) * source.rgb + coefficientAt(intercepts, corner, fraction);
        return vec4(value, source.a);
    }
    """)

    /// 每格讀取最近的四個來源像素再內插，與 C++／Vulkan 引擎的 axis_taps 相同。
    /// 取樣點都落在像素中心；若改用 CIImage 的仿射縮小，Core Image 會依前後運算
    /// 更換前置濾波或調換計算順序，同一張遮罩會隨分塊與運算圖改變。
    private static let sampleKernel = CIKernel(source: """
    kernel vec4 guidedSample(sampler source, vec2 origin, vec2 scale, vec2 last) {
        vec2 position = destCoord() * scale - vec2(0.5);
        vec2 corner = floor(position);
        vec2 fraction = floor((position - corner) * 256.0 + 0.5) / 256.0;
        vec2 near = origin + clamp(corner, vec2(0.0), last) + vec2(0.5);
        vec2 far = origin + clamp(corner + vec2(1.0), vec2(0.0), last) + vec2(0.5);
        vec4 a = sample(source, samplerTransform(source, near));
        vec4 b = sample(source, samplerTransform(source, vec2(far.x, near.y)));
        vec4 c = sample(source, samplerTransform(source, vec2(near.x, far.y)));
        vec4 d = sample(source, samplerTransform(source, far));
        return mix(mix(a, b, fraction.x), mix(c, d, fraction.x), fraction.y);
    }
    """)

    private static func sample(_ image: CIImage, with sampling: PhotoFilterSampling) -> CIImage {
        let extent = sampling.extent
        return sampleKernel?.apply(
            extent: sampling.sampledExtent,
            roiCallback: { _, rect in rect.applying(sampling.upsample).insetBy(dx: -2, dy: -2).intersection(extent) },
            arguments: [image, CIVector(x: extent.minX, y: extent.minY),
                CIVector(x: sampling.upsample.a, y: sampling.upsample.d),
                CIVector(x: max(0, extent.width - 1), y: max(0, extent.height - 1))]
        ) ?? sampling.sample(image)
    }

    private struct Grid {
        let sampling: PhotoFilterSampling
        let radius: CGFloat
        init?(extent: CGRect, maximumSampleShortEdge: CGFloat) {
            let shortEdge = max(min(extent.width, extent.height), 1)
            guard maximumSampleShortEdge.isFinite, maximumSampleShortEdge > 0,
                  let sampling = PhotoFilterSampling(extent: extent, scale: min(maximumSampleShortEdge / shortEdge, 0.5)) else { return nil }
            self.sampling = sampling
            radius = windowRadius(sampling.sampledExtent.size)
        }
    }

    /// 視窗半徑依取樣格的短邊決定。
    static func windowRadius(_ grid: CGSize) -> CGFloat { min(max(max(min(grid.width, grid.height), 1) / 32, 2), 8) }

    /// RGB 三個通道各自以自身為引導，公式與逐一呼叫 `smooth` 相同；
    /// 縮小、視窗平均與上採樣只做一次，來源也只讀取一次。
    static func smoothChannels(
        _ image: CIImage,
        maximumSampleShortEdge: CGFloat = 256,
        epsilon: Float = 0.0025,
        renderContext: CIContext? = nil
    ) -> CIImage {
        let extent = image.extent
        guard epsilon.isFinite, epsilon > 0,
              let grid = Grid(extent: extent, maximumSampleShortEdge: maximumSampleShortEdge) else { return image }
        let sampling = grid.sampling, radius = grid.radius, bounds = sampling.sampledExtent
        // 斜率與截距分開渲染；先固定取樣格，避免整張來源被讀取兩次。
        let sampled = settle(sample(image, with: sampling), context: renderContext, cache: false)
        guard let channelsSquaredKernel, let channelsSlopeKernel, let channelsInterceptKernel, let channelsReconstructionKernel,
              let squared = channelsSquaredKernel.apply(extent: bounds, arguments: [sampled]) else { return fallback(image) }
        let mean = boxBlur(sampled, radius: radius), correlation = boxBlur(squared, radius: radius)
        guard let slope = channelsSlopeKernel.apply(extent: bounds, arguments: [mean, correlation, epsilon]),
              let intercept = channelsInterceptKernel.apply(extent: bounds, arguments: [mean, correlation, epsilon]) else { return fallback(image) }
        let slopes = settle(boxBlur(slope, radius: radius), context: renderContext)
        let intercepts = settle(boxBlur(intercept, radius: radius), context: renderContext)
        return channelsReconstructionKernel.apply(
            extent: extent,
            roiCallback: { index, rect in
                index == 0 ? rect : rect.applying(sampling.downsample).insetBy(dx: -1, dy: -1)
            },
            arguments: [image, slopes.clampedToExtent(), intercepts.clampedToExtent(),
                CIVector(x: extent.minX, y: extent.minY),
                CIVector(x: sampling.downsample.a, y: sampling.downsample.d)]
        )?.cropped(to: extent) ?? fallback(image)
    }

    static func smooth(
        _ image: CIImage,
        maximumSampleShortEdge: CGFloat = 256,
        epsilon: Float = 0.0025,
        renderContext: CIContext? = nil
    ) -> CIImage {
        let extent = image.extent
        guard epsilon.isFinite, epsilon > 0,
              let grid = Grid(extent: extent, maximumSampleShortEdge: maximumSampleShortEdge) else { return image }
        let sampling = grid.sampling, radius = grid.radius
        // 固定低解析度取樣格，再計算平方與視窗統計，避免跨縮放融合改變計算順序。
        let sampled = sample(image, with: sampling).insertingIntermediate()

        guard let squaredKernel,
              let coefficientsKernel,
              let reconstructionKernel,
              let squared = squaredKernel.apply(
                extent: sampled.extent,
                arguments: [sampled]
              ) else {
            return fallback(image)
        }

        let mean = boxBlur(sampled, radius: radius)
        let correlation = boxBlur(squared, radius: radius)
        guard let coefficients = coefficientsKernel.apply(
            extent: sampled.extent,
            arguments: [mean, correlation, epsilon]
        ) else {
            return fallback(image)
        }

        let averagedCoefficients = settle(boxBlur(coefficients, radius: radius), context: renderContext)
        return reconstructionKernel.apply(
            extent: extent,
            roiCallback: { index, rect in
                index == 0 ? rect : rect.applying(sampling.downsample).insetBy(dx: -1, dy: -1)
            },
            arguments: [image, averagedCoefficients.clampedToExtent(),
                CIVector(x: extent.minX, y: extent.minY),
                CIVector(x: sampling.downsample.a, y: sampling.downsample.d)]
        )?.cropped(to: extent) ?? fallback(image)
    }

    /// 係數固定在低解析度像素格後才上採樣，讓預覽、匯出與分塊渲染遵循相同算法。
    /// 有 context 時立即算成一張小圖，後續每一塊直接取用；分塊匯出時實測明顯快於
    /// 只依賴 Core Image 的中間快取。沒有 context 時仍交給快取，只允許至多 16 MiB
    /// 的浮點係數圖常駐 GPU。兩條路徑的數值相同。
    private static func settle(_ image: CIImage, context: CIContext?, cache: Bool = true) -> CIImage {
        let bounds = image.extent.integral
        let small = bounds.width > 0 && bounds.height > 0 && bounds.width * bounds.height <= 1_048_576
        if small, let context { return PhotoFilmFieldSnapshot.resolve(image, context: context) }
        return image.insertingIntermediate(cache: cache && small)
    }

    private static func boxBlur(_ image: CIImage, radius: CGFloat) -> CIImage {
        PhotoBoxMeanFilter.apply(image, radius: radius)
    }

    private static func fallback(_ image: CIImage) -> CIImage {
        let shortEdge = max(min(image.extent.width, image.extent.height), 1)
        let radius = min(max(shortEdge / 64, 2), 24)
        return image
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [
                kCIInputRadiusKey: radius
            ])
            .cropped(to: image.extent)
    }
}
