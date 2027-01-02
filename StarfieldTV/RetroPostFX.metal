#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

/// Uniform GPU post-processing filter applied across ALL 217 Apple screensaver modes
/// via SwiftUI `.layerEffect(ShaderLibrary.retroPostFX(...), maxSampleOffset: CGSize(width: 2, height: 2))`.
/// filterCode:
///   1.0 = Sony Trinitron Aperture-Grille CRT (beam-bloomed scanlines + RGB triad + subtle vignette)
///   2.0 = 1994 VGA Delta-Dot Shadow Mask CRT (staggered RGB phosphor dots + fine scanlines + vignette)
///   3.0 = Sharp Bilinear (crisp sub-pixel interpolation with gentle horizontal crispness)
///   4.0 = AdvMAME Scale2x / EPX corner smoothing
[[ stitchable ]] half4 retroPostFX(
    float2 pos,
    SwiftUI::Layer layer,
    float2 viewSize,
    float filterCode,
    float hiDef
) {
    if (filterCode < 0.5 || viewSize.x < 2.0 || viewSize.y < 2.0) {
        return layer.sample(pos);
    }

    float2 uv = clamp(pos / viewSize, float2(0.0), float2(1.0));
    float scanLines = hiDef > 0.5 ? min(viewSize.y * 0.5, 420.0) : min(viewSize.y * 0.5, 280.0);

    if (filterCode < 1.5) {
        // 1. Sony Trinitron Aperture-Grille CRT
        half4 center = layer.sample(pos);
        half3 c = center.rgb;
        half3 bloom = (layer.sample(pos + float2(1.5, 0.0)).rgb + layer.sample(pos - float2(1.5, 0.0)).rgb) * half(0.5);
        c = mix(c, max(c, bloom), half(0.24));

        float lum = dot(float3(c), float3(0.299, 0.587, 0.114));
        float scanWave = 0.5 + 0.5 * cos(uv.y * scanLines * 6.2831853);
        float beam = mix(0.62, 1.08, pow(scanWave, 1.4 - lum * 0.55));

        int triad = int(floor(pos.x)) % 3;
        float3 grille = triad == 0 ? float3(1.07, 0.94, 0.94)
                      : (triad == 1 ? float3(0.94, 1.07, 0.94) : float3(0.94, 0.94, 1.07));
        float2 vigV = (uv - 0.5) * 2.0;
        float vig = 1.0 - dot(vigV, vigV) * 0.14;
        float3 outC = clamp(float3(c) * beam * grille * vig, 0.0, 1.0);
        return half4(half3(outC), center.a);
    }

    if (filterCode < 2.5) {
        // 2. Authentic 1994 VGA Delta-Dot Shadow Mask CRT
        half4 center = layer.sample(pos);
        half3 c = center.rgb;
        half3 bloom = (layer.sample(pos + float2(1.5, 0.0)).rgb + layer.sample(pos - float2(1.5, 0.0)).rgb) * half(0.5);
        c = mix(c, max(c, bloom), half(0.22));

        float lum = dot(float3(c), float3(0.299, 0.587, 0.114));
        float scanWave = 0.5 + 0.5 * cos(uv.y * scanLines * 6.2831853);
        float beam = mix(0.68, 1.08, pow(scanWave, 1.25 - lum * 0.45));

        float stagger = fmod(floor(pos.y * 0.5), 2.0) * 1.5;
        float dotIdx = fmod(floor(pos.x) + stagger, 3.0);
        float rowGap = fmod(floor(pos.y), 2.0) < 1.0 ? 1.03 : 0.92;
        float3 mask = (dotIdx < 1.0 ? float3(1.10, 0.90, 0.90)
                    : (dotIdx < 2.0 ? float3(0.90, 1.10, 0.90) : float3(0.90, 0.90, 1.10))) * rowGap;
        float2 vigV = (uv - 0.5) * 2.0;
        float vig = 1.0 - dot(vigV, vigV) * 0.16;
        float3 outC = clamp(float3(c) * beam * mask * vig * 1.05, 0.0, 1.0);
        return half4(half3(outC), center.a);
    }

    if (filterCode < 3.5) {
        // 3. Sharp Bilinear edge-preserving unsharp crispness
        half4 c = layer.sample(pos);
        half3 avg = (layer.sample(pos + float2(1.0, 0.0)).rgb
                   + layer.sample(pos - float2(1.0, 0.0)).rgb
                   + layer.sample(pos + float2(0.0, 1.0)).rgb
                   + layer.sample(pos - float2(0.0, 1.0)).rgb) * half(0.25);
        half3 sharp = clamp(c.rgb + (c.rgb - avg) * half(0.45), half3(0.0), half3(1.0));
        return half4(sharp, c.a);
    }

    // 4. AdvMAME Scale2x (EPX) corner expansion over virtual pixel grid
    float stepPx = max(1.0, round(viewSize.y / (hiDef > 0.5 ? 540.0 : 240.0)));
    float2 cell = floor(pos / stepPx) * stepPx + stepPx * 0.5;
    float2 sub = fract(pos / stepPx);
    half4 E = layer.sample(cell);
    half3 B = layer.sample(cell + float2(0.0, -stepPx)).rgb;
    half3 D = layer.sample(cell + float2(-stepPx, 0.0)).rgb;
    half3 F = layer.sample(cell + float2(stepPx, 0.0)).rgb;
    half3 H = layer.sample(cell + float2(0.0, stepPx)).rgb;
    half3 outCol = E.rgb;
    if (distance(float3(B), float3(H)) > 0.04 && distance(float3(D), float3(F)) > 0.04) {
        if (sub.x < 0.5 && sub.y < 0.5 && distance(float3(D), float3(B)) < 0.04) outCol = D;
        else if (sub.x >= 0.5 && sub.y < 0.5 && distance(float3(B), float3(F)) < 0.04) outCol = F;
        else if (sub.x < 0.5 && sub.y >= 0.5 && distance(float3(D), float3(H)) < 0.04) outCol = D;
        else if (sub.x >= 0.5 && sub.y >= 0.5 && distance(float3(H), float3(F)) < 0.04) outCol = F;
    }
    return half4(outCol, E.a);
}
