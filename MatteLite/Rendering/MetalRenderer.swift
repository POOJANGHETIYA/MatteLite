import Metal
import QuartzCore
import simd

/// Renders the matte overlay for a single screen into a `CAMetalLayer`.
///
/// This is an *on-demand* renderer: `render(in:)` is only called when the
/// parameters change, the drawable resizes, or the screen configuration
/// changes. There is no display link and no per-frame work, so the GPU and CPU
/// stay idle while settings are unchanged.
@MainActor
final class MetalRenderer {
    let device: MTLDevice

    private let commandQueue: MTLCommandQueue
    private let pipelineState: MTLRenderPipelineState?
    private let sampler: MTLSamplerState?
    private let textureCache: NoiseTextureCache

    /// Current render parameters. Setting this does not redraw on its own;
    /// the owning view triggers `render(in:)`.
    var parameters: RenderParameters = .default

    init(device: MTLDevice, textureCache: NoiseTextureCache) {
        self.device = device
        self.textureCache = textureCache
        self.commandQueue = device.makeCommandQueue() ?? device.makeCommandQueue()!
        self.pipelineState = Self.makePipeline(device: device)
        self.sampler = Self.makeSampler(device: device)
    }

    // MARK: - Setup

    private static func makePipeline(device: MTLDevice) -> MTLRenderPipelineState? {
        guard let library = device.makeDefaultLibrary() else {
            AppLog.error("Metal default library is missing; was Shaders.metal compiled into the target?")
            return nil
        }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "matte_vertex")
        descriptor.fragmentFunction = library.makeFunction(name: "matte_fragment")
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        // The shader outputs premultiplied alpha; the CAMetalLayer composites it
        // over the desktop, so no in-pass blending is required.
        descriptor.colorAttachments[0].isBlendingEnabled = false

        do {
            return try device.makeRenderPipelineState(descriptor: descriptor)
        } catch {
            AppLog.error("Failed to build render pipeline: \(error)")
            return nil
        }
    }

    private static func makeSampler(device: MTLDevice) -> MTLSamplerState? {
        let descriptor = MTLSamplerDescriptor()
        descriptor.minFilter = .linear
        descriptor.magFilter = .linear
        descriptor.sAddressMode = .repeat
        descriptor.tAddressMode = .repeat
        return device.makeSamplerState(descriptor: descriptor)
    }

    // MARK: - Drawing

    func render(in layer: CAMetalLayer) {
        let size = layer.drawableSize
        guard let pipelineState,
              let sampler,
              size.width > 0, size.height > 0,
              let drawable = layer.nextDrawable(),
              let commandBuffer = commandQueue.makeCommandBuffer() else {
            return
        }

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = drawable.texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)

        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else {
            return
        }
        encoder.setRenderPipelineState(pipelineState)

        var uniforms = makeUniforms(drawableSize: size)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<MatteUniforms>.stride, index: 0)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<MatteUniforms>.stride, index: 0)

        if let texture = textureCache.texture(for: parameters.textureType) {
            encoder.setFragmentTexture(texture, index: 0)
        }
        encoder.setFragmentSamplerState(sampler, index: 0)

        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        encoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    private func makeUniforms(drawableSize: CGSize) -> MatteUniforms {
        let textureSize = Float(parameters.textureType.textureResolution)
        let clampedStrength = max(MatteConstants.minStrength,
                                  min(parameters.strength, MatteConstants.maxStrength))
        return MatteUniforms(
            strength: clampedStrength,
            grainAmount: parameters.textureType.grainAmount,
            warmth: parameters.readingMode ? 1.0 : 0.0,
            contrastReduction: parameters.readingMode ? 1.0 : 0.0,
            resolution: SIMD2<Float>(Float(drawableSize.width), Float(drawableSize.height)),
            textureSize: SIMD2<Float>(textureSize, textureSize)
        )
    }
}
