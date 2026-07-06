import Foundation

/// Immutable snapshot of everything the renderer needs to draw a frame.
/// Passed from the view model down to each per-screen renderer.
struct RenderParameters: Equatable {
    /// Overlay strength (alpha multiplier), clamped to `MatteConstants` range.
    var strength: Float

    /// Which procedural texture to sample.
    var textureType: TextureType

    /// Reading mode adds a warm paper tint and a gentle contrast reduction.
    var readingMode: Bool

    static let `default` = RenderParameters(
        strength: MatteConstants.defaultStrength,
        textureType: .fineMatte,
        readingMode: false
    )
}
