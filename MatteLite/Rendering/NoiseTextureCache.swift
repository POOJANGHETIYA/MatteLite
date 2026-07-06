import Metal

/// Caches generated noise textures so each style is synthesized and uploaded to
/// the GPU exactly once, then shared by every per-screen renderer.
@MainActor
final class NoiseTextureCache {
    private let device: MTLDevice?
    private var cache: [TextureType: MTLTexture] = [:]

    init(device: MTLDevice?) {
        self.device = device
    }

    func texture(for type: TextureType) -> MTLTexture? {
        if let cached = cache[type] { return cached }
        guard let device else { return nil }
        guard let texture = NoiseTextureGenerator.makeTexture(for: type, device: device) else {
            return nil
        }
        cache[type] = texture
        return texture
    }
}
