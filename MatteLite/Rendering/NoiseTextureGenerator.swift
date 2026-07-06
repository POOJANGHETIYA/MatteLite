import Foundation
import Metal

/// Deterministic, fast PRNG (SplitMix64). Used so generated textures are
/// reproducible across launches without relying on `Math.random`-style sources.
struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// Uniform Float in [0, 1) using the top 24 bits.
    mutating func nextUnit() -> Float {
        Float(next() >> 40) / Float(1 << 24)
    }
}

/// Generates the procedural matte noise textures once on the CPU and uploads
/// them to the GPU. No bundled image assets; everything is synthesized here.
enum NoiseTextureGenerator {

    /// Build a single-channel (`r8Unorm`), tileable noise texture for `type`.
    static func makeTexture(for type: TextureType, device: MTLDevice) -> MTLTexture? {
        let size = type.textureResolution
        let pixels = generatePixels(for: type, size: size)

        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .r8Unorm,
            width: size,
            height: size,
            mipmapped: false
        )
        descriptor.usage = [.shaderRead]
        descriptor.storageMode = .managed

        guard let texture = device.makeTexture(descriptor: descriptor) else {
            AppLog.error("Failed to allocate noise texture for \(type.rawValue)")
            return nil
        }

        let region = MTLRegionMake2D(0, 0, size, size)
        pixels.withUnsafeBytes { raw in
            texture.replace(region: region,
                            mipmapLevel: 0,
                            withBytes: raw.baseAddress!,
                            bytesPerRow: size)
        }
        return texture
    }

    // MARK: - Pixel synthesis

    private static func generatePixels(for type: TextureType, size: Int) -> [UInt8] {
        var rng = SplitMix64(seed: type.noiseSeed)
        switch type {
        case .fineMatte: return fineMatte(size: size, rng: &rng)
        case .paper:     return paper(size: size, rng: &rng)
        case .linen:     return linen(size: size, rng: &rng)
        }
    }

    /// High-frequency, low-variance white noise. Two samples averaged → a
    /// triangular distribution that reads as a very fine, even grain.
    private static func fineMatte(size: Int, rng: inout SplitMix64) -> [UInt8] {
        var pixels = [UInt8](repeating: 128, count: size * size)
        for i in 0..<pixels.count {
            let n = (rng.nextUnit() + rng.nextUnit()) * 0.5
            pixels[i] = UInt8(clamping: Int(n * 255))
        }
        return pixels
    }

    /// Multi-octave value noise (fBm) for a soft, fibrous paper grain.
    private static func paper(size: Int, rng: inout SplitMix64) -> [UInt8] {
        let octaves: [(cells: Int, amplitude: Float)] = [
            (8, 0.50), (16, 0.25), (32, 0.15), (64, 0.10)
        ]
        var field = [Float](repeating: 0, count: size * size)
        var amplitudeSum: Float = 0

        for (cells, amplitude) in octaves {
            let layer = valueNoise(size: size, cells: cells, rng: &rng)
            for i in 0..<field.count { field[i] += layer[i] * amplitude }
            amplitudeSum += amplitude
        }

        var pixels = [UInt8](repeating: 0, count: size * size)
        for i in 0..<field.count {
            let n = field[i] / amplitudeSum            // 0..1
            let centered = 0.5 + (n - 0.5) * 0.9       // gentle contrast
            pixels[i] = UInt8(clamping: Int(min(max(centered, 0), 1) * 255))
        }
        return pixels
    }

    /// Woven micro-fiber pattern: two orthogonal thread families modulated by a
    /// low-frequency fiber field, plus fine micro-variation.
    private static func linen(size: Int, rng: inout SplitMix64) -> [UInt8] {
        let fibers = valueNoise(size: size, cells: 64, rng: &rng)
        var pixels = [UInt8](repeating: 0, count: size * size)

        // Integer thread count keeps the pattern perfectly tileable.
        let threads: Float = 24
        let freq = Float.pi * 2 * threads / Float(size)

        for y in 0..<size {
            for x in 0..<size {
                let f = fibers[y * size + x]
                let warp = sin(Float(x) * freq + f * 1.5)  // vertical threads
                let weft = sin(Float(y) * freq + f * 1.5)  // horizontal threads
                let weave = warp * weft * 0.25
                let micro = (f - 0.5) * 0.30
                let n = min(max(0.5 + weave + micro, 0), 1)
                pixels[y * size + x] = UInt8(clamping: Int(n * 255))
            }
        }
        return pixels
    }

    /// Tileable bilinear value noise over a `cells × cells` wrapping lattice.
    private static func valueNoise(size: Int, cells: Int, rng: inout SplitMix64) -> [Float] {
        var lattice = [Float](repeating: 0, count: cells * cells)
        for i in 0..<lattice.count { lattice[i] = rng.nextUnit() }

        func sampleLattice(_ x: Int, _ y: Int) -> Float {
            let xx = ((x % cells) + cells) % cells
            let yy = ((y % cells) + cells) % cells
            return lattice[yy * cells + xx]
        }

        // Smoothstep for organic interpolation.
        func smooth(_ t: Float) -> Float { t * t * (3 - 2 * t) }

        var out = [Float](repeating: 0, count: size * size)
        let scale = Float(cells) / Float(size)

        for y in 0..<size {
            let fy = Float(y) * scale
            let y0 = Int(floor(fy))
            let ty = smooth(fy - Float(y0))
            for x in 0..<size {
                let fx = Float(x) * scale
                let x0 = Int(floor(fx))
                let tx = smooth(fx - Float(x0))

                let v00 = sampleLattice(x0, y0)
                let v10 = sampleLattice(x0 + 1, y0)
                let v01 = sampleLattice(x0, y0 + 1)
                let v11 = sampleLattice(x0 + 1, y0 + 1)

                let a = v00 + (v10 - v00) * tx
                let b = v01 + (v11 - v01) * tx
                out[y * size + x] = a + (b - a) * ty
            }
        }
        return out
    }
}
