#include <metal_stdlib>
using namespace metal;

// Must match `MatteUniforms` in MatteUniforms.swift exactly.
struct MatteUniforms {
    float strength;
    float grainAmount;
    float warmth;
    float contrastReduction;
    float2 resolution;
    float2 textureSize;
};

struct VSOut {
    float4 position [[position]];
    float2 uv;
};

// Fullscreen quad rendered as a 4-vertex triangle strip — no vertex buffer needed.
vertex VSOut matte_vertex(uint vid [[vertex_id]],
                          constant MatteUniforms& u [[buffer(0)]]) {
    const float2 positions[4] = {
        float2(-1.0, -1.0),
        float2( 1.0, -1.0),
        float2(-1.0,  1.0),
        float2( 1.0,  1.0)
    };
    VSOut out;
    float2 p = positions[vid];
    out.position = float4(p, 0.0, 1.0);
    out.uv = p * 0.5 + 0.5;
    return out;
}

fragment float4 matte_fragment(VSOut in [[stage_in]],
                               constant MatteUniforms& u [[buffer(0)]],
                               texture2d<float> noiseTex [[texture(0)]],
                               sampler noiseSampler [[sampler(0)]]) {
    // Sample noise at device-pixel density (1 texel ~= 1 physical pixel) so the
    // grain stays crisp and matte-like rather than smeared. The repeat sampler
    // tiles the small noise texture across the whole screen.
    float2 sampleUV = in.position.xy / u.textureSize;
    float noise = noiseTex.sample(noiseSampler, sampleUV).r; // 0..1
    float grain = noise - 0.5;                               // -0.5..0.5

    // Neutral mid-gray tone. Composited "over" the desktop this softens harsh
    // digital whites and very slightly lifts pure blacks — the matte surface look.
    float base = 0.5 + grain * u.grainAmount;
    float3 color = float3(base);

    // Reading mode: warm paper tint + a gentle pull toward mid-gray (contrast cut).
    const float3 warmTint = float3(1.0, 0.94, 0.82);
    color = mix(color, color * warmTint, u.warmth);
    color = mix(color, float3(0.5), u.contrastReduction * 0.15);

    // Alpha is the user-controlled strength, lightly modulated by the grain so
    // the texture remains visible even at very low strengths.
    float alpha = clamp(u.strength * (1.0 + grain * 0.6), 0.0, 1.0);

    // Premultiplied-alpha output: the CAMetalLayer composites this over the desktop.
    return float4(color * alpha, alpha);
}
