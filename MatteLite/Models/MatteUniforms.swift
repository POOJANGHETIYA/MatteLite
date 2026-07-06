import simd

/// Uniform buffer shared with `Shaders.metal`.
///
/// IMPORTANT: the field order and types must exactly match the `MatteUniforms`
/// struct declared in the Metal shader so the memory layout is identical.
/// Layout (bytes): strength(0) grainAmount(4) warmth(8) contrastReduction(12)
/// resolution(16) textureSize(24) → stride 32.
struct MatteUniforms {
    var strength: Float
    var grainAmount: Float
    var warmth: Float
    var contrastReduction: Float
    var resolution: SIMD2<Float>
    var textureSize: SIMD2<Float>
}
