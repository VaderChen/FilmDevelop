import CoreImage
import Foundation
import Metal
import simd

/// 流程中一個已算成點陣的階段：線性 extended sRGB、預乘 alpha 的 FP32，第 0 列是影像頂端。
public struct PhotoMetalPixels {
    let memory: MTLBuffer, width: Int, height: Int, rowTexels: Int
    /// 同一份點陣的檢視，左下角為原點；供仍使用 Core Image 的部分讀取。
    let image: CIImage
    public init(memory: MTLBuffer, image: CIImage, width: Int, height: Int, rowBytes: Int) {
        self.memory = memory
        self.image = image
        self.width = width
        self.height = height
        rowTexels = rowBytes / 16
    }
}

/// 直接在點陣上計算的階段。含模糊的階段若交給 Core Image，每個圖塊都要重建運算圖，並為每次模糊多寫幾張
/// 中間貼圖；同樣的運算約慢三倍。公式與對應的運算圖相同。
/// 沒有統一記憶體的裝置或任何失敗都傳回 false，由呼叫端改用運算圖。
public enum PhotoFilmMetalStage {
    public typealias Pass = (_ source: PhotoMetalPixels, _ destination: PhotoMetalPixels) -> Bool

    /// 乳劑的光學模糊，對應 PhotoFilmMaterialProcessor.emulsion。不需要計算時為 nil。
    public static func emulsionBlur(effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> Pass? {
        let e = effects.clamped(), amount = e.emulsionMTF / 100 * min(1, max(0, strength))
        guard amount > 0, let resources else { return nil }
        return { source, destination in
            let scale = Double(max(source.width, source.height)) / 3000 * 36 / e.relativeWidthMM(stock)
            var parameters = Parameters(source, amount: amount)
            return resources.run(source, destination, &parameters, sigma: .init(1.8, 1.2, 0.8) * scale, texelBytes: 16) { pass in
                pass.tile(resources.colorRows, to: pass.first, padded: true)
                pass.tile(resources.colorColumns, from: pass.first, to: destination.memory)
            }
        }
    }

    /// 原廠清晰度，對應 PhotoFilmMaterialProcessor.sharpness。不需要計算時為 nil。
    public static func sharpness(effects: PhotoFilmEffects, strength: Double, stock: PhotoFilmStock?) -> Pass? {
        let e = effects.clamped()
        guard let (amount, sharpness) = PhotoFilmSharpness.active(effects: e, strength: strength, stock: stock), let resources else { return nil }
        return { source, destination in
            let scale = Double(max(source.width, source.height)) / e.visibleWidthMM / 1000
            var parameters = Parameters(source, amount: amount)
            parameters.curve = SIMD3<Float>(sharpness.share)
            let widths = sharpness.pixelWidths(scale: scale)
            let core = weights(.init(widths.core, widths.edge)), spread = weights(.init(widths.spread, 0))
            let radius = max(core.count, spread.count) - 1
            let padded = [core, spread].flatMap { $0 + [SIMD4<Float>](repeating: .zero, count: radius + 1 - $0.count) }
            parameters.layers = .init(Float(sharpness.edge), Float(spread.count - 1), 0)
            return resources.run(source, destination, &parameters, sigma: .zero, table: padded, texelBytes: 16) { pass in
                pass.encoder.setBuffer(pass.second, offset: 0, index: 6)
                pass.tile(resources.opticsRows, to: pass.first, padded: true)
                pass.tile(resources.opticsColumns, from: pass.first, to: destination.memory)
            }
        }
    }

    /// 柔光，對應 PhotoFilmEffectsProcessor.applyBloom。不需要計算時為 nil。
    /// 模糊很寬，先把亮部能量平均縮小到寬度剩 4–8 像素再模糊；縮小與放大造成的擴散已從寬度扣除。
    /// 縮小後的場四周多一格，內容是最外側像素的值；影像外因此沿用邊緣像素，而不是邊緣一整格的平均。
    public static func bloom(effects: PhotoFilmEffects, strength: Double) -> Pass? {
        let e = effects.clamped(), amount = PhotoFilmEffects.effectAmount(e.bloomAmount) * (strength.isFinite ? min(1, max(0, strength)) : 0)
        guard amount > 0, let resources else { return nil }
        return { source, destination in
            var sigma = Double(max(source.width, source.height)) * e.bloomRadius / 100 * e.frameScale, step = 1
            while sigma / Double(step) >= 8 { step *= 2 }
            let f = Double(step)
            if step > 1 { sigma = ((sigma * sigma - (f * f - 1) / 12 - f * f / 6) / (f * f)).squareRoot() }
            var parameters = Parameters(source, amount: amount)
            parameters.destinationTexels = Int32(destination.rowTexels)
            parameters.fieldSize = .init(Int32((source.width + step - 1) / step + 2), Int32((source.height + step - 1) / step + 2))
            parameters.fieldScale = Float(1 / f)
            parameters.threshold = Float(PhotoFilmEffects.linearLightThreshold(e.bloomThreshold))
            parameters.radius = Int32(step)
            let width = Int(parameters.fieldSize.x), height = Int(parameters.fieldSize.y)
            guard let commands = resources.queue.makeCommandBuffer(),
                  let energy = resources.device.makeBuffer(length: width * height * 16, options: .storageModePrivate),
                  let first = commands.makeComputeCommandEncoder() else { return false }
            resources.encode(first, resources.bloomEnergy, parameters, input: nil, output: energy, source: source.memory, width, height)
            first.endEncoding()
            guard let spread = resources.blur(energy, width: width, height: height, sigma: sigma, commands),
                  let last = commands.makeComputeCommandEncoder() else { return false }
            resources.encode(last, resources.bloomCompose, parameters, input: spread, output: destination.memory, source: source.memory, source.width, source.height)
            last.endEncoding()
            commands.commit()
            commands.waitUntilCompleted()
            return commands.status == .completed
        }
    }

    /// 對一張緊密排列的 FP32 點陣做高斯模糊，邊緣外沿用邊緣像素；commands 完成後才有內容。
    static func blur(_ input: MTLBuffer, width: Int, height: Int, sigma: Double, _ commands: MTLCommandBuffer) -> MTLBuffer? {
        resources?.blur(input, width: width, height: height, sigma: sigma, commands)
    }

    /// 顯影與顯影劑特性，對應 PhotoFilmDevelopmentProcessor.apply 之後接 PhotoDeveloperChemistryProcessor.apply。
    /// 顯影倍率在讀取來源時直接乘上，兩者只寫一次成品。chemistry 為 nil 時只算顯影；都不需要計算時為 nil。
    public static func development(effects: PhotoFilmEffects, chemistry: PhotoDeveloperSettings?, strength: Double, monochrome: Bool) -> Pass? {
        let effects = effects.clamped()
        var s = (chemistry ?? .neutral).clamped()
        if monochrome { s.red = 0; s.green = 0; s.blue = 0 }
        let amount = strength.isFinite ? min(1, max(0, strength)) : 0
        let reacts = PhotoFilmDevelopmentProcessor.Plan(size: .init(width: 1, height: 1), effects: effects, strength: strength) != nil
        let responds = amount > 0 && s != .neutral
        guard reacts || responds, let resources else { return nil }
        return { source, destination in
            let longEdge = Double(max(source.width, source.height))
            var parameters = Parameters(source, amount: amount)
            let plan = PhotoFilmDevelopmentProcessor.Plan(size: .init(width: source.width, height: source.height), effects: effects, strength: strength)
            var prepare: ((MTLCommandBuffer) -> MTLBuffer?)?
            if let plan {
                let width = Int(plan.fieldSize.width.rounded(.up)), height = Int(plan.fieldSize.height.rounded(.up))
                parameters.fieldSize = .init(Int32(width), Int32(height))
                parameters.fieldScale = Float(plan.scale)
                prepare = { commands in
                    guard let field = PhotoFilmDevelopmentField.field(width: width, height: height),
                          resources.reduce(source, scale: Double(plan.scale), to: field, commands) else { return nil }
                    return PhotoFilmDevelopmentField.encode(field, reaction: plan.reaction, supplied: plan.replenishment, amount: plan.amount,
                                                            steps: plan.steps, weights: plan.weights, radius: plan.radius, into: commands)
                }
            }
            guard responds else {
                return resources.run(source, destination, &parameters, sigma: .zero, texelBytes: 8, prepare: prepare) { pass in
                    pass.tile(resources.develop, to: destination.memory)
                }
            }
            let response = PhotoDeveloperResponse(s, longEdge: longEdge, monochrome: monochrome, revised: effects.revised, frame: effects.frame, gridStart: effects.gridStart)
            parameters.curve = .init(response.curve)
            parameters.layers = .init(Float(s.red / 100), Float(s.green / 100), Float(s.blue / 100))
            parameters.detail = .init(response.detail)
            parameters.coordinateScale = Float(response.coordinateScale)
            parameters.coordinateOrigin = .init(response.origin)
            let sigma = s.acutance > 0 ? response.radius : 0
            return resources.run(source, destination, &parameters, sigma: .init(repeating: sigma), texelBytes: 8, prepare: prepare) { pass in
                if sigma > 0 {
                    pass.tile(resources.density, to: pass.first, padded: true, wide: true)
                    pass.tile(resources.densityRows, from: pass.first, to: pass.second, padded: true)
                }
                pass.tile(response.origin == .zero ? resources.response : resources.responseFromOrigin, from: pass.second, to: destination.memory)
            }
        }
    }

    private struct Parameters {
        var origin = SIMD2<Int32>(), size = SIMD2<Int32>(), image: SIMD2<Int32>
        var sourceTexels: Int32, destinationTexels: Int32 = 0, scratchTexels: Int32 = 0, radius: Int32 = 0
        var curve = SIMD3<Float>(), layers = SIMD3<Float>(), detail = SIMD3<Float>()
        var fieldSize = SIMD2<Int32>(repeating: 1), fieldScale: Float = 0
        var coordinateScale: Float = 1, amount: Float, threshold: Float = 0
        var coordinateOrigin = SIMD2<Float>()
        init(_ source: PhotoMetalPixels, amount: Double) {
            self.init(image: .init(Int32(source.width), Int32(source.height)), rowTexels: source.rowTexels, amount: amount)
        }
        init(image: SIMD2<Int32>, rowTexels: Int, amount: Double) {
            self.image = image
            sourceTexels = Int32(rowTexels)
            self.amount = Float(amount)
        }
    }

    typealias Axis = (taps: Int, starts: [Int32], weights: [Float])
    private static let tileEdge = 1024

    /// 一個圖塊的編碼狀態。暫存只涵蓋一個圖塊，各圖塊依序重用。
    private struct TilePass {
        let encoder: MTLComputeCommandEncoder
        let first: MTLBuffer, second: MTLBuffer
        let width: Int, height: Int, radius: Int
        /// padded：上下各多算一個半徑，供直向模糊讀取；wide：左右也多算，供橫向模糊讀取。
        func tile(_ state: MTLComputePipelineState, from input: MTLBuffer? = nil, to output: MTLBuffer, padded: Bool = false, wide: Bool = false) {
            encoder.setComputePipelineState(state)
            encoder.setBuffer(input, offset: 0, index: 0)
            encoder.setBuffer(output, offset: 0, index: 1)
            encoder.dispatchThreads(.init(width: width + (wide ? 2 * radius : 0), height: height + (padded ? 2 * radius : 0), depth: 1),
                                    threadsPerThreadgroup: .init(width: 32, height: 8, depth: 1))
        }
    }

    private struct Resources: @unchecked Sendable {
        let device: MTLDevice, queue: MTLCommandQueue
        let colorRows, colorColumns, opticsRows, opticsColumns, develop, density, densityRows, response, responseFromOrigin, reduceRows, reduceColumns, resizeColumns, blurRows, blurColumns, bloomEnergy, bloomCompose: MTLComputePipelineState

        func encode(_ encoder: MTLComputeCommandEncoder, _ state: MTLComputePipelineState, _ parameters: Parameters, input: MTLBuffer?, output: MTLBuffer,
                    source: MTLBuffer?, _ width: Int, _ height: Int) {
            var parameters = parameters
            encoder.setComputePipelineState(state)
            encoder.setBytes(&parameters, length: MemoryLayout<Parameters>.stride, index: 2)
            encoder.setBuffer(input, offset: 0, index: 0)
            encoder.setBuffer(output, offset: 0, index: 1)
            encoder.setBuffer(source, offset: 0, index: 4)
            encoder.dispatchThreads(.init(width: width, height: height, depth: 1), threadsPerThreadgroup: .init(width: 32, height: 8, depth: 1))
        }

        func blur(_ input: MTLBuffer, width: Int, height: Int, sigma: Double, _ commands: MTLCommandBuffer) -> MTLBuffer? {
            let weights = PhotoFilmMetalStage.weights(SIMD3<Double>(repeating: sigma))
            guard let rows = device.makeBuffer(length: width * height * 16, options: .storageModePrivate),
                  let output = device.makeBuffer(length: width * height * 16, options: .storageModePrivate),
                  let table = device.makeBuffer(bytes: weights, length: weights.count * 16, options: .storageModeShared),
                  let encoder = commands.makeComputeCommandEncoder() else { return nil }
            var parameters = Parameters(image: .init(Int32(width), Int32(height)), rowTexels: width, amount: 1)
            parameters.radius = Int32(weights.count - 1)
            encoder.setBuffer(table, offset: 0, index: 3)
            encode(encoder, blurRows, parameters, input: input, output: rows, source: nil, width, height)
            encode(encoder, blurColumns, parameters, input: rows, output: output, source: nil, width, height)
            encoder.endEncoding()
            return output
        }

        /// prepare 在同一批指令中先算出顯影倍率；傳回 nil 表示失敗。
        func run(_ source: PhotoMetalPixels, _ destination: PhotoMetalPixels, _ parameters: inout Parameters, sigma: SIMD3<Double>, table: [SIMD4<Float>]? = nil, texelBytes: Int,
                 prepare: ((MTLCommandBuffer) -> MTLBuffer?)? = nil, _ body: (TilePass) -> Void) -> Bool {
            guard source.width == destination.width, source.height == destination.height, source.width > 0, source.height > 0,
                  let commands = queue.makeCommandBuffer() else { return false }
            var correction: MTLBuffer?
            if let prepare {
                correction = prepare(commands)
                if correction == nil { return false }
            }
            guard let encoder = commands.makeComputeCommandEncoder() else { return false }
            // table 是前後相接的兩組等長權重。
            let weights = table ?? PhotoFilmMetalStage.weights(sigma), radius = (table == nil ? weights.count : weights.count / 2) - 1
            let stride = min(tileEdge, source.width) + 2 * radius, rows = min(tileEdge, source.height) + 2 * radius
            func scratch() -> MTLBuffer? { device.makeBuffer(length: stride * rows * texelBytes, options: .storageModePrivate) }
            guard let first = scratch(), let second = scratch(),
                  let table = device.makeBuffer(bytes: weights, length: weights.count * 16, options: .storageModeShared) else {
                encoder.endEncoding()
                return false
            }
            parameters.destinationTexels = Int32(destination.rowTexels)
            parameters.scratchTexels = Int32(stride)
            parameters.radius = Int32(radius)
            encoder.setBuffer(table, offset: 0, index: 3)
            encoder.setBuffer(source.memory, offset: 0, index: 4)
            encoder.setBuffer(correction ?? table, offset: 0, index: 5)
            for y in Swift.stride(from: 0, to: source.height, by: tileEdge) {
                for x in Swift.stride(from: 0, to: source.width, by: tileEdge) {
                    let w = min(tileEdge, source.width - x), h = min(tileEdge, source.height - y)
                    parameters.origin = .init(Int32(x), Int32(y))
                    parameters.size = .init(Int32(w), Int32(h))
                    encoder.setBytes(&parameters, length: MemoryLayout<Parameters>.stride, index: 2)
                    body(TilePass(encoder: encoder, first: first, second: second, width: w, height: h, radius: radius))
                }
            }
            encoder.endEncoding()
            commands.commit()
            commands.waitUntilCompleted()
            return commands.status == .completed
        }

        /// 把來源縮成反應場的大小，並換算為感光比例。
        func reduce(_ source: PhotoMetalPixels, scale: Double, to field: MTLTexture, _ commands: MTLCommandBuffer) -> Bool {
            reduce(source.memory, .init(Int32(source.width), Int32(source.height)), rowTexels: source.rowTexels,
                   PhotoFilmMetalStage.reduction(from: source.width, to: field.width, scale: scale),
                   PhotoFilmMetalStage.reduction(from: source.height, to: field.height, scale: scale),
                   to: .init(field.width, field.height), reduceColumns, output: nil, field: field, commands)
        }

        func reduce(_ input: MTLBuffer, _ image: SIMD2<Int32>, rowTexels: Int, _ columns: Axis, _ rows: Axis, to size: SIMD2<Int>,
                    _ finish: MTLComputePipelineState, output: MTLBuffer?, field: MTLTexture?, _ commands: MTLCommandBuffer) -> Bool {
            guard let narrow = device.makeBuffer(length: size.x * Int(image.y) * 16, options: .storageModePrivate),
                  let encoder = commands.makeComputeCommandEncoder() else { return false }
            defer { encoder.endEncoding() }
            var parameters = Parameters(image: image, rowTexels: rowTexels, amount: 1)
            parameters.fieldSize = .init(Int32(size.x), Int32(size.y))
            encoder.setBytes(&parameters, length: MemoryLayout<Parameters>.stride, index: 2)
            for (state, axis, height) in [(reduceRows, columns, Int(image.y)), (finish, rows, size.y)] {
                var taps = Int32(axis.taps)
                guard let starts = device.makeBuffer(bytes: axis.starts, length: axis.starts.count * 4, options: .storageModeShared),
                      let weights = device.makeBuffer(bytes: axis.weights, length: axis.weights.count * 4, options: .storageModeShared) else { return false }
                encoder.setComputePipelineState(state)
                encoder.setBuffer(narrow, offset: 0, index: 0)
                encoder.setBuffer(starts, offset: 0, index: 1)
                encoder.setBuffer(weights, offset: 0, index: 3)
                encoder.setBuffer(input, offset: 0, index: 4)
                encoder.setBytes(&taps, length: 4, index: 5)
                encoder.setBuffer(output, offset: 0, index: 6)
                encoder.setTexture(field, index: 0)
                encoder.dispatchThreads(.init(width: size.x, height: height, depth: 1), threadsPerThreadgroup: .init(width: 32, height: 8, depth: 1))
            }
            return true
        }
    }

    /// 以 Lanczos 縮小一張緊密排列的 FP32 點陣，邊緣外沿用邊緣像素；commands 完成後才有內容。
    static func resize(_ input: MTLBuffer, width: Int, height: Int, to newWidth: Int, _ newHeight: Int, scale: Double, _ commands: MTLCommandBuffer) -> MTLBuffer? {
        guard let resources, let output = resources.device.makeBuffer(length: newWidth * newHeight * 16, options: .storageModePrivate) else { return nil }
        let columns = reduction(from: width, to: newWidth, scale: scale, clamped: true), rows = reduction(from: height, to: newHeight, scale: scale, clamped: true)
        return resources.reduce(input, .init(Int32(width), Int32(height)), rowTexels: width, columns, rows, to: .init(newWidth, newHeight),
                                resources.resizeColumns, output: output, field: nil, commands) ? output : nil
    }

    /// 縮小用的逐點權重。與 CILanczosScaleTransform 相同，先逐次減半再縮到目標大小；整串都是線性運算，
    /// 因此預先合成一組權重，GPU 每軸只需走訪一次。影像外視為透明，不補值；clamped 則沿用邊緣像素。
    static func reduction(from length: Int, to count: Int, scale: Double, clamped: Bool = false) -> Axis {
        func lanczos(_ d: Double) -> Double {
            let x = Double.pi * abs(d)
            return x < 1e-12 ? 1 : (abs(d) >= 3 ? 0 : 3 * sin(x) * sin(x / 3) / (x * x))
        }
        func taps(_ index: Int, _ scale: Double) -> (start: Int, weights: [Double]) {
            let position = (Double(index) + 0.5) / scale - 0.5, start = Int((position - 3 / scale).rounded(.up))
            let values = (start...Int((position + 3 / scale).rounded(.down))).map { lanczos((Double($0) - position) * scale) }
            let total = values.reduce(0, +)
            return (start, values.map { $0 / total })
        }
        var lengths = [length], last = scale
        while last < 0.5 {
            lengths.append((lengths.last! + 1) / 2)
            last *= 2
        }
        let half = taps(0, 0.5)
        let rows = (0..<count).map { index -> (start: Int, weights: [Double]) in
            var row: (start: Int, weights: [Double]) = scale < 1 ? taps(index, last) : (index, [1])
            for level in lengths.indices.reversed() {
                // 範圍外的取樣沒有貢獻，先去掉再展開到上一層。
                let lower = max(0, -row.start), upper = min(row.weights.count, lengths[level] - row.start)
                if clamped, lower < upper {
                    row.weights[lower] += row.weights[..<lower].reduce(0, +)
                    row.weights[upper - 1] += row.weights[upper...].reduce(0, +)
                }
                row = lower < upper ? (row.start + lower, Array(row.weights[lower..<upper])) : (0, [0])
                guard level > 0 else { break }
                var expanded = [Double](repeating: 0, count: 2 * (row.weights.count - 1) + half.weights.count)
                for (i, weight) in row.weights.enumerated() {
                    for (j, value) in half.weights.enumerated() { expanded[2 * i + j] += weight * value }
                }
                row = (2 * row.start + half.start, expanded)
            }
            return row
        }
        let width = rows.map { $0.weights.count }.max() ?? 1
        return (width, rows.map { Int32($0.start) },
                rows.flatMap { $0.weights.map(Float.init) + [Float](repeating: 0, count: width - $0.weights.count) })
    }

    /// 每個權重是高斯在該像素寬度內的積分，不是中心點的取樣：預覽的寬度常小於一個像素，只取樣會明顯偏銳利。
    /// 系統濾鏡在小寬度時的實測響應也是如此。半徑取四倍寬度；三個通道的權重各自總和為 1。
    static func weights(_ sigma: SIMD3<Double>) -> [SIMD4<Float>] {
        weights(SIMD4<Double>(sigma, 0)).map { .init($0.x, $0.y, $0.z, 0) }
    }
    static func weights(_ sigma: SIMD4<Double>) -> [SIMD4<Float>] {
        let widest = sigma.max()
        guard widest > 0 else { return [SIMD4<Float>(1, 1, 1, 1)] }
        let values = (0...max(1, Int((4 * widest).rounded(.up)))).map { offset in
            SIMD4<Double>((0..<4).map { channel in
                let scale = sigma[channel] * 2.0.squareRoot()
                return erf((Double(offset) + 0.5) / scale) - erf((Double(offset) - 0.5) / scale)
            })
        }
        let total = values.dropFirst().reduce(values[0]) { $0 + 2 * $1 }
        return values.map { SIMD4<Float>($0 / total) }
    }

    private static let resources: Resources? = {
        guard let device = MTLCreateSystemDefaultDevice(), device.hasUnifiedMemory, let queue = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: source, options: nil) else { return nil }
        func state(_ name: String) -> MTLComputePipelineState? { pipeline(name, library) }
        guard let colorRows = state("colorRows"), let colorColumns = state("colorColumns"),
              let opticsRows = state("opticsRows"), let opticsColumns = state("opticsColumns"), let develop = state("develop"),
              let density = state("density"), let densityRows = state("densityRows"), let response = state("response"),
              let responseFromOrigin = state("responseFromOrigin"),
              let reduceRows = state("reduceRows"), let reduceColumns = state("reduceColumns"),
              let resizeColumns = state("resizeColumns"), let blurRows = state("blurRows"), let blurColumns = state("blurColumns"),
              let bloomEnergy = state("bloomEnergy"), let bloomCompose = state("bloomCompose") else { return nil }
        return Resources(device: device, queue: queue, colorRows: colorRows, colorColumns: colorColumns,
                         opticsRows: opticsRows, opticsColumns: opticsColumns, develop: develop,
                         density: density, densityRows: densityRows, response: response, responseFromOrigin: responseFromOrigin, reduceRows: reduceRows, reduceColumns: reduceColumns,
                         resizeColumns: resizeColumns, blurRows: blurRows, blurColumns: blurColumns, bloomEnergy: bloomEnergy, bloomCompose: bloomCompose)
    }()
    static var isAvailable: Bool { resources != nil }

    /// 所有階段都以 32 × 8 為一組執行；裝置放不下時傳回 nil，改用運算圖。
    static func pipeline(_ name: String, _ library: MTLLibrary) -> MTLComputePipelineState? {
        guard let function = library.makeFunction(name: name),
              let state = try? library.device.makeComputePipelineState(function: function) else { return nil }
        return state.maxTotalThreadsPerThreadgroup >= 256 ? state : nil
    }

    private static let source = """
    #include <metal_stdlib>
    using namespace metal;
    \(PhotoDeveloperChemistryProcessor.metalFunctions)
    float4 filmDevelopmentActivation(float4 image) { \(PhotoFilmDevelopmentProcessor.activationBody.replacingOccurrences(of: "vec", with: "float")) }
    struct Parameters {
        int2 origin, size, image;
        int sourceTexels, destinationTexels, scratchTexels, radius;
        float3 curve, layers, detail;
        int2 fieldSize;
        float fieldScale, coordinateScale, amount, threshold;
        float2 coordinateOrigin;
    };
    #define ARGUMENTS constant Parameters &k [[buffer(2)]], constant float4 *weights [[buffer(3)]], \\
        device const float4 *source [[buffer(4)]], device const float4 *correction [[buffer(5)]], uint2 position [[thread_position_in_grid]]
    float4 filmExtractLight(float4 image, float threshold) { \(PhotoFilmEffectsProcessor.extractBody.replacingOccurrences(of: "vec", with: "float")) }
    float4 filmScatterLight(float4 image, float4 bloomEnergy, float4 bloomSpread, float bloom) {
        \(PhotoFilmEffectsProcessor.scatterBody.replacingOccurrences(of: "vec", with: "float"))
    }
    kernel void blurRows(device const float4 *input [[buffer(0)]], device float4 *output [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        constant float4 *weights [[buffer(3)]], uint2 p [[thread_position_in_grid]]) {
        device const float4 *line=input+int(p.y)*k.image.x; int x=int(p.x),last=k.image.x-1; float4 sum=line[x]*weights[0].r;
        for(int i=1;i<=k.radius;++i) sum+=weights[i].r*(line[max(x-i,0)]+line[min(x+i,last)]);
        output[int(p.y)*k.image.x+x]=sum;
    }
    kernel void blurColumns(device const float4 *input [[buffer(0)]], device float4 *output [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        constant float4 *weights [[buffer(3)]], uint2 p [[thread_position_in_grid]]) {
        device const float4 *column=input+int(p.x); int y=int(p.y),last=k.image.y-1; float4 sum=column[y*k.image.x]*weights[0].r;
        for(int i=1;i<=k.radius;++i) sum+=weights[i].r*(column[max(y-i,0)*k.image.x]+column[min(y+i,last)*k.image.x]);
        output[y*k.image.x+int(p.x)]=sum;
    }
    // 以 radius × radius 的方格平均亮部能量；超出影像的部分沿用邊緣像素。第 0 格位於影像外。
    kernel void bloomEnergy(device float4 *output [[buffer(1)]], constant Parameters &k [[buffer(2)]], device const float4 *source [[buffer(4)]],
        uint2 p [[thread_position_in_grid]]) {
        float sum=0.0f;
        for(int y=0;y<k.radius;++y) for(int x=0;x<k.radius;++x) {
            int2 q=clamp((int2(p)-1)*k.radius+int2(x,y),int2(0),k.image-1);
            sum+=filmExtractLight(source[q.y*k.sourceTexels+q.x],k.threshold).r;
        }
        output[int(p.y)*k.fieldSize.x+int(p.x)]=float4(sum/float(k.radius*k.radius));
    }
    kernel void bloomCompose(device const float4 *spread [[buffer(0)]], device float4 *result [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        device const float4 *source [[buffer(4)]], uint2 p [[thread_position_in_grid]]) {
        float4 image=source[int(p.y)*k.sourceTexels+int(p.x)];
        float2 q=(float2(p)+0.5f)*k.fieldScale+0.5f,f=fract(q);
        int2 a=clamp(int2(floor(q)),int2(0),k.fieldSize-1),b=clamp(int2(floor(q))+1,int2(0),k.fieldSize-1);
        device const float4 *low=spread+a.y*k.fieldSize.x,*high=spread+b.y*k.fieldSize.x;
        float4 light=mix(mix(low[a.x],low[b.x],f.x),mix(high[a.x],high[b.x],f.x),f.y);
        result[int(p.y)*k.destinationTexels+int(p.x)]=filmScatterLight(image,filmExtractLight(image,k.threshold),light,k.amount);
    }
    // 顯影倍率在低解析度的場上計算，由左下角對齊，雙線性放大後乘回來源。
    float4 developed(device const float4 *source, device const float4 *correction, constant Parameters &k, int2 p) {
        p=clamp(p,int2(0),k.image-1);
        float4 image=source[p.y*k.sourceTexels+p.x];
        if(k.fieldScale<=0.0f) return image;
        float2 q=float2(float(p.x)+0.5f,float(k.image.y-p.y)-0.5f)*k.fieldScale-0.5f,f=fract(q);
        int2 a=clamp(int2(floor(q)),int2(0),k.fieldSize-1),b=clamp(int2(floor(q))+1,int2(0),k.fieldSize-1);
        device const float4 *low=correction+(k.fieldSize.y-1-a.y)*k.fieldSize.x,*high=correction+(k.fieldSize.y-1-b.y)*k.fieldSize.x;
        return float4(image.rgb*mix(mix(low[a.x].rgb,low[b.x].rgb,f.x),mix(high[a.x].rgb,high[b.x].rgb,f.x),f.y),image.a);
    }
    kernel void reduceRows(device float4 *narrow [[buffer(0)]], device const int *starts [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        device const float *weights [[buffer(3)]], device const float4 *source [[buffer(4)]], constant int &taps [[buffer(5)]],
        uint2 p [[thread_position_in_grid]]) {
        device const float4 *line=source+int(p.y)*k.sourceTexels+starts[p.x]; device const float *weight=weights+int(p.x)*taps;
        float4 sum=float4(0.0f);
        for(int i=0,count=min(taps,k.image.x-starts[p.x]);i<count;++i) sum+=weight[i]*line[i];
        narrow[int(p.y)*k.fieldSize.x+int(p.x)]=sum;
    }
    // 場的第 0 列是影像底部，來源的第 0 列是頂部。
    float4 columnSum(device const float4 *narrow, device const int *starts, constant Parameters &k, device const float *weights, int taps, int2 p) {
        device const float *weight=weights+p.y*taps; float4 sum=float4(0.0f);
        for(int i=0,count=min(taps,k.image.y-starts[p.y]);i<count;++i) sum+=weight[i]*narrow[(k.image.y-1-starts[p.y]-i)*k.fieldSize.x+p.x];
        return sum;
    }
    kernel void resizeColumns(device const float4 *narrow [[buffer(0)]], device const int *starts [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        device const float *weights [[buffer(3)]], constant int &taps [[buffer(5)]], device float4 *result [[buffer(6)]], uint2 p [[thread_position_in_grid]]) {
        result[(k.fieldSize.y-1-int(p.y))*k.fieldSize.x+int(p.x)]=columnSum(narrow,starts,k,weights,taps,int2(p));
    }
    kernel void reduceColumns(device const float4 *narrow [[buffer(0)]], device const int *starts [[buffer(1)]], constant Parameters &k [[buffer(2)]],
        device const float *weights [[buffer(3)]], constant int &taps [[buffer(5)]], texture2d<float,access::write> field [[texture(0)]],
        uint2 p [[thread_position_in_grid]]) {
        field.write(filmDevelopmentActivation(columnSum(narrow,starts,k,weights,taps,int2(p))),p);
    }
    kernel void develop(device float4 *result [[buffer(1)]], ARGUMENTS) {
        int2 at=k.origin+int2(position);
        result[at.y*k.destinationTexels+at.x]=developed(source,correction,k,at);
    }
    kernel void colorRows(device float4 *rows [[buffer(1)]], ARGUMENTS) {
        int2 p=int2(position),at=k.origin+p-int2(0,k.radius);
        int line=clamp(at.y,0,k.image.y-1)*k.sourceTexels,last=k.image.x-1;
        float3 sum=source[line+at.x].rgb*weights[0].rgb;
        for(int i=1;i<=k.radius;++i) sum+=weights[i].rgb*(source[line+max(at.x-i,0)].rgb+source[line+min(at.x+i,last)].rgb);
        rows[p.y*k.scratchTexels+p.x]=float4(sum,1.0f);
    }
    kernel void colorColumns(device const float4 *rows [[buffer(0)]], device float4 *result [[buffer(1)]], ARGUMENTS) {
        int2 p=int2(position),at=k.origin+p;
        device const float4 *centre=rows+(p.y+k.radius)*k.scratchTexels+p.x;
        float3 sum=centre[0].rgb*weights[0].rgb;
        for(int i=1;i<=k.radius;++i) sum+=weights[i].rgb*(centre[-i*k.scratchTexels].rgb+centre[i*k.scratchTexels].rgb);
        float4 image=source[at.y*k.sourceTexels+at.x];
        result[at.y*k.destinationTexels+at.x]=float4(mix(image.rgb,sum,k.amount),image.a);
    }
    float4 filmOptics(float4 image, float3 optical, float around, float edge, float amount) { \(PhotoFilmSharpness.edgeBody.replacingOccurrences(of: "vec", with: "float")) }
    // 窄核與鄰接範圍寫入一張暫存（後者只需亮度，放在 alpha），寬核寫入另一張；weights 依序為兩者的權重。
    kernel void opticsRows(device float4 *narrow [[buffer(1)]], device float4 *wide [[buffer(6)]], ARGUMENTS) {
        int2 p=int2(position),at=k.origin+p-int2(0,k.radius);
        device const float4 *line=source+clamp(at.y,0,k.image.y-1)*k.sourceTexels; int last=k.image.x-1,x=at.x;
        constant float4 *spread=weights+k.radius+1; int reach=int(k.layers.y);
        const float3 luma=float3(0.2126f,0.7152f,0.0722f);
        float4 core=float4(line[x].rgb,dot(line[x].rgb,luma))*weights[0]; float3 soft=line[x].rgb*spread[0].rgb;
        for(int i=1;i<=k.radius;++i) {
            float3 pair=line[max(x-i,0)].rgb+line[min(x+i,last)].rgb;
            core+=float4(pair,dot(pair,luma))*weights[i];
            if(i<=reach) soft+=pair*spread[i].rgb;
        }
        int q=p.y*k.scratchTexels+p.x; narrow[q]=core; wide[q]=float4(soft,1.0f);
    }
    kernel void opticsColumns(device const float4 *narrow [[buffer(0)]], device float4 *result [[buffer(1)]], device const float4 *wide [[buffer(6)]], ARGUMENTS) {
        int2 p=int2(position),at=k.origin+p; int q=(p.y+k.radius)*k.scratchTexels+p.x,step=k.scratchTexels,reach=int(k.layers.y);
        constant float4 *spread=weights+k.radius+1;
        float4 core=narrow[q]*weights[0]; float3 soft=wide[q].rgb*spread[0].rgb;
        for(int i=1;i<=k.radius;++i) core+=(narrow[q-i*step]+narrow[q+i*step])*weights[i];
        for(int i=1;i<=reach;++i) soft+=(wide[q-i*step].rgb+wide[q+i*step].rgb)*spread[i].rgb;
        result[at.y*k.destinationTexels+at.x]=filmOptics(source[at.y*k.sourceTexels+at.x],mix(soft,core.rgb,k.curve),core.a,k.layers.x,k.amount);
    }
    // 密度只有一個通道；alpha 另存，半透明邊緣才能還原未預乘的平均。
    kernel void density(device float2 *field [[buffer(1)]], ARGUMENTS) {
        int2 p=int2(position);
        field[p.y*k.scratchTexels+p.x]=developerDensityField(developed(source,correction,k,k.origin+p-k.radius),k.curve).ra;
    }
    kernel void densityRows(device const float2 *field [[buffer(0)]], device float2 *rows [[buffer(1)]], ARGUMENTS) {
        int2 p=int2(position);
        device const float2 *centre=field+p.y*k.scratchTexels+p.x+k.radius;
        float2 sum=centre[0]*weights[0].r;
        for(int i=1;i<=k.radius;++i) sum+=weights[i].r*(centre[-i]+centre[i]);
        rows[p.y*k.scratchTexels+p.x]=sum;
    }
    \(responseKernel("response", origin: "0.0f,0.0f"))
    \(responseKernel("responseFromOrigin", origin: "k.coordinateOrigin"))
    """

    /// 沒有照片編號時用原點寫死的版本：座標改成參數會讓編譯器以不同順序捨入，已儲存的照片就不再逐位元相同。
    private static func responseKernel(_ name: String, origin: String) -> String { """
    kernel void \(name)(device const float2 *rows [[buffer(0)]], device float4 *result [[buffer(1)]], ARGUMENTS) {
        int2 p=int2(position),at=k.origin+p;
        float2 mean=float2(0.0f,1.0f);
        if(k.detail.y>0.0f) {
            device const float2 *centre=rows+(p.y+k.radius)*k.scratchTexels+p.x;
            mean=centre[0]*weights[0].r;
            for(int i=1;i<=k.radius;++i) mean+=weights[i].r*(centre[-i*k.scratchTexels]+centre[i*k.scratchTexels]);
        }
        // 顆粒座標沿用 Core Image 的方向：原點在左下角，取像素中心。
        float2 coordinate=float2(float(at.x)+0.5f,float(k.image.y-at.y)-0.5f);
        result[at.y*k.destinationTexels+at.x]=developerChemistryResponse(developed(source,correction,k,at),
            float4(float3(mean.x),mean.y),k.curve,k.layers,k.detail,float3(\(origin),k.coordinateScale),k.amount,coordinate);
    }
    """ }
}
