#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Refraction / chromatic edge shader for the Liquid Glass fallback (iOS 17+).
[[stitchable]] half4 kleverGlassRefraction(float2 position, SwiftUI::Layer layer, float2 size, float strength) {
    float2 safeSize = max(size, float2(1.0, 1.0));
    float2 uv = position / safeSize;
    float2 p = uv * 2.0 - 1.0;

    // Approximate proximity to the glass edge
    float2 a = abs(p);
    float edge = smoothstep(0.55, 1.0, max(a.x, a.y));

    float2 dir = normalize(p + float2(0.0001, 0.0001));
    float2 offset = dir * (edge * edge) * strength * 16.0;

    half4 base = layer.sample(position);
    half r = layer.sample(position + offset * 1.14).r;
    half g = layer.sample(position + offset).g;
    half b = layer.sample(position + offset * 0.86).b;

    float rim = pow(edge, 3.0);
    half3 col = half3(r, g, b) + half3(edge * 0.10 + rim * 0.20);
    col = mix(base.rgb, col, half(0.88));
    return half4(col, base.a);
}
