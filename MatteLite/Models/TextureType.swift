import Foundation

/// The available procedural matte textures. Each maps to a distinct
/// noise-generation routine and a set of visual parameters.
enum TextureType: String, CaseIterable, Identifiable, Codable {
    case fineMatte
    case paper
    case linen

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .fineMatte: return "Fine Matte"
        case .paper:     return "Paper"
        case .linen:     return "Linen"
        }
    }

    /// Edge length (in texels) of the generated, tileable noise texture.
    var textureResolution: Int {
        switch self {
        case .fineMatte: return 256
        case .paper:     return 512
        case .linen:     return 256
        }
    }

    /// Visual intensity of the grain modulation baked into the shader for this style.
    var grainAmount: Float {
        switch self {
        case .fineMatte: return 0.35
        case .paper:     return 0.60
        case .linen:     return 0.50
        }
    }

    /// Stable seed so the procedural texture is reproducible across launches
    /// (Swift's `hashValue` is randomized per-process, so we cannot use it).
    var noiseSeed: UInt64 {
        switch self {
        case .fineMatte: return 0xA1B2C3D4E5F60718
        case .paper:     return 0x0123456789ABCDEF
        case .linen:     return 0xF0E1D2C3B4A59687
        }
    }
}
