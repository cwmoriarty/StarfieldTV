import CoreGraphics
import Foundation
import Metal
import MetalKit
import simd
import SwiftUI

// MARK: - Native Apple Metal OpenGL 1.1 Fixed-Function Pipeline (tvOS, iOS, macOS)
// Reproduces exact 1995-1998 OpenGL 1.1 rendering on release:
//   - Original mode: 640x360 non-MSAA, true GL_SMOOTH per-vertex Gouraud lighting,
//     eye-space GL_SPHERE_MAP reflections, GL_NEAREST 64x64 textures, GL_DITHER 4x4 Bayer quantization.
//   - Hi-Def mode: 1280x720 4x MSAA, per-pixel Blinn-Phong specular lighting, smooth filtered textures.
// Powers all 17 OpenGL platform screensavers across Windows 95, SGI IRIX, XScreenSaver, NeXTSTEP, and BeOS.

enum RetroMetalGL {
    static var isAvailable: Bool { MetalEngine.shared != nil }
    static var device: MTLDevice? { MetalEngine.shared?.device }
    static var msaaSampleCount: Int { MetalEngine.shared?.msaaSamples ?? 1 }

    static func handles(_ mode: ScreensaverMode) -> Bool {
        switch mode {
        case .pipes3D, .maze3D, .flowerBox3D, .flyingObjects3D, .text3D,
             .sgiGears, .sgiAtlantis, .beosTeapot, .sgiHypercube, .sgiElectroPaint,
             .x11Sproingies, .x11GLPlanet, .x11Rubik, .x11Moebius, .x11Superquadrics,
             .nextSwirl, .nextPolyhedra, .osxFlurry:
            return true
        default:
            return false
        }
    }

    /// Direct zero-readback MTKView swapchain presentation (native 4K 60/120fps on tvOS, iOS, macOS).
    static func renderToView(
        _ view: MTKView,
        mode: ScreensaverMode,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        hiDef: Bool,
        clockText: String,
        filterMode: RetroFilterMode = .off,
        options: SaverOptions = SaverOptions()
    ) {
        guard handles(mode), let engine = MetalEngine.shared else { return }
        engine.renderToView(
            view,
            mode: mode,
            elapsed: elapsed,
            density: density,
            palette: palette,
            hiDef: hiDef,
            clockText: clockText,
            filterMode: filterMode,
            options: options
        )
    }

    @discardableResult
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        hiDef: Bool,
        clockText: String,
        filterMode: RetroFilterMode = .off,
        options: SaverOptions = SaverOptions()
    ) -> Bool {
        guard handles(mode), let engine = MetalEngine.shared else { return false }
        guard let image = engine.render(
            mode: mode,
            elapsed: elapsed,
            density: density,
            palette: palette,
            hiDef: hiDef,
            clockText: clockText,
            aspect: max(0.5, min(2.5, Float(size.width / max(1, size.height)))),
            filterMode: filterMode,
            options: options
        ) else { return false }

        context.withCGContext { cg in
            RetroHDMath.drawImageTopDown(cg, image, in: CGRect(origin: .zero, size: size), smooth: hiDef || filterMode != .off)
        }
        return true
    }
}

// MARK: - Packed ABI Structs (Exact Swift <-> MSL Layout)

private struct GLVertex {
    var px: Float, py: Float, pz: Float
    var nx: Float, ny: Float, nz: Float
    var u: Float, v: Float
    var r: Float, g: Float, b: Float
}

private struct GLUniforms {
    var proj: simd_float4x4
    var view: simd_float4x4
    var model: simd_float4x4
    var colorAlpha: SIMD4<Float> // rgb + alpha
    var camPos: SIMD4<Float>     // xyz + 0
    var lightPos: SIMD4<Float>   // xyz + ambient
    var light2Pos: SIMD4<Float>  // xyz + specStrength
    var material: SIMD4<Float>   // shininess, useVertColor, useTex, unlitTex
    var fogParams: SIMD4<Float>  // fogColor.rgb + fogDensity
    var palFlags: SIMD4<Float>   // palTint.rgb + mono
    var glMode: SIMD4<Float>     // chrome, dither, gouraud, 0
}

private struct GLMesh {
    let vbuf: MTLBuffer
    let ibuf: MTLBuffer
    let indexCount: Int
}

private struct BlitUniforms {
    var srcSize: SIMD2<Float>
    var dstSize: SIMD2<Float>
    var filterMode: Float // 0=Off, 1=CRT Trinitron, 2=Sharp Bilinear, 3=Scale2x
    var hiDef: Float
}

// MARK: - Compact 4x4 Column-Major OpenGL/Metal Matrix Math

private enum M4 {
    static let identity = matrix_identity_float4x4

    static func perspective(fovY: Float, aspect: Float, near: Float, far: Float) -> simd_float4x4 {
        let f = 1.0 / tan(fovY * 0.5)
        let nf = 1.0 / (near - far)
        // Metal NDC depth [0, 1]
        return simd_float4x4(columns: (
            SIMD4<Float>(f / aspect, 0, 0, 0),
            SIMD4<Float>(0, f, 0, 0),
            SIMD4<Float>(0, 0, far * nf, -1),
            SIMD4<Float>(0, 0, far * near * nf, 0)
        ))
    }

    static func lookAt(eye: SIMD3<Float>, center: SIMD3<Float>, up: SIMD3<Float>) -> simd_float4x4 {
        let z = simd_normalize(eye - center)
        let x = simd_normalize(simd_cross(up, z))
        let y = simd_cross(z, x)
        return simd_float4x4(columns: (
            SIMD4<Float>(x.x, y.x, z.x, 0),
            SIMD4<Float>(x.y, y.y, z.y, 0),
            SIMD4<Float>(x.z, y.z, z.z, 0),
            SIMD4<Float>(-simd_dot(x, eye), -simd_dot(y, eye), -simd_dot(z, eye), 1)
        ))
    }

    static func translate(_ x: Float, _ y: Float, _ z: Float) -> simd_float4x4 {
        simd_float4x4(columns: (
            SIMD4<Float>(1, 0, 0, 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(x, y, z, 1)
        ))
    }

    static func scale(_ x: Float, _ y: Float, _ z: Float) -> simd_float4x4 {
        simd_float4x4(columns: (
            SIMD4<Float>(x, 0, 0, 0),
            SIMD4<Float>(0, y, 0, 0),
            SIMD4<Float>(0, 0, z, 0),
            SIMD4<Float>(0, 0, 0, 1)
        ))
    }

    static func rotX(_ a: Float) -> simd_float4x4 {
        let c = cos(a), s = sin(a)
        return simd_float4x4(columns: (
            SIMD4<Float>(1, 0, 0, 0),
            SIMD4<Float>(0, c, s, 0),
            SIMD4<Float>(0, -s, c, 0),
            SIMD4<Float>(0, 0, 0, 1)
        ))
    }

    static func rotY(_ a: Float) -> simd_float4x4 {
        let c = cos(a), s = sin(a)
        return simd_float4x4(columns: (
            SIMD4<Float>(c, 0, -s, 0),
            SIMD4<Float>(0, 1, 0, 0),
            SIMD4<Float>(s, 0, c, 0),
            SIMD4<Float>(0, 0, 0, 1)
        ))
    }

    static func rotZ(_ a: Float) -> simd_float4x4 {
        let c = cos(a), s = sin(a)
        return simd_float4x4(columns: (
            SIMD4<Float>(c, s, 0, 0),
            SIMD4<Float>(-s, c, 0, 0),
            SIMD4<Float>(0, 0, 1, 0),
            SIMD4<Float>(0, 0, 0, 1)
        ))
    }

    static func trs(
        _ tx: Float, _ ty: Float, _ tz: Float,
        rx: Float, ry: Float, rz: Float,
        sx: Float = 1, sy: Float = 1, sz: Float = 1
    ) -> simd_float4x4 {
        let cx = cos(rx), sxn = sin(rx)
        let cy = cos(ry), syn = sin(ry)
        let cz = cos(rz), szn = sin(rz)
        return simd_float4x4(columns: (
            SIMD4<Float>(cy * cz * sx, cy * szn * sx, -syn * sx, 0),
            SIMD4<Float>((sxn * syn * cz - cx * szn) * sy, (sxn * syn * szn + cx * cz) * sy, sxn * cy * sy, 0),
            SIMD4<Float>((cx * syn * cz + sxn * szn) * sz, (cx * syn * szn - sxn * cz) * sz, cx * cy * sz, 0),
            SIMD4<Float>(tx, ty, tz, 1)
        ))
    }

    static func alignY(_ ax: Float, _ ay: Float, _ az: Float) -> simd_float4x4 {
        let len = max(1e-5, sqrt(ax * ax + ay * ay + az * az))
        let vx = ax / len, vy = ay / len, vz = az / len
        if abs(vy - 1) < 1e-4 { return identity }
        if abs(vy + 1) < 1e-4 { return rotX(.pi) }
        let tl = max(1e-5, hypot(vz, vx))
        let tx = -vz / tl, tz = vx / tl
        let ux = -vy * tz, uy = tl, uz = vy * tx
        return simd_float4x4(columns: (
            SIMD4<Float>(tx, 0, tz, 0),
            SIMD4<Float>(vx, vy, vz, 0),
            SIMD4<Float>(ux, uy, uz, 0),
            SIMD4<Float>(0, 0, 0, 1)
        ))
    }
}

// MARK: - Inline Metal OpenGL 1.1 Fixed-Function Shaders

private let gl11MetalShaderSource = """
#include <metal_stdlib>
using namespace metal;

struct GLVertexIn {
    float px, py, pz;
    float nx, ny, nz;
    float u, v;
    float r, g, b;
};

struct GLUniforms {
    float4x4 proj;
    float4x4 view;
    float4x4 model;
    float4 colorAlpha;
    float4 camPos;
    float4 lightPos;
    float4 light2Pos;
    float4 material;
    float4 fogParams;
    float4 palFlags;
    float4 glMode;
};

struct VSOut {
    float4 position [[position]];
    float3 worldPos;
    float3 worldNorm;
    float2 uv;
    float3 col;
    float3 gouraudLit;
    float2 sphereUV;
};

vertex VSOut gl11_vertex(
    const device GLVertexIn *verts [[buffer(0)]],
    constant GLUniforms &u [[buffer(1)]],
    uint vid [[vertex_id]]
) {
    GLVertexIn v = verts[vid];
    float4 wp = u.model * float4(v.px, v.py, v.pz, 1.0);
    float3x3 m3 = float3x3(u.model[0].xyz, u.model[1].xyz, u.model[2].xyz);
    float3 wn = normalize(m3 * float3(v.nx, v.ny, v.nz));

    float3 eyePos = (u.view * wp).xyz;
    float3x3 v3 = float3x3(u.view[0].xyz, u.view[1].xyz, u.view[2].xyz);
    float3 eyeNorm = normalize(v3 * wn);
    float3 uVec = normalize(eyePos);
    float3 rVec = reflect(uVec, eyeNorm);
    float m = 2.0 * sqrt(rVec.x * rVec.x + rVec.y * rVec.y + (rVec.z + 1.0) * (rVec.z + 1.0) + 0.0001);

    VSOut out;
    out.position = u.proj * u.view * wp;
    out.worldPos = wp.xyz;
    out.worldNorm = wn;
    out.uv = float2(v.u, v.v);
    out.col = float3(v.r, v.g, v.b);
    out.sphereUV = float2(rVec.x / m + 0.5, rVec.y / m + 0.5);

    if (u.glMode.z > 0.5) {
        // Exact 1995 OpenGL 1.1 GL_SMOOTH Per-Vertex Gouraud Shading
        float3 V = normalize(u.camPos.xyz - wp.xyz);
        float3 N = dot(wn, V) >= 0.0 ? wn : -wn;
        float3 L1 = normalize(u.lightPos.xyz - wp.xyz);
        float3 base = mix(u.colorAlpha.rgb, out.col, u.material.y);
        float diff1 = max(dot(N, L1), 0.0);
        float3 H1 = normalize(L1 + V);
        float spec1 = pow(max(dot(N, H1), 0.0), max(4.0, u.material.x * 0.65)) * u.light2Pos.w;
        out.gouraudLit = base * (u.lightPos.w + diff1 * 0.86) + float3(spec1 * 0.92);
    } else {
        out.gouraudLit = float3(1.0);
    }
    return out;
}

static constant int kBayer4[16] = {
    0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5
};

static float bayer4(float2 p) {
    int x = int(floor(fmod(p.x, 4.0))) & 3;
    int y = int(floor(fmod(p.y, 4.0))) & 3;
    return float(kBayer4[y * 4 + x]) / 16.0;
}

static float3 evalSphereMap(float2 suv) {
    float band = 0.5 + 0.5 * sin(suv.y * 12.56 + suv.x * 3.14);
    float sky = smoothstep(0.36, 0.64, suv.y);
    return mix(float3(0.20, 0.16, 0.12), float3(0.95, 0.97, 1.0), sky * 0.72 + band * 0.28);
}

fragment float4 gl11_fragment(
    VSOut in [[stage_in]],
    constant GLUniforms &u [[buffer(1)]],
    texture2d<float> tex [[texture(0)]],
    sampler samp [[sampler(0)]],
    bool isFront [[front_facing]]
) {
    float4 texel = float4(1.0);
    if (u.material.z > 0.5) {
        texel = tex.sample(samp, in.uv);
        if (u.material.y < 0.5 && texel.a < 0.35) discard_fragment();
    }

    float3 lit;
    if (u.material.w > 0.5) {
        // Authentic Win95 ssmaze.scr GL_MODULATE fullbright texture OR additive GPU Flurry particles
        lit = texel.rgb * mix(u.colorAlpha.rgb, in.col, u.material.y);
    } else if (u.glMode.z > 0.5) {
        // Exact 1995 OpenGL 1.1 GL_SMOOTH interpolated vertex lighting + GL_SPHERE_MAP
        lit = in.gouraudLit * texel.rgb;
        if (u.glMode.x > 0.5) {
            float3 env = evalSphereMap(in.sphereUV);
            float3 base = mix(u.colorAlpha.rgb, in.col, u.material.y);
            lit = mix(lit, env * mix(float3(1.0), base, 0.45), 0.58);
        }
    } else {
        float3 V = normalize(u.camPos.xyz - in.worldPos);
        float3 N = normalize(in.worldNorm);
        if (dot(N, V) < 0.0) N = -N;
        float3 L1 = normalize(u.lightPos.xyz - in.worldPos);
        float3 L2 = normalize(u.light2Pos.xyz - in.worldPos);
        float3 base = mix(u.colorAlpha.rgb, in.col, u.material.y) * texel.rgb;
        if (u.glMode.x > 0.5) {
            float3 env = evalSphereMap(in.sphereUV);
            base = mix(base, env * mix(float3(1.0), base, 0.52), 0.62);
        }
        float diff1 = max(dot(N, L1), 0.0);
        float diff2 = max(dot(N, L2), 0.0) * 0.35;
        float3 H1 = normalize(L1 + V);
        float spec1 = pow(max(dot(N, H1), 0.0), u.material.x) * u.light2Pos.w;
        float3 H2 = normalize(L2 + V);
        float spec2 = pow(max(dot(N, H2), 0.0), u.material.x * 0.7) * u.light2Pos.w * 0.25;
        lit = base * (u.lightPos.w + diff1 * 0.88 + diff2) + float3(spec1 + spec2);
    }

    if (u.palFlags.w > 0.5) {
        float lum = dot(lit, float3(0.299, 0.587, 0.114));
        lit = u.palFlags.rgb * min(1.15, lum * 1.15);
    }
    if (u.fogParams.w > 0.0) {
        float d = length(u.camPos.xyz - in.worldPos);
        float fog = exp(-d * d * u.fogParams.w * u.fogParams.w);
        lit = mix(u.fogParams.rgb, lit, clamp(fog, 0.0, 1.0));
    }
    if (u.glMode.y > 0.5) {
        // Authentic 1995 opengl32.dll GL_DITHER ordered 4x4 Bayer quantization
        float dth = (bayer4(in.position.xy) - 0.46875) / 9.0;
        lit = floor(clamp(lit + dth, 0.0, 1.0) * 9.0 + 0.5) / 9.0;
    }

    float a = u.colorAlpha.a * texel.a;
    return float4(clamp(lit, 0.0, 1.0) * a, a);
}

struct BlitOut {
    float4 position [[position]];
    float2 uv;
};

struct BlitUniformsIn {
    float2 srcSize;
    float2 dstSize;
    float filterMode;
    float hiDef;
};

vertex BlitOut gl11_blit_vertex(uint vid [[vertex_id]]) {
    float2 pos = float2((vid == 1) ? 3.0 : -1.0, (vid == 2) ? 3.0 : -1.0);
    BlitOut out;
    out.position = float4(pos, 0.0, 1.0);
    out.uv = float2(pos.x * 0.5 + 0.5, 0.5 - pos.y * 0.5);
    return out;
}

static float2 sharpBilinearUV(float2 uv, float2 srcSize, float2 dstSize) {
    float2 scale = max(float2(1.0), floor(dstSize / max(srcSize, float2(1.0))));
    float2 texel = uv * srcSize;
    float2 f = fract(texel);
    float2 region = clamp((f - 0.5) * scale + 0.5, 0.0, 1.0);
    return (floor(texel) + region) / srcSize;
}

fragment float4 gl11_blit_fragment(
    BlitOut in [[stage_in]],
    constant BlitUniformsIn &bu [[buffer(0)]],
    texture2d<float> tex [[texture(0)]],
    sampler sampNear [[sampler(0)]],
    sampler sampLin [[sampler(1)]]
) {
    if (bu.filterMode < 0.5) {
        return bu.hiDef > 0.5 ? tex.sample(sampLin, in.uv) : tex.sample(sampNear, in.uv);
    }
    if (bu.filterMode < 1.5) {
        // Sony Trinitron Aperture-Grille CRT: beam-bloomed scanlines + RGB triad + subtle bezel vignette
        float2 suv = sharpBilinearUV(in.uv, bu.srcSize, bu.dstSize);
        float2 pxStep = 1.0 / max(bu.srcSize, float2(1.0));
        float3 c = tex.sample(sampLin, suv).rgb;
        float3 bloom = (tex.sample(sampLin, suv + float2(pxStep.x, 0.0)).rgb
                      + tex.sample(sampLin, suv - float2(pxStep.x, 0.0)).rgb) * 0.5;
        c = mix(c, max(c, bloom), 0.24);
        float lum = dot(c, float3(0.299, 0.587, 0.114));
        float scanLines = min(bu.srcSize.y, 360.0);
        float scanWave = 0.5 + 0.5 * cos(in.uv.y * scanLines * 6.2831853);
        float beam = mix(0.62, 1.08, pow(scanWave, 1.4 - lum * 0.55));
        int triad = int(floor(in.position.x)) % 3;
        float3 grille = triad == 0 ? float3(1.07, 0.94, 0.94)
                      : (triad == 1 ? float3(0.94, 1.07, 0.94) : float3(0.94, 0.94, 1.07));
        float2 vigV = (in.uv - 0.5) * 2.0;
        float vig = 1.0 - dot(vigV, vigV) * 0.14;
        return float4(clamp(c * beam * grille * vig, 0.0, 1.0), 1.0);
    }
    if (bu.filterMode < 2.5) {
        // Authentic 1994 VGA Delta-Dot Shadow Mask CRT
        float2 suv = sharpBilinearUV(in.uv, bu.srcSize, bu.dstSize);
        float2 pxStep = 1.0 / max(bu.srcSize, float2(1.0));
        float3 c = tex.sample(sampLin, suv).rgb;
        float3 bloom = (tex.sample(sampLin, suv + float2(pxStep.x, 0.0)).rgb
                      + tex.sample(sampLin, suv - float2(pxStep.x, 0.0)).rgb) * 0.5;
        c = mix(c, max(c, bloom), 0.22);
        float lum = dot(c, float3(0.299, 0.587, 0.114));
        float scanLines = min(bu.srcSize.y, 360.0);
        float scanWave = 0.5 + 0.5 * cos(in.uv.y * scanLines * 6.2831853);
        float beam = mix(0.68, 1.08, pow(scanWave, 1.25 - lum * 0.45));
        float stagger = fmod(floor(in.position.y * 0.5), 2.0) * 1.5;
        float dotIdx = fmod(floor(in.position.x) + stagger, 3.0);
        float rowGap = fmod(floor(in.position.y), 2.0) < 1.0 ? 1.03 : 0.92;
        float3 mask = (dotIdx < 1.0 ? float3(1.10, 0.90, 0.90)
                    : (dotIdx < 2.0 ? float3(0.90, 1.10, 0.90) : float3(0.90, 0.90, 1.10))) * rowGap;
        float2 vigV = (in.uv - 0.5) * 2.0;
        float vig = 1.0 - dot(vigV, vigV) * 0.16;
        return float4(clamp(c * beam * mask * vig * 1.05, 0.0, 1.0), 1.0);
    }
    if (bu.filterMode < 3.5) {
        // Retro Emulator Sharp Bilinear upscaling
        float2 suv = sharpBilinearUV(in.uv, bu.srcSize, bu.dstSize);
        return tex.sample(sampLin, suv);
    }
    // AdvMAME Scale2x (EPX) pixel-edge smoothing on GPU
    float2 px = 1.0 / max(bu.srcSize, float2(1.0));
    float2 cell = (floor(in.uv * bu.srcSize) + 0.5) * px;
    float2 sub = fract(in.uv * bu.srcSize);
    float3 E = tex.sample(sampNear, cell).rgb;
    float3 B = tex.sample(sampNear, cell + float2(0.0, -px.y)).rgb;
    float3 D = tex.sample(sampNear, cell + float2(-px.x, 0.0)).rgb;
    float3 F = tex.sample(sampNear, cell + float2(px.x, 0.0)).rgb;
    float3 H = tex.sample(sampNear, cell + float2(0.0, px.y)).rgb;
    float3 outCol = E;
    if (distance(B, H) > 0.04 && distance(D, F) > 0.04) {
        if (sub.x < 0.5 && sub.y < 0.5 && distance(D, B) < 0.04) outCol = D;
        else if (sub.x >= 0.5 && sub.y < 0.5 && distance(B, F) < 0.04) outCol = F;
        else if (sub.x < 0.5 && sub.y >= 0.5 && distance(D, H) < 0.04) outCol = D;
        else if (sub.x >= 0.5 && sub.y >= 0.5 && distance(H, F) < 0.04) outCol = F;
    }
    return float4(outCol, 1.0);
}
"""

// MARK: - Singleton Metal GPU Engine

private final class MetalEngine: @unchecked Sendable {
    static let shared: MetalEngine? = MetalEngine()

    private let lock = NSLock()
    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let psoNoMSAA: MTLRenderPipelineState
    private let psoMSAA: MTLRenderPipelineState
    private let psoDrawableMSAA: MTLRenderPipelineState
    private let psoAddNoMSAA: MTLRenderPipelineState
    private let psoAddMSAA: MTLRenderPipelineState
    private let psoAddDrawableMSAA: MTLRenderPipelineState
    private let psoBlitDrawable: MTLRenderPipelineState
    private let psoBlitOffscreen: MTLRenderPipelineState
    let msaaSamples: Int
    private let depthState: MTLDepthStencilState
    private let blitDepthState: MTLDepthStencilState
    private let sampNearest: MTLSamplerState
    private let sampLinear: MTLSamplerState
    private let whiteTex: MTLTexture
    private let candyPipeTex: MTLTexture
    private let flurryTex: MTLTexture

    // Offscreen render targets (recreated only on size/mode change)
    private var rtW = 0, rtH = 0, rtSamples = 1
    private var colorTex: MTLTexture?
    private var postTex: MTLTexture?
    private var msaaColorTex: MTLTexture?
    private var depthTex: MTLTexture?
    private var readbackBytes: [UInt8] = []

    // Dynamic reusable GPU geometry buffers (zero per-frame heap churn)
    private var dynVertBuf: MTLBuffer
    private var dynIdxBuf: MTLBuffer
    private let maxDynVerts = 24_000
    private let maxDynIdx = 72_000
    private var dynVerts: [GLVertex] = []
    private var dynIdx: [UInt16] = []

    // Static cached 3D meshes
    private let cylMesh: GLMesh
    private let flangeMesh: GLMesh
    private let sphereMesh: GLMesh
    private let unitSphereMesh: GLMesh
    private let unitCylMesh: GLMesh
    private let unitCubeMesh: GLMesh
    private let nextCubeMesh: GLMesh
    private let octaMesh: GLMesh
    private let icosaMesh: GLMesh
    private let icosaRawVerts: [SIMD3<Float>]
    private let icosaRawFaces: [(Int, Int, Int)]
    private let spriteQuadMesh: GLMesh
    private let teapotMesh: GLMesh
    private let gearRedMesh: GLMesh
    private let gearGreenMesh: GLMesh
    private let gearBlueMesh: GLMesh
    private let coilMesh: GLMesh

    // Cached procedural textures
    private var planetTexRetro: MTLTexture?
    private var planetTexHD: MTLTexture?
    private var mazeTexRetro: MazeTexSet?
    private var mazeTexHD: MazeTexSet?
    private let mazeWorld: MazeWorld

    // Cached pipe lattice & 3D extruded glyph meshes
    private var pipeSeedIdx = 0
    private var pipeHeadCount = 4
    private var pipeItems: [PipeItem] = []
    private var glyphCache: [Character: (mesh: GLMesh?, adv: Float)] = [:]

    private struct MazeTexSet {
        let walls: [MTLTexture]
        let floors: [MTLTexture]
        let ceilings: [MTLTexture]
        let poster: MTLTexture
        let startTex: MTLTexture
        let smileyTex: MTLTexture
        let ratTex: MTLTexture
    }

    private struct MazeAction {
        let isMove: Bool
        let x0: Float, z0: Float, x1: Float, z1: Float
        let a0: Float, a1: Float, roll0: Float, roll1: Float
        let t0: Float, t1: Float, dur: Float
    }

    private struct MazeWorld {
        let grid: [[Bool]]
        let walls: GLMesh
        let posters: GLMesh?
        let floor: GLMesh
        let ceiling: GLMesh
        let actions: [MazeAction]
        let totalDur: Float
        let markers: [(x: Float, z: Float, idx: Int)]
        let startBanner: (x: Float, z: Float)
        let smiley: (x: Float, z: Float)
        let ratPaths: [[(Int, Int)]]
    }

    private struct PipeItem {
        enum Kind { case pipe, ball, flange, teapot }
        let kind: Kind
        let pos: SIMD3<Float>
        let colorIdx: Int
        let rot: Float
        let model: simd_float4x4
    }

    private init?() {
        guard let dev = MTLCreateSystemDefaultDevice(),
              let q = dev.makeCommandQueue() else {
            fputs("[RetroMetalGL] No Metal device or command queue available.\n", stderr)
            return nil
        }
        let lib: MTLLibrary
        do {
            lib = try dev.makeLibrary(source: gl11MetalShaderSource, options: nil)
        } catch {
            fputs("[RetroMetalGL] Shader compile failed: \(error)\n", stderr)
            return nil
        }
        guard let vf = lib.makeFunction(name: "gl11_vertex"),
              let ff = lib.makeFunction(name: "gl11_fragment"),
              let bvf = lib.makeFunction(name: "gl11_blit_vertex"),
              let bff = lib.makeFunction(name: "gl11_blit_fragment") else {
            fputs("[RetroMetalGL] Missing vertex/fragment entrypoints.\n", stderr)
            return nil
        }
        self.device = dev
        self.queue = q
        self.msaaSamples = dev.supportsTextureSampleCount(4) ? 4 : 1

        func makePSO(samples: Int, pixelFormat: MTLPixelFormat, additive: Bool = false) -> MTLRenderPipelineState? {
            let desc = MTLRenderPipelineDescriptor()
            desc.vertexFunction = vf
            desc.fragmentFunction = ff
            desc.colorAttachments[0].pixelFormat = pixelFormat
            desc.colorAttachments[0].isBlendingEnabled = true
            desc.colorAttachments[0].sourceRGBBlendFactor = .one
            desc.colorAttachments[0].destinationRGBBlendFactor = additive ? .one : .oneMinusSourceAlpha
            desc.colorAttachments[0].sourceAlphaBlendFactor = .one
            desc.colorAttachments[0].destinationAlphaBlendFactor = additive ? .one : .oneMinusSourceAlpha
            desc.depthAttachmentPixelFormat = .depth32Float
            desc.rasterSampleCount = samples
            do {
                return try dev.makeRenderPipelineState(descriptor: desc)
            } catch {
                fputs("[RetroMetalGL] PSO (\(samples)x) failed: \(error)\n", stderr)
                return nil
            }
        }

        let blitDesc = MTLRenderPipelineDescriptor()
        blitDesc.vertexFunction = bvf
        blitDesc.fragmentFunction = bff
        blitDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        blitDesc.depthAttachmentPixelFormat = .depth32Float
        blitDesc.rasterSampleCount = self.msaaSamples

        let blitOffDesc = MTLRenderPipelineDescriptor()
        blitOffDesc.vertexFunction = bvf
        blitOffDesc.fragmentFunction = bff
        blitOffDesc.colorAttachments[0].pixelFormat = .rgba8Unorm
        blitOffDesc.rasterSampleCount = 1

        guard let p1 = makePSO(samples: 1, pixelFormat: .rgba8Unorm),
              let p4 = makePSO(samples: self.msaaSamples, pixelFormat: .rgba8Unorm),
              let pd = makePSO(samples: self.msaaSamples, pixelFormat: .bgra8Unorm),
              let pa1 = makePSO(samples: 1, pixelFormat: .rgba8Unorm, additive: true),
              let pa4 = makePSO(samples: self.msaaSamples, pixelFormat: .rgba8Unorm, additive: true),
              let pad = makePSO(samples: self.msaaSamples, pixelFormat: .bgra8Unorm, additive: true),
              let pb = try? dev.makeRenderPipelineState(descriptor: blitDesc),
              let pbo = try? dev.makeRenderPipelineState(descriptor: blitOffDesc) else { return nil }
        self.psoNoMSAA = p1
        self.psoMSAA = p4
        self.psoDrawableMSAA = pd
        self.psoAddNoMSAA = pa1
        self.psoAddMSAA = pa4
        self.psoAddDrawableMSAA = pad
        self.psoBlitDrawable = pb
        self.psoBlitOffscreen = pbo

        let dDesc = MTLDepthStencilDescriptor()
        dDesc.depthCompareFunction = .lessEqual
        dDesc.isDepthWriteEnabled = true
        let bdDesc = MTLDepthStencilDescriptor()
        bdDesc.depthCompareFunction = .always
        bdDesc.isDepthWriteEnabled = false
        guard let ds = dev.makeDepthStencilState(descriptor: dDesc),
              let bds = dev.makeDepthStencilState(descriptor: bdDesc) else { return nil }
        self.depthState = ds
        self.blitDepthState = bds

        let sNear = MTLSamplerDescriptor()
        sNear.minFilter = .nearest; sNear.magFilter = .nearest
        sNear.sAddressMode = .repeat; sNear.tAddressMode = .repeat
        let sLin = MTLSamplerDescriptor()
        sLin.minFilter = .linear; sLin.magFilter = .linear
        sLin.sAddressMode = .repeat; sLin.tAddressMode = .repeat
        guard let sn = dev.makeSamplerState(descriptor: sNear),
              let sl = dev.makeSamplerState(descriptor: sLin) else { return nil }
        self.sampNearest = sn
        self.sampLinear = sl

        guard let wTex = Self.makeTexture(device: dev, width: 2, height: 2, rgba: [UInt8](repeating: 255, count: 16)),
              let cTex = Self.makeCanvasTexture(device: dev, size: 128, draw: { ctx, S in
                  let sf = CGFloat(S)
                  ctx.setFillColor(RetroHDMath.cgRGB255(245, 242, 236))
                  ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
                  // Classic Win95 sspipes.scr diagonal candy-cane / barber-pole stripe texture
                  for k in -4...6 {
                      let x0 = CGFloat(k) * sf * 0.25
                      ctx.setFillColor((k & 1) == 0 ? RetroHDMath.cgRGB255(214, 34, 34) : RetroHDMath.cgRGB255(28, 136, 62))
                      ctx.move(to: CGPoint(x: x0, y: 0))
                      ctx.addLine(to: CGPoint(x: x0 + sf * 0.11, y: 0))
                      ctx.addLine(to: CGPoint(x: x0 + sf * 0.11 + sf, y: sf))
                      ctx.addLine(to: CGPoint(x: x0 + sf, y: sf))
                      ctx.closePath(); ctx.fillPath()
                  }
              }),
              let fTex = Self.makeFlurrySmokeTexture(device: dev),
              let dv = dev.makeBuffer(length: maxDynVerts * MemoryLayout<GLVertex>.stride, options: .storageModeShared),
              let di = dev.makeBuffer(length: maxDynIdx * MemoryLayout<UInt16>.stride, options: .storageModeShared) else {
            return nil
        }
        self.whiteTex = wTex
        self.candyPipeTex = cTex
        self.flurryTex = fTex
        self.dynVertBuf = dv
        self.dynIdxBuf = di

        self.cylMesh = Self.buildCylinder(dev, segs: 20, r: 0.185, len: 0.88, capped: false)
        self.flangeMesh = Self.buildCylinder(dev, segs: 20, r: 0.238, len: 0.14, capped: true)
        self.sphereMesh = Self.buildSphere(dev, lat: 15, lon: 22, r: 0.228)
        self.unitSphereMesh = Self.buildSphere(dev, lat: 24, lon: 32, r: 1.0)
        self.unitCylMesh = Self.buildCylinder(dev, segs: 12, r: 0.045, len: 1.0, capped: false)
        self.unitCubeMesh = Self.buildUnitCube(dev, r: 0.5, faceCols: nil)
        self.nextCubeMesh = Self.buildUnitCube(dev, r: 0.85, faceCols: [
            SIMD3<Float>(0.14, 0.14, 0.16), SIMD3<Float>(0.92, 0.22, 0.22),
            SIMD3<Float>(0.18, 0.76, 0.30), SIMD3<Float>(0.20, 0.48, 0.96),
            SIMD3<Float>(0.96, 0.82, 0.14), SIMD3<Float>(0.86, 0.24, 0.80)
        ])
        self.octaMesh = Self.buildOctahedron(dev, r: 1.15)
        let ico = Self.buildIcosahedron(dev, r: 0.24)
        self.icosaMesh = ico.mesh
        self.icosaRawVerts = ico.verts
        self.icosaRawFaces = ico.faces
        self.spriteQuadMesh = Self.buildSpriteQuad(dev)
        self.teapotMesh = Self.buildTeapot(dev)
        self.gearRedMesh = Self.buildGear(dev, innerR: 0.50, outerR: 2.0, width: 0.50, teeth: 20, depth: 0.35)
        self.gearGreenMesh = Self.buildGear(dev, innerR: 0.25, outerR: 1.0, width: 1.0, teeth: 10, depth: 0.35)
        self.gearBlueMesh = Self.buildGear(dev, innerR: 0.65, outerR: 1.0, width: 0.25, teeth: 10, depth: 0.35)
        self.coilMesh = Self.buildCoil(dev)
        self.mazeWorld = Self.buildMazeWorld(dev)
        self.pipeItems = Self.generatePipes(seed: 0x3D91_9E57, headCount: 4)
        self.dynVerts.reserveCapacity(8192)
        self.dynIdx.reserveCapacity(24576)
    }

    private static func tryMakeMesh(_ device: MTLDevice, verts: [GLVertex], indices: [UInt16]) -> GLMesh? {
        guard !verts.isEmpty, !indices.isEmpty,
              let vb = device.makeBuffer(bytes: verts, length: verts.count * MemoryLayout<GLVertex>.stride, options: .storageModeShared),
              let ib = device.makeBuffer(bytes: indices, length: indices.count * MemoryLayout<UInt16>.stride, options: .storageModeShared) else {
            return nil
        }
        return GLMesh(vbuf: vb, ibuf: ib, indexCount: indices.count)
    }

    private static func makeMesh(_ device: MTLDevice, verts: [GLVertex], indices: [UInt16]) -> GLMesh {
        let vb = device.makeBuffer(bytes: verts, length: max(1, verts.count) * MemoryLayout<GLVertex>.stride, options: .storageModeShared)!
        let ib = device.makeBuffer(bytes: indices, length: max(1, indices.count) * MemoryLayout<UInt16>.stride, options: .storageModeShared)!
        return GLMesh(vbuf: vb, ibuf: ib, indexCount: indices.count)
    }

    private static func makeTexture(device: MTLDevice, width: Int, height: Int, rgba: [UInt8]) -> MTLTexture? {
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false)
        desc.storageMode = .shared
        desc.usage = .shaderRead
        guard let tex = device.makeTexture(descriptor: desc) else { return nil }
        rgba.withUnsafeBytes { ptr in
            if let base = ptr.baseAddress {
                tex.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: base, bytesPerRow: width * 4)
            }
        }
        return tex
    }

    private static func makeCanvasTexture(device: MTLDevice, size: Int, draw: (CGContext, Int) -> Void) -> MTLTexture? {
        var bytes = [UInt8](repeating: 0, count: size * size * 4)
        bytes.withUnsafeMutableBytes { raw in
            guard let cg = RetroHDMath.makeBitmapContext(width: size, height: size, pixels: raw.baseAddress) else { return }
            cg.translateBy(x: 0, y: CGFloat(size))
            cg.scaleBy(x: 1, y: -1)
            draw(cg, size)
        }
        return makeTexture(device: device, width: size, height: size, rgba: bytes)
    }

    private static func makeFlurrySmokeTexture(device: MTLDevice) -> MTLTexture? {
        let S = 64
        var rgba = [UInt8](repeating: 0, count: S * S * 4)
        let half = Double(S) * 0.5
        for y in 0..<S {
            for x in 0..<S {
                let dx = (Double(x) + 0.5 - half) / half
                let dy = (Double(y) + 0.5 - half) / half
                let r2 = dx * dx + dy * dy
                let g = r2 < 1.0 ? exp(-r2 * 3.1) * (1.0 - r2) : 0.0
                let a = UInt8(RetroHDMath.clamp(g * 255.0, 0, 255))
                let idx = (y * S + x) * 4
                rgba[idx] = 255; rgba[idx + 1] = 255; rgba[idx + 2] = 255; rgba[idx + 3] = a
            }
        }
        return makeTexture(device: device, width: S, height: S, rgba: rgba)
    }

    private func ensureRenderTarget(width: Int, height: Int, samples: Int) -> Bool {
        if rtW == width && rtH == height && rtSamples == samples && colorTex != nil && postTex != nil && depthTex != nil {
            return true
        }
        let cDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false)
        cDesc.storageMode = .shared
        cDesc.usage = [.renderTarget, .shaderRead]
        guard let cTex = device.makeTexture(descriptor: cDesc),
              let pTex = device.makeTexture(descriptor: cDesc) else { return false }

        var mTex: MTLTexture? = nil
        if samples > 1 {
            let mDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false)
            mDesc.textureType = .type2DMultisample
            mDesc.sampleCount = samples
            mDesc.storageMode = .private
            mDesc.usage = .renderTarget
            mTex = device.makeTexture(descriptor: mDesc)
        }

        let dDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .depth32Float, width: width, height: height, mipmapped: false)
        dDesc.textureType = samples > 1 ? .type2DMultisample : .type2D
        dDesc.sampleCount = samples
        dDesc.storageMode = .private
        dDesc.usage = .renderTarget
        guard let dTex = device.makeTexture(descriptor: dDesc) else { return false }

        colorTex = cTex
        postTex = pTex
        msaaColorTex = mTex
        depthTex = dTex
        rtW = width; rtH = height; rtSamples = samples
        readbackBytes = [UInt8](repeating: 0, count: width * height * 4)
        return true
    }

    private func palColors(_ pal: DisplayPalette) -> (tint: SIMD3<Float>, mono: Float, pipes: [SIMD3<Float>]) {
        switch pal {
        case .ega:
            return (SIMD3<Float>(1, 1, 1), 0, [
                SIMD3<Float>(0.28, 0.84, 0.44), SIMD3<Float>(0.34, 0.88, 0.90),
                SIMD3<Float>(0.94, 0.58, 0.22), SIMD3<Float>(0.84, 0.86, 0.90),
                SIMD3<Float>(0.92, 0.26, 0.28), SIMD3<Float>(0.26, 0.56, 0.95),
                SIMD3<Float>(0.96, 0.84, 0.26), SIMD3<Float>(0.86, 0.36, 0.82)
            ])
        case .amber:
            return (SIMD3<Float>(1.0, 0.68, 0.14), 1, [
                SIMD3<Float>(1.0, 0.72, 0.18), SIMD3<Float>(0.82, 0.52, 0.08),
                SIMD3<Float>(0.95, 0.82, 0.36), SIMD3<Float>(0.68, 0.40, 0.05)
            ])
        case .phosphor:
            return (SIMD3<Float>(0.34, 1.0, 0.38), 1, [
                SIMD3<Float>(0.40, 1.0, 0.45), SIMD3<Float>(0.20, 0.76, 0.26),
                SIMD3<Float>(0.68, 1.0, 0.70), SIMD3<Float>(0.14, 0.56, 0.18)
            ])
        case .mono:
            return (SIMD3<Float>(1, 1, 1), 1, [
                SIMD3<Float>(0.92, 0.92, 0.92), SIMD3<Float>(0.68, 0.68, 0.68),
                SIMD3<Float>(0.82, 0.82, 0.82), SIMD3<Float>(0.52, 0.52, 0.52)
            ])
        }
    }

    // MARK: - Main Render Entry Points (Direct MTKView Swapchain + Offscreen CGImage for Tests)

    private func encodeScene(
        _ enc: MTLRenderCommandEncoder,
        pso: MTLRenderPipelineState,
        addPso: MTLRenderPipelineState,
        mode: ScreensaverMode,
        targetW: Int,
        targetH: Int,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        hiDef: Bool,
        clockText: String,
        options: SaverOptions
    ) {
        enc.setRenderPipelineState(pso)
        enc.setDepthStencilState(depthState)
        enc.setFrontFacing(.counterClockwise)
        enc.setViewport(MTLViewport(originX: 0, originY: 0, width: Double(targetW), height: Double(targetH), znear: 0, zfar: 1))

        let palInfo = palColors(palette)
        let t = Float(elapsed * 4.2) // Matches web real-time pacing (StarfieldClock advances 0.10/sec)
        let aspect = Float(targetW) / Float(max(1, targetH))
        let isMaze = mode == .maze3D
        var u = GLUniforms(
            proj: M4.perspective(fovY: isMaze ? 1.18 : 0.76, aspect: aspect, near: 0.08, far: 80.0),
            view: M4.identity,
            model: M4.identity,
            colorAlpha: SIMD4<Float>(1, 1, 1, 1),
            camPos: SIMD4<Float>(0, 0, 6, 0),
            lightPos: SIMD4<Float>(6, 8, 10, 0.24),
            light2Pos: SIMD4<Float>(-6, -5, 6, 0.72),
            material: SIMD4<Float>(64, 0, 0, 0),
            fogParams: SIMD4<Float>(0, 0, 0, 0),
            palFlags: SIMD4<Float>(palInfo.tint.x, palInfo.tint.y, palInfo.tint.z, palInfo.mono),
            glMode: SIMD4<Float>(0, hiDef ? 0 : 1, hiDef ? 0 : 1, 0)
        )

        let sampler = hiDef ? sampLinear : sampNearest
        enc.setFragmentSamplerState(sampler, index: 0)
        enc.setFragmentTexture(whiteTex, index: 0)

        switch mode {
        case .pipes3D: renderPipes(enc, &u, t: t, aspect: aspect, density: density, palPipes: palInfo.pipes, options: options)
        case .maze3D: renderMaze(enc, &u, t: t, aspect: aspect, hiDef: hiDef, options: options)
        case .flowerBox3D: renderFlowerBox(enc, &u, t: t, aspect: aspect, density: density)
        case .flyingObjects3D: renderFlyingObjects(enc, &u, t: t, aspect: aspect)
        case .text3D: renderText3D(enc, &u, t: t, aspect: aspect, text: clockText.isEmpty ? "OpenGL" : clockText, options: options)
        case .sgiGears: renderGears(enc, &u, t: t)
        case .sgiAtlantis: renderAtlantis(enc, &u, t: t)
        case .beosTeapot: renderBeOSTeapot(enc, &u, t: t)
        case .sgiHypercube: renderHypercube(enc, &u, t: t)
        case .sgiElectroPaint: renderElectroPaint(enc, &u, t: t)
        case .x11Sproingies: renderSproingies(enc, &u, t: t)
        case .x11GLPlanet: renderGLPlanet(enc, &u, t: t, hiDef: hiDef)
        case .x11Rubik: renderRubik(enc, &u, t: t)
        case .x11Moebius: renderMoebius(enc, &u, t: t)
        case .x11Superquadrics: renderSuperquadrics(enc, &u, t: t)
        case .nextSwirl: renderNextCube(enc, &u, t: t)
        case .nextPolyhedra: renderNextPolyhedra(enc, &u, t: t)
        case .osxFlurry: renderFlurry(enc, &u, addPso: addPso, t: t, aspect: aspect, density: density, hiDef: hiDef, options: options)
        default: break
        }
    }

    func renderToView(
        _ view: MTKView,
        mode: ScreensaverMode,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        hiDef: Bool,
        clockText: String,
        filterMode: RetroFilterMode = .off,
        options: SaverOptions = SaverOptions()
    ) {
        lock.lock()
        defer { lock.unlock() }

        let dw = Int(view.drawableSize.width)
        let dh = Int(view.drawableSize.height)
        guard dw > 0, dh > 0,
              let drawable = view.currentDrawable,
              let passDesc = view.currentRenderPassDescriptor,
              let cmdBuf = queue.makeCommandBuffer() else { return }

        let isAtlantis = mode == .sgiAtlantis
        let clearCol = isAtlantis
            ? MTLClearColor(red: 0.0, green: 0.36, blue: 0.64, alpha: 1.0)
            : MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)

        if hiDef && filterMode == .off {
            // Direct native-resolution 4x MSAA render to CAMetalDrawable (zero CPU readback, zero blit)
            passDesc.colorAttachments[0].clearColor = clearCol
            passDesc.colorAttachments[0].loadAction = .clear
            passDesc.depthAttachment.clearDepth = 1.0
            passDesc.depthAttachment.loadAction = .clear
            guard let enc = cmdBuf.makeRenderCommandEncoder(descriptor: passDesc) else { return }
            encodeScene(enc, pso: psoDrawableMSAA, addPso: psoAddDrawableMSAA, mode: mode, targetW: dw, targetH: dh, elapsed: elapsed, density: density, palette: palette, hiDef: true, clockText: clockText, options: options)
            enc.endEncoding()
        } else {
            // Pass 1: Render into offscreen target (640x360 1x Original or 1280x720 4x Hi-Def with GPU CRT/AA filter)
            let aspect = max(0.5, min(2.5, Float(dw) / Float(dh)))
            let srcW = hiDef ? 1280 : 640
            let srcH = max(180, Int(round(Float(srcW) / aspect)) & ~1)
            let samples = hiDef ? msaaSamples : 1
            guard ensureRenderTarget(width: srcW, height: srcH, samples: samples),
                  let cTex = colorTex, let dTex = depthTex else { return }

            let offRP = MTLRenderPassDescriptor()
            if samples > 1, let mTex = msaaColorTex {
                offRP.colorAttachments[0].texture = mTex
                offRP.colorAttachments[0].resolveTexture = cTex
                offRP.colorAttachments[0].storeAction = .multisampleResolve
            } else {
                offRP.colorAttachments[0].texture = cTex
                offRP.colorAttachments[0].storeAction = .store
            }
            offRP.colorAttachments[0].loadAction = .clear
            offRP.colorAttachments[0].clearColor = clearCol
            offRP.depthAttachment.texture = dTex
            offRP.depthAttachment.loadAction = .clear
            offRP.depthAttachment.storeAction = .dontCare
            offRP.depthAttachment.clearDepth = 1.0

            if let offEnc = cmdBuf.makeRenderCommandEncoder(descriptor: offRP) {
                encodeScene(
                    offEnc,
                    pso: samples > 1 ? psoMSAA : psoNoMSAA,
                    addPso: samples > 1 ? psoAddMSAA : psoAddNoMSAA,
                    mode: mode,
                    targetW: srcW,
                    targetH: srcH,
                    elapsed: elapsed,
                    density: density,
                    palette: palette,
                    hiDef: hiDef,
                    clockText: clockText,
                    options: options
                )
                offEnc.endEncoding()
            }

            // Pass 2: GPU filter/upscale blit straight onto MTKView swapchain drawable (CRT Trinitron / Sharp Bilinear / Scale2x / Nearest)
            passDesc.colorAttachments[0].loadAction = .dontCare
            passDesc.depthAttachment.loadAction = .dontCare
            if let blitEnc = cmdBuf.makeRenderCommandEncoder(descriptor: passDesc) {
                var bu = BlitUniforms(
                    srcSize: SIMD2<Float>(Float(srcW), Float(srcH)),
                    dstSize: SIMD2<Float>(Float(dw), Float(dh)),
                    filterMode: filterMode.shaderCode,
                    hiDef: hiDef ? 1 : 0
                )
                blitEnc.setRenderPipelineState(psoBlitDrawable)
                blitEnc.setDepthStencilState(blitDepthState)
                blitEnc.setViewport(MTLViewport(originX: 0, originY: 0, width: Double(dw), height: Double(dh), znear: 0, zfar: 1))
                blitEnc.setFragmentBytes(&bu, length: MemoryLayout<BlitUniforms>.stride, index: 0)
                blitEnc.setFragmentTexture(cTex, index: 0)
                blitEnc.setFragmentSamplerState(sampNearest, index: 0)
                blitEnc.setFragmentSamplerState(sampLinear, index: 1)
                blitEnc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
                blitEnc.endEncoding()
            }
        }

        cmdBuf.present(drawable)
        cmdBuf.commit()
    }

    func render(
        mode: ScreensaverMode,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        hiDef: Bool,
        clockText: String,
        aspect: Float,
        filterMode: RetroFilterMode = .off,
        options: SaverOptions = SaverOptions()
    ) -> CGImage? {
        lock.lock()
        defer { lock.unlock() }

        let targetW = hiDef ? 1280 : 640
        let targetH = max(180, Int(round(Float(targetW) / aspect)) & ~1)
        let samples = hiDef ? msaaSamples : 1
        guard ensureRenderTarget(width: targetW, height: targetH, samples: samples),
              let cTex = colorTex, let pTex = postTex, let dTex = depthTex,
              let cmdBuf = queue.makeCommandBuffer() else { return nil }

        let rp = MTLRenderPassDescriptor()
        let isAtlantis = mode == .sgiAtlantis
        if samples > 1, let mTex = msaaColorTex {
            rp.colorAttachments[0].texture = mTex
            rp.colorAttachments[0].resolveTexture = cTex
            rp.colorAttachments[0].storeAction = .multisampleResolve
        } else {
            rp.colorAttachments[0].texture = cTex
            rp.colorAttachments[0].storeAction = .store
        }
        rp.colorAttachments[0].loadAction = .clear
        rp.colorAttachments[0].clearColor = isAtlantis
            ? MTLClearColor(red: 0.0, green: 0.36, blue: 0.64, alpha: 1.0)
            : MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        rp.depthAttachment.texture = dTex
        rp.depthAttachment.loadAction = .clear
        rp.depthAttachment.storeAction = .dontCare
        rp.depthAttachment.clearDepth = 1.0

        guard let enc = cmdBuf.makeRenderCommandEncoder(descriptor: rp) else { return nil }
        encodeScene(
            enc,
            pso: samples > 1 ? psoMSAA : psoNoMSAA,
            addPso: samples > 1 ? psoAddMSAA : psoAddNoMSAA,
            mode: mode,
            targetW: targetW,
            targetH: targetH,
            elapsed: elapsed,
            density: density,
            palette: palette,
            hiDef: hiDef,
            clockText: clockText,
            options: options
        )
        enc.endEncoding()

        var outTex = cTex
        if filterMode != .off {
            let postRP = MTLRenderPassDescriptor()
            postRP.colorAttachments[0].texture = pTex
            postRP.colorAttachments[0].loadAction = .dontCare
            postRP.colorAttachments[0].storeAction = .store
            if let bEnc = cmdBuf.makeRenderCommandEncoder(descriptor: postRP) {
                var bu = BlitUniforms(
                    srcSize: SIMD2<Float>(Float(targetW), Float(targetH)),
                    dstSize: SIMD2<Float>(Float(targetW), Float(targetH)),
                    filterMode: filterMode.shaderCode,
                    hiDef: hiDef ? 1 : 0
                )
                bEnc.setRenderPipelineState(psoBlitOffscreen)
                bEnc.setViewport(MTLViewport(originX: 0, originY: 0, width: Double(targetW), height: Double(targetH), znear: 0, zfar: 1))
                bEnc.setFragmentBytes(&bu, length: MemoryLayout<BlitUniforms>.stride, index: 0)
                bEnc.setFragmentTexture(cTex, index: 0)
                bEnc.setFragmentSamplerState(sampNearest, index: 0)
                bEnc.setFragmentSamplerState(sampLinear, index: 1)
                bEnc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
                bEnc.endEncoding()
                outTex = pTex
            }
        }

        cmdBuf.commit()
        cmdBuf.waitUntilCompleted()
        guard cmdBuf.status == .completed else { return nil }

        outTex.getBytes(&readbackBytes, bytesPerRow: targetW * 4, from: MTLRegionMake2D(0, 0, targetW, targetH), mipmapLevel: 0)
        let data = Data(readbackBytes)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            width: targetW,
            height: targetH,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: targetW * 4,
            space: RetroHDMath.colorSpace,
            bitmapInfo: RetroHDMath.bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: hiDef || filterMode != .off,
            intent: .defaultIntent
        )
    }

    private func drawMesh(
        _ enc: MTLRenderCommandEncoder,
        _ mesh: GLMesh,
        uniforms u: inout GLUniforms,
        model: simd_float4x4,
        color: SIMD3<Float>,
        shininess: Float = 64,
        spec: Float = 0.72,
        ambient: Float = 0.24,
        vertColor: Bool = false,
        tex: MTLTexture? = nil,
        unlitTex: Bool = false,
        chrome: Bool = false
    ) {
        guard mesh.indexCount > 0 else { return }
        u.model = model
        u.colorAlpha = SIMD4<Float>(color.x, color.y, color.z, 1.0)
        u.lightPos.w = ambient
        u.light2Pos.w = spec
        u.material = SIMD4<Float>(shininess, vertColor ? 1 : 0, tex != nil ? 1 : 0, unlitTex ? 1 : 0)
        u.glMode.x = chrome ? 1 : 0
        enc.setVertexBuffer(mesh.vbuf, offset: 0, index: 0)
        enc.setVertexBytes(&u, length: MemoryLayout<GLUniforms>.stride, index: 1)
        enc.setFragmentBytes(&u, length: MemoryLayout<GLUniforms>.stride, index: 1)
        enc.setFragmentTexture(tex ?? whiteTex, index: 0)
        enc.drawIndexedPrimitives(type: .triangle, indexCount: mesh.indexCount, indexType: .uint16, indexBuffer: mesh.ibuf, indexBufferOffset: 0)
    }

    private func drawDynamic(
        _ enc: MTLRenderCommandEncoder,
        uniforms u: inout GLUniforms,
        model: simd_float4x4,
        color: SIMD3<Float>,
        shininess: Float = 72,
        spec: Float = 0.85,
        ambient: Float = 0.26,
        vertColor: Bool = true,
        chrome: Bool = false
    ) {
        let vc = min(dynVerts.count, maxDynVerts)
        let ic = min(dynIdx.count, maxDynIdx)
        guard vc > 0, ic > 0 else { return }
        dynVerts.withUnsafeBytes { raw in
            if let src = raw.baseAddress {
                memcpy(dynVertBuf.contents(), src, vc * MemoryLayout<GLVertex>.stride)
            }
        }
        dynIdx.withUnsafeBytes { raw in
            if let src = raw.baseAddress {
                memcpy(dynIdxBuf.contents(), src, ic * MemoryLayout<UInt16>.stride)
            }
        }
        u.model = model
        u.colorAlpha = SIMD4<Float>(color.x, color.y, color.z, 1.0)
        u.lightPos.w = ambient
        u.light2Pos.w = spec
        u.material = SIMD4<Float>(shininess, vertColor ? 1 : 0, 0, 0)
        u.glMode.x = chrome ? 1 : 0
        enc.setVertexBuffer(dynVertBuf, offset: 0, index: 0)
        enc.setVertexBytes(&u, length: MemoryLayout<GLUniforms>.stride, index: 1)
        enc.setFragmentBytes(&u, length: MemoryLayout<GLUniforms>.stride, index: 1)
        enc.setFragmentTexture(whiteTex, index: 0)
        enc.drawIndexedPrimitives(type: .triangle, indexCount: ic, indexType: .uint16, indexBuffer: dynIdxBuf, indexBufferOffset: 0)
    }

    private static func tri(_ v: Float) -> Float {
        let m = (v.truncatingRemainder(dividingBy: 2.0) + 2.0).truncatingRemainder(dividingBy: 2.0)
        return m <= 1.0 ? m : 2.0 - m
    }

    // MARK: - 1. 3D Pipes (sspipes.scr — Fixed Camera, Multi-Head Lattice, Ball/Flange/Utah Teapot Joints)

    private static func generatePipes(seed: UInt64, headCount: Int) -> [PipeItem] {
        var r = RetroRNG(seed: seed)
        let GX = 16, GY = 12, GZ = 12
        let STEP: Float = 0.88
        var occ = Set<Int>()
        func key(_ x: Int, _ y: Int, _ z: Int) -> Int { (z * GY + y) * GX + x }
        func world(_ x: Int, _ y: Int, _ z: Int) -> SIMD3<Float> {
            SIMD3<Float>((Float(x) - Float(GX - 1) * 0.5) * STEP, (Float(y) - Float(GY - 1) * 0.5) * STEP, (Float(z) - Float(GZ - 1) * 0.5) * STEP)
        }
        let dirs: [(Int, Int, Int)] = [(1,0,0), (-1,0,0), (0,1,0), (0,-1,0), (0,0,1), (0,0,-1)]
        var items: [PipeItem] = []
        var teapots = 0
        var nextColor = r.nextInt(8)

        struct Head { var cx, cy, cz, dir, colorIdx, steps: Int }
        func spawn(_ preferCenter: Bool) -> Head? {
            for tries in 0..<90 {
                let cx = (preferCenter && tries < 12) ? Int(Float(GX) * 0.3 + Float(r.nextUnit()) * Float(GX) * 0.4) : 1 + r.nextInt(GX - 2)
                let cy = (preferCenter && tries < 12) ? Int(Float(GY) * 0.25 + Float(r.nextUnit()) * Float(GY) * 0.5) : 1 + r.nextInt(GY - 2)
                let cz = (preferCenter && tries < 12) ? Int(Float(GZ) * 0.25 + Float(r.nextUnit()) * Float(GZ) * 0.5) : 1 + r.nextInt(GZ - 2)
                if !occ.contains(key(cx, cy, cz)) {
                    occ.insert(key(cx, cy, cz))
                    let ci = nextColor % 8; nextColor += 1
                    let wp = world(cx, cy, cz)
                    items.append(PipeItem(kind: .ball, pos: wp, colorIdx: ci, rot: 0, model: M4.translate(wp.x, wp.y, wp.z)))
                    return Head(cx: cx, cy: cy, cz: cz, dir: r.nextInt(6), colorIdx: ci, steps: 0)
                }
            }
            return nil
        }

        var heads: [Head?] = (0..<headCount).map { spawn($0 < 2) }
        let maxItems = headCount <= 2 ? 340 : (headCount >= 6 ? 680 : 520)
        for _ in 0..<190 where items.count < maxItems {
            for h in 0..<heads.count {
                guard var hd = heads[h] else { continue }
                let wantStraight = r.nextUnit() < 0.68
                var opts: [Int] = []
                if wantStraight { opts.append(hd.dir) }
                var turns = (0..<6).filter { $0 != hd.dir && $0 != (hd.dir ^ 1) }
                for i in stride(from: turns.count - 1, through: 1, by: -1) { turns.swapAt(i, r.nextInt(i + 1)) }
                opts.append(contentsOf: turns)
                if !wantStraight { opts.append(hd.dir) }

                var moved = false
                for c in opts {
                    let (dx, dy, dz) = dirs[c]
                    let nx = hd.cx + dx, ny = hd.cy + dy, nz = hd.cz + dz
                    if nx >= 0 && nx < GX && ny >= 0 && ny < GY && nz >= 0 && nz < GZ && !occ.contains(key(nx, ny, nz)) {
                        let wp = world(hd.cx, hd.cy, hd.cz)
                        if hd.steps > 0 && c != hd.dir {
                            let isPot = teapots < 3 && r.nextUnit() < 0.032
                            if isPot { teapots += 1 }
                            items.append(PipeItem(kind: isPot ? .teapot : .ball, pos: wp, colorIdx: hd.colorIdx, rot: Float(r.nextUnit() * .pi * 2), model: M4.translate(wp.x, wp.y, wp.z)))
                        } else if hd.steps > 0 && c == hd.dir && r.nextUnit() < 0.22 {
                            let align = M4.alignY(Float(dx), Float(dy), Float(dz))
                            items.append(PipeItem(kind: .flange, pos: wp, colorIdx: hd.colorIdx, rot: 0, model: M4.translate(wp.x - Float(dx) * 0.07, wp.y - Float(dy) * 0.07, wp.z - Float(dz) * 0.07) * align))
                        }
                        let align = M4.alignY(Float(dx), Float(dy), Float(dz))
                        items.append(PipeItem(kind: .pipe, pos: wp, colorIdx: hd.colorIdx, rot: 0, model: M4.translate(wp.x, wp.y, wp.z) * align))
                        occ.insert(key(nx, ny, nz))
                        hd.cx = nx; hd.cy = ny; hd.cz = nz; hd.dir = c; hd.steps += 1
                        moved = true
                        break
                    }
                }
                if !moved || hd.steps > 54 {
                    let ep = world(hd.cx, hd.cy, hd.cz)
                    items.append(PipeItem(kind: .ball, pos: ep, colorIdx: hd.colorIdx, rot: 0, model: M4.translate(ep.x, ep.y, ep.z)))
                    heads[h] = spawn(false)
                } else {
                    heads[h] = hd
                }
            }
        }
        return items
    }

    private func renderPipes(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float, aspect: Float, density: StarDensity, palPipes: [SIMD3<Float>], options: SaverOptions) {
        let headCount = density == .low ? 2 : (density == .high ? 6 : 4)
        let growRate: Float = headCount <= 2 ? 36.0 : (headCount >= 6 ? 62.0 : 48.0)
        let holdSegs: Float = 48.0
        if headCount != pipeHeadCount {
            pipeHeadCount = headCount
            pipeItems = Self.generatePipes(seed: UInt64(0x3D91_9E57 &+ pipeSeedIdx &* 9173), headCount: headCount)
        }
        let period = Float(pipeItems.count) + holdSegs
        let cycle = Int((t * growRate) / max(1, period))
        if cycle != pipeSeedIdx {
            pipeSeedIdx = cycle
            pipeItems = Self.generatePipes(seed: UInt64(0x3D91_9E57 &+ cycle &* 9173), headCount: headCount)
        }
        let cursor = (t * growRate).truncatingRemainder(dividingBy: max(1, period))
        let visCount = min(pipeItems.count, 20 + Int(cursor))
        let tipFrac = max(0.08, min(1.0, cursor - floor(cursor)))

        let dist = max(10.2, 11.8 / max(0.75, min(1.25, aspect)))
        let camAngles: [Float] = [0.36, -0.38, 0.24, -0.28]
        let yaw = camAngles[cycle & 3]
        let eye = SIMD3<Float>(sin(yaw) * dist, 2.05, cos(yaw) * dist)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3<Float>(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(9, 14, 15, 0.24)
        u.light2Pos = SIMD4<Float>(-11, -4, 10, 0.98)
        u.fogParams = SIMD4<Float>(0, 0, 0, 0.042)

        let useCandy = (options.pipeSurface == .candy) || (options.pipeSurface == .auto && (cycle % 3) == 2)
        let jointMode = options.pipeJoint
        let jointScale: Float = jointMode == .ball ? 1.14 : (jointMode == .elbow ? 0.84 : 1.0)
        let lastPipeIdx = (visCount < pipeItems.count && pipeItems[visCount - 1].kind == .pipe) ? (visCount - 1) : -1
        for i in 0..<visCount {
            let it = pipeItems[i]
            let col = useCandy ? SIMD3<Float>(1, 1, 1) : palPipes[it.colorIdx % palPipes.count]
            let pipeTex: MTLTexture? = useCandy ? candyPipeTex : nil
            switch it.kind {
            case .pipe:
                let m = (i == lastPipeIdx) ? (it.model * M4.scale(1, tipFrac, 1)) : it.model
                drawMesh(enc, cylMesh, uniforms: &u, model: m, color: col, shininess: 96, spec: 0.98, ambient: 0.24, tex: pipeTex)
            case .flange:
                guard jointMode == .mixed else { continue }
                drawMesh(enc, flangeMesh, uniforms: &u, model: it.model, color: useCandy ? SIMD3(0.92, 0.78, 0.24) : col, shininess: 96, spec: 0.98, ambient: 0.24)
            case .ball:
                let m = jointScale == 1.0 ? it.model : M4.trs(it.pos.x, it.pos.y, it.pos.z, rx: 0, ry: 0, rz: 0, sx: jointScale, sy: jointScale, sz: jointScale)
                drawMesh(enc, sphereMesh, uniforms: &u, model: m, color: useCandy ? SIMD3(0.90, 0.18, 0.18) : col, shininess: 108, spec: 0.98, ambient: 0.24)
            case .teapot:
                if jointMode == .mixed {
                    let m = M4.trs(it.pos.x, it.pos.y, it.pos.z, rx: 0, ry: it.rot, rz: 0, sx: 0.95, sy: 0.95, sz: 0.95)
                    drawMesh(enc, teapotMesh, uniforms: &u, model: m, color: useCandy ? SIMD3(0.95, 0.80, 0.22) : col, shininess: 118, spec: 1.0, ambient: 0.28)
                } else {
                    let m = M4.trs(it.pos.x, it.pos.y, it.pos.z, rx: 0, ry: 0, rz: 0, sx: jointScale, sy: jointScale, sz: jointScale)
                    drawMesh(enc, sphereMesh, uniforms: &u, model: m, color: useCandy ? SIMD3(0.90, 0.18, 0.18) : col, shininess: 108, spec: 0.98, ambient: 0.24)
                }
            }
        }
    }

    // MARK: - 2. 3D Maze (ssmaze.scr — Full 3D Textured Walkthrough, Posters, Rat, Smiley & 180-Deg Flip Polyhedron)

    private func getMazeTextures(hiDef: Bool) -> MazeTexSet? {
        if hiDef, let t = mazeTexHD { return t }
        if !hiDef, let t = mazeTexRetro { return t }
        let sz = hiDef ? 256 : 64
        guard let brick = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            // Authentic ssmaze.scr: 4 tall brick courses, vivid crimson bricks, crisp bright-white mortar
            ctx.setFillColor(RetroHDMath.cgRGB255(230, 230, 226))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            var r = RetroRNG(seed: 199501)
            let rows = 4, cols = 2
            let bh = sf / CGFloat(rows), bw = sf / CGFloat(cols)
            let m = max(1, sf / 48)
            for row in 0..<rows {
                let off = (row % 2 == 1) ? bw * 0.5 : 0
                for col in -1...cols {
                    let v = r.nextUnit()
                    let x = round(CGFloat(col) * bw + off) + m
                    let y = round(CGFloat(row) * bh) + m
                    let ww = round(bw) - m * 2, hh = round(bh) - m * 2
                    ctx.setFillColor(RetroHDMath.cgRGB255(Int(182 + v * 36), Int(24 + v * 20), Int(16 + v * 14)))
                    ctx.fill(CGRect(x: x, y: y, width: ww, height: hh))
                    ctx.setFillColor(RetroHDMath.cgRGB255(255, 130, 96, 0.24))
                    ctx.fill(CGRect(x: x, y: y, width: ww, height: max(1, sf / 64)))
                    ctx.setFillColor(RetroHDMath.cgRGB255(110, 12, 6, 0.34))
                    ctx.fill(CGRect(x: x, y: y + hh - max(1, sf / 64), width: ww, height: max(1, sf / 64)))
                }
            }
        }),
        let floor = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            // Authentic ssmaze.scr bright golden-ochre wood planks
            ctx.setFillColor(RetroHDMath.cgRGB255(200, 150, 20))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            var r = RetroRNG(seed: 199502)
            let planks = 4, pw = sf / CGFloat(planks)
            for p in 0..<planks {
                let x0 = CGFloat(p) * pw
                let sh = (p % 2 == 0 ? 7 : -6) + Int((r.nextUnit() - 0.5) * 14)
                ctx.setFillColor(RetroHDMath.cgRGB255(204 + sh, 152 + sh * 8 / 10, 22 + sh * 4 / 10))
                ctx.fill(CGRect(x: x0, y: 0, width: ceil(pw), height: sf))
                let stepY = max(1, S / 64)
                for y in stride(from: 0, to: S, by: stepY) {
                    let gr = sin(Double(y) * 0.36 / Double(stepY) + Double(p) * 2.1)
                    ctx.setFillColor(gr > 0 ? RetroHDMath.cgRGB255(244, 202, 64, 0.28) : RetroHDMath.cgRGB255(148, 102, 8, 0.26))
                    ctx.fill(CGRect(x: x0 + max(1, sf / 64), y: CGFloat(y), width: max(1, pw - max(2, sf / 32)), height: CGFloat(stepY)))
                }
                ctx.setFillColor(RetroHDMath.cgRGB255(138, 92, 8, 0.85))
                ctx.fill(CGRect(x: x0, y: 0, width: max(1, sf / 64), height: sf))
                let jointY = CGFloat((p * 29 + 11) % 64) / 64.0 * sf
                ctx.fill(CGRect(x: x0, y: jointY, width: pw, height: max(1, sf / 64)))
            }
        }),
        let ceiling = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            // Authentic ssmaze.scr bright light-gray/off-white plaster acoustic tiles
            ctx.setFillColor(RetroHDMath.cgRGB255(226, 228, 232))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            var r = RetroRNG(seed: 199503)
            let dots = hiDef ? 640 : 180
            for _ in 0..<dots {
                let x = CGFloat(r.nextUnit()) * sf, y = CGFloat(r.nextUnit()) * sf
                let d = max(1, sf / 64)
                ctx.setFillColor(r.nextUnit() > 0.42 ? RetroHDMath.cgRGB255(120, 124, 130, 0.36) : RetroHDMath.cgRGB255(255, 255, 255, 0.62))
                ctx.fill(CGRect(x: x, y: y, width: d, height: d))
            }
            ctx.setStrokeColor(RetroHDMath.cgRGB255(146, 148, 154))
            ctx.setLineWidth(max(1.5, sf / 42))
            ctx.stroke(CGRect(x: 0, y: 0, width: sf, height: sf))
            ctx.move(to: CGPoint(x: sf * 0.5, y: 0)); ctx.addLine(to: CGPoint(x: sf * 0.5, y: sf))
            ctx.move(to: CGPoint(x: 0, y: sf * 0.5)); ctx.addLine(to: CGPoint(x: sf, y: sf * 0.5))
            ctx.strokePath()
        }),
        let poster = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setFillColor(RetroHDMath.cgRGB255(230, 230, 226))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            ctx.setFillColor(RetroHDMath.cgRGB255(196, 32, 20))
            for b in 0..<4 {
                ctx.fill(CGRect(x: 0, y: CGFloat(b) * sf * 0.25 + max(1, sf / 48), width: sf, height: sf * 0.25 - max(2, sf / 24)))
            }
            ctx.setFillColor(RetroHDMath.cgRGB255(22, 34, 88))
            ctx.fill(CGRect(x: sf * 0.14, y: sf * 0.14, width: sf * 0.72, height: sf * 0.72))
            ctx.setStrokeColor(RetroHDMath.cgRGB255(235, 210, 120))
            ctx.setLineWidth(max(2, sf * 0.04))
            ctx.stroke(CGRect(x: sf * 0.14, y: sf * 0.14, width: sf * 0.72, height: sf * 0.72))
            ctx.setFillColor(RetroHDMath.cgRGB255(104, 212, 255))
            ctx.fillEllipse(in: CGRect(x: sf * 0.28, y: sf * 0.30, width: sf * 0.44, height: sf * 0.40))
            ctx.setFillColor(RetroHDMath.cgRGB255(255, 255, 255))
            ctx.fill(CGRect(x: sf * 0.34, y: sf * 0.44, width: sf * 0.32, height: sf * 0.12))
        }),
        let startTex = Self.makeCanvasTexture(device: device, size: 128, draw: { ctx, S in
            let sf = CGFloat(S)
            // Classic Win95 ssmaze.scr floating "Start" button with 4-pane color Windows flag
            ctx.setFillColor(RetroHDMath.cgRGB255(194, 194, 194))
            ctx.fill(CGRect(x: sf * 0.06, y: sf * 0.28, width: sf * 0.88, height: sf * 0.44))
            ctx.setFillColor(RetroHDMath.cgRGB255(255, 255, 255))
            ctx.fill(CGRect(x: sf * 0.06, y: sf * 0.28, width: sf * 0.88, height: 4))
            ctx.fill(CGRect(x: sf * 0.06, y: sf * 0.28, width: 4, height: sf * 0.44))
            ctx.setFillColor(RetroHDMath.cgRGB255(58, 58, 58))
            ctx.fill(CGRect(x: sf * 0.06, y: sf * 0.72 - 4, width: sf * 0.88, height: 4))
            ctx.fill(CGRect(x: sf * 0.94 - 4, y: sf * 0.28, width: 4, height: sf * 0.44))
            // 4-pane Windows 95 flag
            ctx.setFillColor(RetroHDMath.cgRGB255(8, 8, 8))
            ctx.fill(CGRect(x: sf * 0.13, y: sf * 0.36, width: sf * 0.22, height: sf * 0.28))
            ctx.setFillColor(RetroHDMath.cgRGB255(232, 34, 20))
            ctx.fill(CGRect(x: sf * 0.15, y: sf * 0.38, width: sf * 0.08, height: sf * 0.11))
            ctx.setFillColor(RetroHDMath.cgRGB255(34, 184, 40))
            ctx.fill(CGRect(x: sf * 0.25, y: sf * 0.38, width: sf * 0.08, height: sf * 0.11))
            ctx.setFillColor(RetroHDMath.cgRGB255(24, 100, 240))
            ctx.fill(CGRect(x: sf * 0.15, y: sf * 0.51, width: sf * 0.08, height: sf * 0.11))
            ctx.setFillColor(RetroHDMath.cgRGB255(244, 204, 20))
            ctx.fill(CGRect(x: sf * 0.25, y: sf * 0.51, width: sf * 0.08, height: sf * 0.11))
            // Bold dark "START" glyph bar strokes on right
            ctx.setFillColor(RetroHDMath.cgRGB255(12, 12, 12))
            ctx.fill(CGRect(x: sf * 0.42, y: sf * 0.42, width: sf * 0.42, height: sf * 0.06))
            ctx.fill(CGRect(x: sf * 0.42, y: sf * 0.52, width: sf * 0.34, height: sf * 0.06))
        }),
        let smileyTex = Self.makeCanvasTexture(device: device, size: 128, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setFillColor(RetroHDMath.cgRGB255(255, 224, 34))
            ctx.fillEllipse(in: CGRect(x: sf * 0.10, y: sf * 0.10, width: sf * 0.80, height: sf * 0.80))
            ctx.setStrokeColor(RetroHDMath.cgRGB255(40, 28, 8)); ctx.setLineWidth(5)
            ctx.strokeEllipse(in: CGRect(x: sf * 0.10, y: sf * 0.10, width: sf * 0.80, height: sf * 0.80))
            ctx.setFillColor(RetroHDMath.cgRGB255(24, 20, 14))
            ctx.fillEllipse(in: CGRect(x: sf * 0.32, y: sf * 0.32, width: sf * 0.10, height: sf * 0.14))
            ctx.fillEllipse(in: CGRect(x: sf * 0.58, y: sf * 0.32, width: sf * 0.10, height: sf * 0.14))
            ctx.beginPath()
            ctx.addArc(center: CGPoint(x: sf * 0.5, y: sf * 0.52), radius: sf * 0.22, startAngle: 0.25, endAngle: .pi - 0.25, clockwise: false)
            ctx.strokePath()
        }),
        let ratTex = Self.makeCanvasTexture(device: device, size: 128, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setStrokeColor(RetroHDMath.cgRGB255(214, 152, 162)); ctx.setLineWidth(5)
            ctx.move(to: CGPoint(x: sf * 0.10, y: sf * 0.68))
            ctx.addQuadCurve(to: CGPoint(x: sf * 0.34, y: sf * 0.64), control: CGPoint(x: sf * 0.18, y: sf * 0.44))
            ctx.strokePath()
            ctx.setFillColor(RetroHDMath.cgRGB255(152, 154, 162))
            ctx.fillEllipse(in: CGRect(x: sf * 0.26, y: sf * 0.46, width: sf * 0.52, height: sf * 0.32))
            ctx.fillEllipse(in: CGRect(x: sf * 0.64, y: sf * 0.50, width: sf * 0.24, height: sf * 0.20))
            ctx.setFillColor(RetroHDMath.cgRGB255(216, 148, 160))
            ctx.fillEllipse(in: CGRect(x: sf * 0.64, y: sf * 0.40, width: sf * 0.12, height: sf * 0.14))
            ctx.setFillColor(RetroHDMath.cgRGB255(18, 18, 22))
            ctx.fillEllipse(in: CGRect(x: sf * 0.78, y: sf * 0.55, width: sf * 0.05, height: sf * 0.05))
        }),
        // Theme 1: Win95 Marble Temple (veined white-blue marble walls, dark emerald tile floor, ivory coffered ceiling)
        let marbleWall = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setFillColor(RetroHDMath.cgRGB255(228, 232, 238))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            for i in 0..<18 {
                let y0 = CGFloat(i) / 18.0 * sf
                ctx.setStrokeColor(RetroHDMath.cgRGB255(138, 152, 174, 0.42))
                ctx.setLineWidth(max(1, sf / 64))
                ctx.move(to: CGPoint(x: 0, y: y0))
                ctx.addCurve(to: CGPoint(x: sf, y: (y0 + sf * 0.28).truncatingRemainder(dividingBy: sf)),
                             control1: CGPoint(x: sf * 0.35, y: y0 + sin(Double(i)) * sf * 0.14),
                             control2: CGPoint(x: sf * 0.70, y: y0 - cos(Double(i)) * sf * 0.14))
                ctx.strokePath()
            }
            ctx.setStrokeColor(RetroHDMath.cgRGB255(168, 174, 184))
            ctx.setLineWidth(max(1, sf / 48))
            ctx.stroke(CGRect(x: 0, y: 0, width: sf, height: sf * 0.5))
            ctx.stroke(CGRect(x: 0, y: sf * 0.5, width: sf, height: sf * 0.5))
        }),
        let marbleFloor = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S), n = 4, cell = sf / CGFloat(n)
            for r in 0..<n {
                for c in 0..<n {
                    ctx.setFillColor(((r + c) & 1) == 0 ? RetroHDMath.cgRGB255(28, 86, 74) : RetroHDMath.cgRGB255(214, 212, 198))
                    ctx.fill(CGRect(x: CGFloat(c) * cell, y: CGFloat(r) * cell, width: cell, height: cell))
                }
            }
        }),
        let marbleCeil = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setFillColor(RetroHDMath.cgRGB255(216, 208, 188))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            ctx.setStrokeColor(RetroHDMath.cgRGB255(156, 142, 114))
            ctx.setLineWidth(max(2, sf / 24))
            ctx.stroke(CGRect(x: sf * 0.08, y: sf * 0.08, width: sf * 0.84, height: sf * 0.84))
        }),
        // Theme 2: Win95 Psychedelic Swirl (classic rainbow procedural fractal look)
        let psychWall = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let step = max(1, S / 32)
            for y in stride(from: 0, to: S, by: step) {
                for x in stride(from: 0, to: S, by: step) {
                    let fx = Double(x) / Double(S) * .pi * 2
                    let fy = Double(y) / Double(S) * .pi * 2
                    let v = sin(fx * 2 + cos(fy * 2)) + cos(fy * 3 - sin(fx))
                    ctx.setFillColor(RetroHDMath.cgHSLA(v * 95 + 210, 0.88, 0.48))
                    ctx.fill(CGRect(x: x, y: y, width: step, height: step))
                }
            }
        }),
        let psychFloor = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S), n = 8, cell = sf / CGFloat(n)
            for r in 0..<n {
                for c in 0..<n {
                    ctx.setFillColor(((r + c) & 1) == 0 ? RetroHDMath.cgRGB255(68, 22, 122) : RetroHDMath.cgRGB255(18, 142, 168))
                    ctx.fill(CGRect(x: CGFloat(c) * cell, y: CGFloat(r) * cell, width: cell, height: cell))
                }
            }
        }),
        let psychCeil = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setFillColor(RetroHDMath.cgRGB255(18, 12, 42))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            for k in 0..<6 {
                let rad = sf * (0.46 - CGFloat(k) * 0.07)
                ctx.setStrokeColor(RetroHDMath.cgHSLA(Double(k) * 58 + 180, 0.9, 0.6))
                ctx.setLineWidth(max(1.5, sf / 42))
                ctx.strokeEllipse(in: CGRect(x: sf * 0.5 - rad, y: sf * 0.5 - rad, width: rad * 2, height: rad * 2))
            }
        }),
        // Theme 3: Stone Dungeon (medieval granite blocks, slate flagstone floor, timber beam ceiling)
        let stoneWall = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setFillColor(RetroHDMath.cgRGB255(44, 48, 54))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            var r = RetroRNG(seed: 199509)
            let rows = 5, cols = 3, bh = sf / CGFloat(rows), bw = sf / CGFloat(cols)
            for row in 0..<rows {
                let off = (row % 2 == 1) ? bw * 0.5 : 0
                for col in -1...cols {
                    let g = Int(98 + r.nextUnit() * 44)
                    ctx.setFillColor(RetroHDMath.cgRGB255(g, g + 3, g + 8))
                    ctx.fill(CGRect(x: CGFloat(col) * bw + off + 2, y: CGFloat(row) * bh + 2, width: bw - 4, height: bh - 4))
                }
            }
        }),
        let stoneFloor = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setFillColor(RetroHDMath.cgRGB255(36, 40, 44))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            var r = RetroRNG(seed: 199510)
            let n = 4, cell = sf / CGFloat(n)
            for row in 0..<n {
                for col in 0..<n {
                    let g = Int(66 + r.nextUnit() * 30)
                    ctx.setFillColor(RetroHDMath.cgRGB255(g, g + 4, g + 2))
                    ctx.fill(CGRect(x: CGFloat(col) * cell + 2, y: CGFloat(row) * cell + 2, width: cell - 4, height: cell - 4))
                }
            }
        }),
        let stoneCeil = Self.makeCanvasTexture(device: device, size: sz, draw: { ctx, S in
            let sf = CGFloat(S)
            ctx.setFillColor(RetroHDMath.cgRGB255(78, 54, 34))
            ctx.fill(CGRect(x: 0, y: 0, width: sf, height: sf))
            ctx.setFillColor(RetroHDMath.cgRGB255(52, 34, 20))
            for b in 0..<4 { ctx.fill(CGRect(x: 0, y: CGFloat(b) * sf * 0.25, width: sf, height: sf * 0.08)) }
        }) else { return nil }

        let set = MazeTexSet(
            walls: [brick, marbleWall, psychWall, stoneWall],
            floors: [floor, marbleFloor, psychFloor, stoneFloor],
            ceilings: [ceiling, marbleCeil, psychCeil, stoneCeil],
            poster: poster, startTex: startTex, smileyTex: smileyTex, ratTex: ratTex
        )
        if hiDef { mazeTexHD = set } else { mazeTexRetro = set }
        return set
    }

    private static func buildMazeWorld(_ device: MTLDevice) -> MazeWorld {
        let N = 11
        var grid = Array(repeating: Array(repeating: true, count: N), count: N)
        var r = RetroRNG(seed: 0x1995_3D4A)
        func carve(_ x: Int, _ y: Int) {
            grid[y][x] = false
            var dirs = [(2, 0), (-2, 0), (0, 2), (0, -2)]
            for i in stride(from: dirs.count - 1, through: 1, by: -1) { dirs.swapAt(i, r.nextInt(i + 1)) }
            for (dx, dy) in dirs {
                let nx = x + dx, ny = y + dy
                if nx > 0 && ny > 0 && nx < N - 1 && ny < N - 1 && grid[ny][nx] {
                    grid[y + dy / 2][x + dx / 2] = false
                    carve(nx, ny)
                }
            }
        }
        carve(1, 1)
        grid[3][4] = false; grid[7][6] = false; grid[5][2] = false

        var wV: [GLVertex] = [], wI: [UInt16] = []
        var pV: [GLVertex] = [], pI: [UInt16] = []
        var fV: [GLVertex] = [], fI: [UInt16] = []
        var cV: [GLVertex] = [], cI: [UInt16] = []

        func pushQuad(_ verts: inout [GLVertex], _ idx: inout [UInt16], _ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ d: SIMD3<Float>, _ n: SIMD3<Float>) {
            let base = UInt16(verts.count)
            verts.append(GLVertex(px: a.x, py: a.y, pz: a.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 1, r: 1, g: 1, b: 1))
            verts.append(GLVertex(px: b.x, py: b.y, pz: b.z, nx: n.x, ny: n.y, nz: n.z, u: 1, v: 1, r: 1, g: 1, b: 1))
            verts.append(GLVertex(px: c.x, py: c.y, pz: c.z, nx: n.x, ny: n.y, nz: n.z, u: 1, v: 0, r: 1, g: 1, b: 1))
            verts.append(GLVertex(px: d.x, py: d.y, pz: d.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: 1, g: 1, b: 1))
            idx.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
        }

        var wallCount = 0
        for z in 0..<N {
            for x in 0..<N where !grid[z][x] {
                let fx = Float(x), fz = Float(z)
                pushQuad(&fV, &fI, SIMD3(fx, 0, fz), SIMD3(fx + 1, 0, fz), SIMD3(fx + 1, 0, fz + 1), SIMD3(fx, 0, fz + 1), SIMD3(0, 1, 0))
                pushQuad(&cV, &cI, SIMD3(fx, 1, fz + 1), SIMD3(fx + 1, 1, fz + 1), SIMD3(fx + 1, 1, fz), SIMD3(fx, 1, fz), SIMD3(0, -1, 0))
                let sides: [(Int, Int, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)] = [
                    (0, -1, SIMD3(fx, 0, fz), SIMD3(fx + 1, 0, fz), SIMD3(fx + 1, 1, fz), SIMD3(fx, 1, fz), SIMD3(0, 0, 1)),
                    (0,  1, SIMD3(fx + 1, 0, fz + 1), SIMD3(fx, 0, fz + 1), SIMD3(fx, 1, fz + 1), SIMD3(fx + 1, 1, fz + 1), SIMD3(0, 0, -1)),
                    (-1, 0, SIMD3(fx, 0, fz + 1), SIMD3(fx, 0, fz), SIMD3(fx, 1, fz), SIMD3(fx, 1, fz + 1), SIMD3(1, 0, 0)),
                    ( 1, 0, SIMD3(fx + 1, 0, fz), SIMD3(fx + 1, 0, fz + 1), SIMD3(fx + 1, 1, fz + 1), SIMD3(fx + 1, 1, fz), SIMD3(-1, 0, 0))
                ]
                for (dx, dz, a, b, c, d, n) in sides {
                    let nx = x + dx, nz = z + dz
                    if nx < 0 || nz < 0 || nx >= N || nz >= N || grid[nz][nx] {
                        wallCount += 1
                        if wallCount % 11 == 3 {
                            pushQuad(&pV, &pI, a, b, c, d, n)
                        } else {
                            pushQuad(&wV, &wI, a, b, c, d, n)
                        }
                    }
                }
            }
        }

        // Autonomous right-hand-rule tour + ceiling inverter markers + rat corridors + Smiley exit
        let dirs = [(1, 0), (0, 1), (-1, 0), (0, -1)]
        var tx = 1, tz = 1, td = 0
        var curAng: Float = 0, totalDur: Float = 0, inverted = false
        var actions: [MazeAction] = []
        var visited: [(Int, Int)] = [(1, 1)]
        var markers: [(x: Float, z: Float, idx: Int)] = []
        var flipSet = Set<String>()

        // Pre-walk to locate markers & smiley cell
        var sx = 1, sz = 1, sd = 0
        for step in 0..<85 {
            var chosen = (sd + 2) % 4
            for cand in [(sd + 1) % 4, sd, (sd + 3) % 4, (sd + 2) % 4] {
                let nx = sx + dirs[cand].0, nz = sz + dirs[cand].1
                if nx >= 0 && nz >= 0 && nx < N && nz < N && !grid[nz][nx] { chosen = cand; break }
            }
            sd = chosen; sx += dirs[sd].0; sz += dirs[sd].1
            visited.append((sx, sz))
            if (step == 20 || step == 52) && !flipSet.contains("\(sx),\(sz)") {
                flipSet.insert("\(sx),\(sz)")
                markers.append((Float(sx) + 0.5, Float(sz) + 0.5, markers.count))
            }
        }
        let smileyCell = visited[min(visited.count - 1, 68)]

        func addAct(_ isMove: Bool, _ x0: Float, _ z0: Float, _ x1: Float, _ z1: Float, _ a0: Float, _ a1: Float, _ r0: Float, _ r1: Float, _ dur: Float) {
            actions.append(MazeAction(isMove: isMove, x0: x0, z0: z0, x1: x1, z1: z1, a0: a0, a1: a1, roll0: r0, roll1: r1, t0: totalDur, t1: totalDur + dur, dur: dur))
            totalDur += dur
        }

        for step in 0..<85 {
            var nextD = (td + 2) % 4
            for cand in [(td + 1) % 4, td, (td + 3) % 4, (td + 2) % 4] {
                let nx = tx + dirs[cand].0, nz = tz + dirs[cand].1
                if nx >= 0 && nz >= 0 && nx < N && nz < N && !grid[nz][nx] { nextD = cand; break }
            }
            if nextD != td {
                let diff = (nextD - td + 4) % 4
                let dAng: Float = diff == 1 ? .pi * 0.5 : (diff == 3 ? -.pi * 0.5 : .pi)
                let roll: Float = inverted ? .pi : 0
                addAct(false, Float(tx) + 0.5, Float(tz) + 0.5, Float(tx) + 0.5, Float(tz) + 0.5, curAng, curAng + dAng, roll, roll, abs(dAng) > 2 ? 0.65 : 0.36)
                curAng += dAng; td = nextD
            }
            let nx = tx + dirs[td].0, nz = tz + dirs[td].1
            let roll: Float = inverted ? .pi : 0
            addAct(true, Float(tx) + 0.5, Float(tz) + 0.5, Float(nx) + 0.5, Float(nz) + 0.5, curAng, curAng, roll, roll, 0.44)
            tx = nx; tz = nz

            if step >= 30 && tx == smileyCell.0 && tz == smileyCell.1 {
                addAct(false, Float(tx) + 0.5, Float(tz) + 0.5, Float(tx) + 0.5, Float(tz) + 0.5, curAng, curAng + .pi * 2, roll, 0, 1.05)
                inverted = false
                break
            }
            if flipSet.contains("\(tx),\(tz)") {
                let nextInv = !inverted
                addAct(false, Float(tx) + 0.5, Float(tz) + 0.5, Float(tx) + 0.5, Float(tz) + 0.5, curAng, curAng, inverted ? .pi : 0, nextInv ? .pi : 0, 0.55)
                inverted = nextInv
            }
        }
        if inverted {
            addAct(false, Float(tx) + 0.5, Float(tz) + 0.5, Float(tx) + 0.5, Float(tz) + 0.5, curAng, curAng, .pi, 0, 0.55)
        }
        let ratPaths = [Array(visited[min(16, visited.count - 1)..<min(28, visited.count)]), Array(visited[min(44, visited.count - 1)..<min(58, visited.count)])].filter { $0.count > 3 }

        return MazeWorld(
            grid: grid,
            walls: makeMesh(device, verts: wV, indices: wI),
            posters: pI.isEmpty ? nil : makeMesh(device, verts: pV, indices: pI),
            floor: makeMesh(device, verts: fV, indices: fI),
            ceiling: makeMesh(device, verts: cV, indices: cI),
            actions: actions,
            totalDur: max(1, totalDur),
            markers: markers,
            startBanner: (1.6, 1.5),
            smiley: (Float(smileyCell.0) + 0.5, Float(smileyCell.1) + 0.5),
            ratPaths: ratPaths
        )
    }

    private func renderMaze(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float, aspect: Float, hiDef: Bool, options: SaverOptions) {
        guard let texSet = getMazeTextures(hiDef: hiDef) else { return }
        let mz = mazeWorld
        let localT = (t * 2.15).truncatingRemainder(dividingBy: mz.totalDur)
        var lo = 0, hi = mz.actions.count - 1
        while lo < hi {
            let mid = (lo + hi) >> 1
            if mz.actions[mid].t1 <= localT { lo = mid + 1 } else { hi = mid }
        }
        let act = mz.actions[lo]
        let f = max(0, min(1, (localT - act.t0) / max(1e-4, act.dur)))
        let ease = f * f * (3 - 2 * f)
        let cx = act.isMove ? (act.x0 + (act.x1 - act.x0) * f) : act.x0
        let cz = act.isMove ? (act.z0 + (act.z1 - act.z0) * f) : act.z0
        let ang = act.isMove ? act.a0 : (act.a0 + (act.a1 - act.a0) * ease)
        let roll = act.isMove ? act.roll0 : (act.roll0 + (act.roll1 - act.roll0) * ease)

        let eye = SIMD3<Float>(cx, 0.50, cz)
        let target = SIMD3<Float>(cx + cos(ang), 0.50, cz + sin(ang))
        let up = SIMD3<Float>(sin(roll) * -sin(ang), cos(roll), sin(roll) * cos(ang))
        u.view = M4.lookAt(eye: eye, center: target, up: up)
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(cx, 0.90, cz, hiDef ? 0.54 : 1.0)
        u.light2Pos = SIMD4<Float>(cx + cos(ang) * 2.4, 0.85, cz + sin(ang) * 2.4, 0.14)
        u.fogParams = hiDef ? SIMD4<Float>(0.07, 0.05, 0.04, 0.092) : SIMD4<Float>(0, 0, 0, 0)

        let unlit = !hiDef
        let themeIdx = options.mazeTheme.fixedIndex ?? (Int(floor((t * 2.15) / max(1, mz.totalDur))) & 3)
        drawMesh(enc, mz.walls, uniforms: &u, model: M4.identity, color: SIMD3(1, 1, 1), shininess: 18, spec: 0.10, ambient: 0.54, tex: texSet.walls[themeIdx], unlitTex: unlit)
        if let posters = mz.posters {
            drawMesh(enc, posters, uniforms: &u, model: M4.identity, color: SIMD3(1, 1, 1), shininess: 36, spec: 0.25, ambient: 0.56, tex: texSet.poster, unlitTex: unlit)
        }
        drawMesh(enc, mz.floor, uniforms: &u, model: M4.identity, color: SIMD3(1, 1, 1), shininess: 32, spec: 0.20, ambient: 0.56, tex: texSet.floors[themeIdx], unlitTex: unlit)
        drawMesh(enc, mz.ceiling, uniforms: &u, model: M4.identity, color: SIMD3(1, 1, 1), shininess: 12, spec: 0.08, ambient: 0.64, tex: texSet.ceilings[themeIdx], unlitTex: unlit)

        let billYaw = -ang - .pi * 0.5
        func drawBill(_ bx: Float, _ by: Float, _ bz: Float, _ sx: Float, _ sy: Float, _ tex: MTLTexture, keepUpright: Bool) {
            if hypot(bx - cx, bz - cz) < 0.28 { return }
            let m = M4.trs(bx, by, bz, rx: 0, ry: billYaw, rz: keepUpright ? 0 : -roll, sx: sx, sy: sy, sz: 1)
            drawMesh(enc, spriteQuadMesh, uniforms: &u, model: m, color: SIMD3(1, 1, 1), tex: tex, unlitTex: true)
        }
        drawBill(mz.startBanner.x, 0.50, mz.startBanner.z, 0.64, 0.56, texSet.startTex, keepUpright: false)
        drawBill(mz.smiley.x, 0.50 + sin(t * 4.5) * 0.03, mz.smiley.z, 0.52, 0.52, texSet.smileyTex, keepUpright: false)

        for (rIdx, path) in mz.ratPaths.enumerated() {
            let span = Float(path.count * 2 - 2)
            let rp = (t * 3.2 + Float(rIdx) * 5.5).truncatingRemainder(dividingBy: max(1, span))
            let fwd = rp < Float(path.count - 1)
            let ping = fwd ? rp : (span - rp)
            let i0 = Int(ping), rf = ping - Float(i0)
            let c0 = path[i0], c1 = path[min(path.count - 1, i0 + 1)]
            let rx = Float(c0.0) + Float(c1.0 - c0.0) * rf + 0.5
            let rz = Float(c0.1) + Float(c1.1 - c0.1) * rf + 0.5
            let dirSign: Float = fwd ? 1 : -1
            let sxDir = (Float(c1.0 - c0.0) * -sin(ang) + Float(c1.1 - c0.1) * cos(ang)) * dirSign
            drawBill(rx, 0.18, rz, (sxDir < 0 ? -1 : 1) * 0.42, 0.36, texSet.ratTex, keepUpright: true)
        }
        for mk in mz.markers {
            if hypot(mk.x - cx, mk.z - cz) < 0.25 { continue }
            let m = M4.trs(mk.x, 0.50, mk.z, rx: t * 2.4 + Float(mk.idx), ry: t * 3.6 + Float(mk.idx), rz: 0)
            drawMesh(enc, icosaMesh, uniforms: &u, model: m, color: hiDef ? SIMD3(0.82, 0.88, 0.96) : SIMD3(0.72, 0.75, 0.80), shininess: hiDef ? 128 : 64, spec: hiDef ? 1.0 : 0.75, ambient: 0.34, chrome: hiDef)
        }
        if options.mazeOverlay {
            renderMazeOverlay(enc, &u, mz: mz, cx: cx, cz: cz, ang: ang, aspect: aspect)
        }
    }

    private func renderMazeOverlay(
        _ enc: MTLRenderCommandEncoder,
        _ u: inout GLUniforms,
        mz: MazeWorld,
        cx: Float,
        cz: Float,
        ang: Float,
        aspect: Float
    ) {
        let N = mz.grid.count
        guard N > 0 else { return }
        let nf = Float(N)
        let mapH: Float = 0.52
        let mapW: Float = mapH / max(0.6, aspect)
        let x0: Float = 0.94 - mapW, y0: Float = -0.92
        let cw = mapW / nf, ch = mapH / nf

        dynVerts.removeAll(keepingCapacity: true)
        dynIdx.removeAll(keepingCapacity: true)

        func addRect(_ rx: Float, _ ry: Float, _ rw: Float, _ rh: Float, _ r: Float, _ g: Float, _ b: Float) {
            let base = UInt16(dynVerts.count)
            dynVerts.append(GLVertex(px: rx, py: ry, pz: 0, nx: 0, ny: 0, nz: 1, u: 0, v: 0, r: r, g: g, b: b))
            dynVerts.append(GLVertex(px: rx + rw, py: ry, pz: 0, nx: 0, ny: 0, nz: 1, u: 1, v: 0, r: r, g: g, b: b))
            dynVerts.append(GLVertex(px: rx + rw, py: ry + rh, pz: 0, nx: 0, ny: 0, nz: 1, u: 1, v: 1, r: r, g: g, b: b))
            dynVerts.append(GLVertex(px: rx, py: ry + rh, pz: 0, nx: 0, ny: 0, nz: 1, u: 0, v: 1, r: r, g: g, b: b))
            dynIdx.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
        }

        addRect(x0 - 0.012, y0 - 0.012, mapW + 0.024, mapH + 0.024, 0.04, 0.07, 0.14)
        for z in 0..<N {
            for x in 0..<N where mz.grid[z][x] {
                addRect(x0 + Float(x) * cw, y0 + Float(N - 1 - z) * ch, cw * 0.96, ch * 0.96, 0.68, 0.72, 0.80)
            }
        }
        addRect(x0 + (mz.startBanner.x - 0.30) * cw, y0 + (nf - mz.startBanner.z - 0.30) * ch, cw * 0.60, ch * 0.60, 0.18, 0.92, 0.28)
        addRect(x0 + (mz.smiley.x - 0.34) * cw, y0 + (nf - mz.smiley.z - 0.34) * ch, cw * 0.68, ch * 0.68, 1.0, 0.86, 0.12)
        for mk in mz.markers {
            addRect(x0 + (mk.x - 0.26) * cw, y0 + (nf - mk.z - 0.26) * ch, cw * 0.52, ch * 0.52, 0.24, 0.86, 1.0)
        }

        let px = x0 + cx * cw, py = y0 + (nf - cz) * ch
        let dx = cos(ang), dy = -sin(ang), rx = -dy, ry = dx
        let base = UInt16(dynVerts.count)
        dynVerts.append(GLVertex(px: px + dx * cw * 0.58, py: py + dy * ch * 0.58, pz: 0, nx: 0, ny: 0, nz: 1, u: 0, v: 0, r: 1.0, g: 0.24, b: 0.18))
        dynVerts.append(GLVertex(px: px - dx * cw * 0.36 + rx * cw * 0.34, py: py - dy * ch * 0.36 + ry * ch * 0.34, pz: 0, nx: 0, ny: 0, nz: 1, u: 0, v: 0, r: 1.0, g: 0.24, b: 0.18))
        dynVerts.append(GLVertex(px: px - dx * cw * 0.36 - rx * cw * 0.34, py: py - dy * ch * 0.36 - ry * ch * 0.34, pz: 0, nx: 0, ny: 0, nz: 1, u: 0, v: 0, r: 1.0, g: 0.24, b: 0.18))
        dynIdx.append(contentsOf: [base, base + 1, base + 2])

        let vc = min(dynVerts.count, maxDynVerts), ic = min(dynIdx.count, maxDynIdx)
        guard vc > 0, ic > 0 else { return }
        dynVerts.withUnsafeBytes { if let src = $0.baseAddress { memcpy(dynVertBuf.contents(), src, vc * MemoryLayout<GLVertex>.stride) } }
        dynIdx.withUnsafeBytes { if let src = $0.baseAddress { memcpy(dynIdxBuf.contents(), src, ic * MemoryLayout<UInt16>.stride) } }

        let savedProj = u.proj, savedView = u.view, savedFog = u.fogParams
        u.proj = M4.identity; u.view = M4.identity; u.model = M4.identity
        u.fogParams = SIMD4<Float>(0, 0, 0, 0)
        u.colorAlpha = SIMD4<Float>(1, 1, 1, 0.78)
        u.material = SIMD4<Float>(1, 1, 0, 1) // vertColor=1, useTex=0, unlitTex=1
        u.glMode.x = 0
        enc.setDepthStencilState(blitDepthState)
        enc.setVertexBuffer(dynVertBuf, offset: 0, index: 0)
        enc.setVertexBytes(&u, length: MemoryLayout<GLUniforms>.stride, index: 1)
        enc.setFragmentBytes(&u, length: MemoryLayout<GLUniforms>.stride, index: 1)
        enc.setFragmentTexture(whiteTex, index: 0)
        enc.drawIndexedPrimitives(type: .triangle, indexCount: ic, indexType: .uint16, indexBuffer: dynIdxBuf, indexBufferOffset: 0)
        enc.setDepthStencilState(depthState)
        u.proj = savedProj; u.view = savedView; u.fogParams = savedFog
    }

    // MARK: - 3. 3D FlowerBox (ssflwbox.scr — All 5 Official Morphing Solids)

    private func renderFlowerBox(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float, aspect: Float, density: StarDensity) {
        let camZ: Float = 6.4
        let eye = SIMD3<Float>(0, 0, camZ)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3<Float>(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 9, 0.24)
        u.light2Pos = SIMD4<Float>(-7, -5, 5, 0.85)

        let halfH = tan(Float(0.76 * 0.5)) * camZ
        let halfW = halfH * aspect
        let bx = (Self.tri(t * 0.48) * 2 - 1) * max(0.15, halfW - 1.45)
        let by = (Self.tri(t * 0.37 + 0.31) * 2 - 1) * max(0.15, halfH - 1.45)

        let m = 1.25 * sin(t * 1.85)
        let shapeIdx = Int(t / 12.0) % 5
        let N = density == .low ? 8 : (density == .high ? 18 : 14)
        let strideN = N + 1
        let axes: [(SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)] = [
            (SIMD3(1,0,0), SIMD3(0,1,0), SIMD3(0,0,1), SIMD3(0.95,0.18,0.18)),
            (SIMD3(-1,0,0), SIMD3(0,1,0), SIMD3(0,0,-1), SIMD3(0.16,0.86,0.28)),
            (SIMD3(0,0,-1), SIMD3(0,1,0), SIMD3(1,0,0), SIMD3(0.20,0.48,0.98)),
            (SIMD3(0,0,1), SIMD3(0,1,0), SIMD3(-1,0,0), SIMD3(0.98,0.86,0.16)),
            (SIMD3(1,0,0), SIMD3(0,0,-1), SIMD3(0,1,0), SIMD3(0.92,0.24,0.88)),
            (SIMD3(1,0,0), SIMD3(0,0,1), SIMD3(0,-1,0), SIMD3(0.16,0.88,0.94))
        ]

        dynVerts.removeAll(keepingCapacity: true)
        dynIdx.removeAll(keepingCapacity: true)

        for (au, av, an, col) in axes {
            let fBase = dynVerts.count
            var pts = [SIMD3<Float>](repeating: .zero, count: strideN * strideN)
            for i in 0...N {
                let fu = -1.0 + 2.0 * Float(i) / Float(N)
                for j in 0...N {
                    let fv = -1.0 + 2.0 * Float(j) / Float(N)
                    let base = au * fu + av * fv + an
                    let r = max(0.01, simd_length(base))
                    let p: SIMD3<Float>
                    if shapeIdx == 0 {
                        let bell = cos(fu * .pi * 0.5) * cos(fv * .pi * 0.5)
                        let k = 0.82 * (1.0 + m * (bell * 1.28 - (fu * fu + fv * fv) * 0.22) / r)
                        p = base * k
                    } else if shapeIdx == 1 {
                        let pyr = (1 - abs(fu)) * (1 - abs(fv))
                        let k = 0.78 * (0.85 + 0.45 * pyr + m * (pyr * 1.45 - 0.32)) / pow(r, 0.35)
                        p = base * k
                    } else if shapeIdx == 2 {
                        let radXZ = max(0.01, hypot(base.x, base.z))
                        let bulge = 1.0 + cos(base.y * .pi * 0.5) * m * 0.48 + sin(atan2(base.z, base.x) * 6.0) * 0.26 * m
                        p = SIMD3((base.x / radXZ) * (0.86 + (radXZ - 1) * 0.15) * bulge, base.y * (0.98 - m * 0.16), (base.z / radXZ) * (0.86 + (radXZ - 1) * 0.15) * bulge)
                    } else if shapeIdx == 3 {
                        let tw = atan2(base.z, base.x) + base.y * 1.8 * m
                        let rad = 0.78 + 0.32 * cos(base.y * .pi * 1.5 + m * 2.0)
                        p = SIMD3(cos(tw) * rad * (0.72 + abs(fu) * 0.28), base.y * 1.05, sin(tw) * rad * (0.72 + abs(fv) * 0.28))
                    } else {
                        let tet = max(max(abs(base.x + base.y + base.z), abs(base.x - base.y - base.z)), max(abs(-base.x + base.y - base.z), abs(-base.x - base.y + base.z)))
                        let k = (1.15 / max(0.55, tet)) * (1.0 + m * 0.42 * cos(fu * .pi) * cos(fv * .pi)) * 0.92
                        p = base * k
                    }
                    pts[i * strideN + j] = p
                }
            }
            for i in 0...N {
                let i0 = max(0, i - 1), i1 = min(N, i + 1)
                for j in 0...N {
                    let j0 = max(0, j - 1), j1 = min(N, j + 1)
                    let p = pts[i * strideN + j]
                    let n = simd_normalize(simd_cross(pts[i1 * strideN + j] - pts[i0 * strideN + j], pts[i * strideN + j1] - pts[i * strideN + j0]))
                    let safeN = (n.x.isFinite && n.y.isFinite && n.z.isFinite) ? n : an
                    dynVerts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: safeN.x, ny: safeN.y, nz: safeN.z, u: 0, v: 0, r: col.x, g: col.y, b: col.z))
                }
            }
            for i in 0..<N {
                for j in 0..<N {
                    let a = UInt16(fBase + i * strideN + j), b = a + UInt16(strideN)
                    dynIdx.append(contentsOf: [a, b, a + 1, b, b + 1, a + 1])
                }
            }
        }
        drawDynamic(enc, uniforms: &u, model: M4.trs(bx, by, 0, rx: t * 1.15, ry: t * 1.45, rz: t * 0.65), color: SIMD3(1, 1, 1), shininess: 84, spec: 0.85, ambient: 0.24, vertColor: true)
    }

    // MARK: - 4. 3D Flying Objects (ss3dfo.scr — All 5 Official Styles)

    private func renderFlyingObjects(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float, aspect: Float) {
        let camZ: Float = 6.2
        let eye = SIMD3<Float>(0, 0, camZ)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3<Float>(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 9, 0.28)
        u.light2Pos = SIMD4<Float>(-6, -5, 4, 0.86)

        let halfH = tan(Float(0.76 * 0.5)) * camZ
        let halfW = halfH * aspect
        let bx = (Self.tri(t * 0.42) * 2 - 1) * max(0.15, halfW - 1.55)
        let by = (Self.tri(t * 0.33 + 0.21) * 2 - 1) * max(0.15, halfH - 1.25)
        let phase = Int(t / 9.0) % 5

        dynVerts.removeAll(keepingCapacity: true)
        dynIdx.removeAll(keepingCapacity: true)

        if phase == 0 {
            func addPatch(_ x0: Float, _ x1: Float, _ y0: Float, _ y1: Float, _ nx: Int, _ ny: Int, _ th: Float, _ col: SIMD3<Float>) {
                let st = nx + 1
                for side in 0..<2 {
                    let b = UInt16(dynVerts.count)
                    let sgn: Float = side == 0 ? 1 : -1
                    let sh: Float = side == 0 ? 1.0 : 0.8
                    for j in 0...ny {
                        let y = y0 + (y1 - y0) * Float(j) / Float(ny)
                        for i in 0...nx {
                            let x = x0 + (x1 - x0) * Float(i) / Float(nx)
                            let ay = y + sin((x + 1.4) * 1.35) * 0.22
                            let z = sin(x * 2.1 - t * 6.8) * 0.26 + cos(ay * 1.8 - t * 4.2) * 0.07
                            let dzdx = cos(x * 2.1 - t * 6.8) * 0.546
                            let dzdy = -sin(ay * 1.8 - t * 4.2) * 0.126
                            let invL = sgn / sqrt(dzdx * dzdx + dzdy * dzdy + 1)
                            dynVerts.append(GLVertex(px: x, py: ay, pz: z + sgn * th, nx: -dzdx * invL, ny: -dzdy * invL, nz: invL, u: 0, v: 0, r: col.x * sh, g: col.y * sh, b: col.z * sh))
                        }
                    }
                    for j in 0..<ny {
                        for i in 0..<nx {
                            let a = b + UInt16(j * st + i), d = a + UInt16(st)
                            if side == 0 { dynIdx.append(contentsOf: [a, d, a + 1, d, d + 1, a + 1]) }
                            else { dynIdx.append(contentsOf: [a, a + 1, d, d, a + 1, d + 1]) }
                        }
                    }
                }
            }
            addPatch(-0.85, 1.35, -0.95, 0.95, 12, 8, 0.045, SIMD3(0.16, 0.17, 0.20))
            addPatch(-0.73, 0.18, 0.07, 0.83, 6, 5, 0.075, SIMD3(0.94, 0.18, 0.12))
            addPatch(0.30, 1.22, 0.07, 0.83, 6, 5, 0.075, SIMD3(0.16, 0.78, 0.22))
            addPatch(-0.73, 0.18, -0.83, -0.07, 6, 5, 0.075, SIMD3(0.12, 0.44, 0.94))
            addPatch(0.30, 1.22, -0.83, -0.07, 6, 5, 0.075, SIMD3(0.98, 0.80, 0.08))
            addPatch(-1.12, -0.92, 0.48, 0.78, 2, 2, 0.06, SIMD3(0.94, 0.18, 0.12))
            addPatch(-1.14, -0.94, 0.08, 0.36, 2, 2, 0.06, SIMD3(0.94, 0.18, 0.12))
            addPatch(-1.12, -0.92, -0.36, -0.08, 2, 2, 0.06, SIMD3(0.12, 0.44, 0.94))
            addPatch(-1.14, -0.94, -0.78, -0.48, 2, 2, 0.06, SIMD3(0.12, 0.44, 0.94))
            addPatch(-1.42, -1.25, 0.28, 0.52, 2, 2, 0.06, SIMD3(0.94, 0.18, 0.12))
            addPatch(-1.42, -1.25, -0.52, -0.28, 2, 2, 0.06, SIMD3(0.12, 0.44, 0.94))
            drawDynamic(enc, uniforms: &u, model: M4.trs(bx, by, 0, rx: cos(t * 0.8) * 0.22, ry: sin(t * 1.05) * 0.52, rz: -0.12, sx: 0.88, sy: 0.88, sz: 0.88), color: SIMD3(1,1,1), shininess: 76, spec: 0.82, ambient: 0.28)
        } else if phase == 1 {
            let segs = 56
            for r in 0..<2 {
                let b = UInt16(dynVerts.count)
                let col = r == 0 ? SIMD3<Float>(0.94, 0.22, 0.18) : SIMD3<Float>(0.96, 0.78, 0.18)
                for i in 0...segs {
                    let fu = Float(i) / Float(segs)
                    let x = (fu - 0.5) * 3.1
                    let ang = fu * .pi * 3.5 - t * 5.2 + Float(r) * .pi
                    let rad = 0.52 * sin(fu * .pi)
                    let ny = sin(ang), nz = cos(ang)
                    let cy0 = ny * rad, cz0 = nz * rad
                    dynVerts.append(GLVertex(px: x - 0.06, py: cy0 - nz * 0.16, pz: cz0 + ny * 0.16, nx: 0, ny: ny, nz: nz, u: 0, v: 0, r: col.x, g: col.y, b: col.z))
                    dynVerts.append(GLVertex(px: x + 0.06, py: cy0 + nz * 0.16, pz: cz0 - ny * 0.16, nx: 0, ny: ny, nz: nz, u: 0, v: 0, r: col.x, g: col.y, b: col.z))
                }
                for i in 0..<segs {
                    let a = b + UInt16(i * 2)
                    dynIdx.append(contentsOf: [a, a + 1, a + 2, a + 1, a + 3, a + 2])
                }
            }
            drawDynamic(enc, uniforms: &u, model: M4.trs(bx, by, 0, rx: sin(t * 0.9) * 0.45, ry: t * 0.95, rz: 0.35), color: SIMD3(1,1,1), shininess: 110, spec: 0.95, ambient: 0.28, chrome: true)
        } else if phase == 2 {
            let burst = pow(max(0, sin(t * 2.6)), 1.8) * 1.15
            let cols = [SIMD3<Float>(0.95,0.25,0.20), SIMD3<Float>(0.20,0.82,0.32), SIMD3<Float>(0.22,0.52,0.96), SIMD3<Float>(0.96,0.82,0.18), SIMD3<Float>(0.88,0.28,0.86)]
            for (fi, (a, b, c)) in icosaRawFaces.enumerated() {
                let va = icosaRawVerts[a], vb = icosaRawVerts[b], vc = icosaRawVerts[c]
                let n = simd_normalize(simd_cross(vb - va, vc - va))
                let off = n * burst
                let col = cols[fi % cols.count]
                let k = UInt16(dynVerts.count)
                for v in [va, vb, vc] {
                    let p = v * 3.2 + off
                    dynVerts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: col.x, g: col.y, b: col.z))
                }
                dynIdx.append(contentsOf: [k, k + 1, k + 2])
            }
            drawDynamic(enc, uniforms: &u, model: M4.trs(bx, by, 0, rx: t * 1.2, ry: t * 1.6, rz: 0), color: SIMD3(1,1,1), shininess: 120, spec: 1.0, ambient: 0.28, chrome: true)
        } else if phase == 3 {
            let nx = 26, ny = 26, st = nx + 1
            for j in 0...ny {
                let fv = (Float(j) / Float(ny) - 0.5) * 2.8
                for i in 0...nx {
                    let fu = (Float(i) / Float(nx) - 0.5) * 2.8
                    let r = hypot(fu, fv)
                    let z = cos(r * 5.2 - t * 6.5) * exp(-r * 0.65) * 0.68
                    let dzdr = (-5.2 * sin(r * 5.2 - t * 6.5) - 0.65 * cos(r * 5.2 - t * 6.5)) * exp(-r * 0.65) * 0.68
                    let invR: Float = r > 1e-4 ? 1 / r : 0
                    let dx = dzdr * fu * invR, dy = dzdr * fv * invR
                    let nl = sqrt(dx * dx + dy * dy + 1)
                    let hue = 0.5 + 0.5 * sin(r * 2.4 - t * 2.0)
                    dynVerts.append(GLVertex(px: fu, py: fv, pz: z, nx: -dx / nl, ny: -dy / nl, nz: 1 / nl, u: 0, v: 0, r: 0.14 + hue * 0.45, g: 0.52 + hue * 0.36, b: 0.96))
                }
            }
            for j in 0..<ny {
                for i in 0..<nx {
                    let a = UInt16(j * st + i), d = a + UInt16(st)
                    dynIdx.append(contentsOf: [a, d, a + 1, d, d + 1, a + 1])
                }
            }
            drawDynamic(enc, uniforms: &u, model: M4.trs(bx * 0.5, by * 0.5, 0, rx: -0.82 + sin(t * 0.6) * 0.25, ry: cos(t * 0.5) * 0.4, rz: t * 0.25), color: SIMD3(1,1,1), shininess: 112, spec: 0.95, ambient: 0.26)
        } else {
            let uSegs = 48, vSegs = 10, st = vSegs + 1
            for i in 0...uSegs {
                let fu = Float(i) / Float(uSegs) * .pi * 2
                let tw = fu * 1.5 + t * 2.2
                let ct = cos(tw), stw = sin(tw)
                let stripe = ((i >> 1) & 1) == 0
                let col = stripe ? SIMD3<Float>(0.94, 0.22, 0.58) : SIMD3<Float>(0.16, 0.76, 0.94)
                for j in 0...vSegs {
                    let fv = (Float(j) / Float(vSegs) - 0.5) * 0.72
                    let rr = 1.05 + fv * ct
                    dynVerts.append(GLVertex(px: rr * cos(fu), py: fv * stw, pz: rr * sin(fu), nx: -stw * cos(fu), ny: ct, nz: -stw * sin(fu), u: 0, v: 0, r: col.x, g: col.y, b: col.z))
                }
            }
            for i in 0..<uSegs {
                for j in 0..<vSegs {
                    let a = UInt16(i * st + j), d = a + UInt16(st)
                    dynIdx.append(contentsOf: [a, d, a + 1, d, d + 1, a + 1])
                }
            }
            drawDynamic(enc, uniforms: &u, model: M4.trs(bx * 0.7, by * 0.7, 0, rx: t * 0.75, ry: t * 1.05, rz: t * 0.4), color: SIMD3(1,1,1), shininess: 96, spec: 0.92, ambient: 0.26)
        }
    }

    // MARK: - 5. 3D Text (sstext3d.scr — Beveled Extruded 3D Glyphs with GL_SPHERE_MAP Reflection)

    private func getGlyphMesh(_ ch: Character) -> (mesh: GLMesh?, adv: Float) {
        if let cached = glyphCache[ch] { return cached }
        if ch == " " {
            let e: (GLMesh?, Float) = (nil, 0.48)
            glyphCache[ch] = e; return e
        }
        guard let rows = RetroFont5x7.glyphs[Character(ch.uppercased())] else {
            let e: (GLMesh?, Float) = (nil, 0.48)
            glyphCache[ch] = e; return e
        }
        // Build clean beveled 3D solid glyph geometry from 5x7 matrix with angled chamfer edges
        var verts: [GLVertex] = []
        var idx: [UInt16] = []
        let unit: Float = 0.145
        let depth: Float = 0.22
        let bev: Float = 0.025
        for (rIdx, bits) in rows.enumerated() {
            for bit in 0..<5 where ((bits >> (4 - bit)) & 1) == 1 {
                let cx = (Float(bit) - 2.0) * unit
                let cy = (3.0 - Float(rIdx)) * unit
                let h = unit * 0.505
                let ih = h - bev
                func addQuad(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ d: SIMD3<Float>, _ n: SIMD3<Float>) {
                    let k = UInt16(verts.count)
                    for p in [a, b, c, d] { verts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: 1, g: 1, b: 1)) }
                    idx.append(contentsOf: [k, k + 1, k + 2, k, k + 2, k + 3])
                }
                // Front & Back beveled faces
                addQuad(SIMD3(cx - ih, cy - ih, depth), SIMD3(cx + ih, cy - ih, depth), SIMD3(cx + ih, cy + ih, depth), SIMD3(cx - ih, cy + ih, depth), SIMD3(0, 0, 1))
                addQuad(SIMD3(cx + ih, cy - ih, -depth), SIMD3(cx - ih, cy - ih, -depth), SIMD3(cx - ih, cy + ih, -depth), SIMD3(cx + ih, cy + ih, -depth), SIMD3(0, 0, -1))
                // 4 side extrusions + angled chamfer rims
                addQuad(SIMD3(cx - h, cy - h, -depth), SIMD3(cx - h, cy - h, depth), SIMD3(cx - h, cy + h, depth), SIMD3(cx - h, cy + h, -depth), SIMD3(-1, 0, 0))
                addQuad(SIMD3(cx + h, cy - h, depth), SIMD3(cx + h, cy - h, -depth), SIMD3(cx + h, cy + h, -depth), SIMD3(cx + h, cy + h, depth), SIMD3(1, 0, 0))
                addQuad(SIMD3(cx - h, cy + h, depth), SIMD3(cx + h, cy + h, depth), SIMD3(cx + h, cy + h, -depth), SIMD3(cx - h, cy + h, -depth), SIMD3(0, 1, 0))
                addQuad(SIMD3(cx - h, cy - h, -depth), SIMD3(cx + h, cy - h, -depth), SIMD3(cx + h, cy - h, depth), SIMD3(cx - h, cy - h, depth), SIMD3(0, -1, 0))
            }
        }
        if glyphCache.count >= 96 {
            glyphCache.removeAll(keepingCapacity: true)
        }
        let mesh = Self.tryMakeMesh(device, verts: verts, indices: idx)
        let entry: (GLMesh?, Float) = (mesh, unit * 6.0)
        glyphCache[ch] = entry
        return entry
    }

    private func renderText3D(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float, aspect: Float, text: String, options: SaverOptions) {
        let str = String(text.prefix(14))
        let entries = str.map { getGlyphMesh($0) }
        let totalAdv = entries.reduce(Float(0)) { $0 + $1.adv }
        let spanScale = totalAdv > 6.6 ? (6.6 / totalAdv) : 1.0
        let camZ = max(6.8, 9.2 / max(0.55, min(1.4, aspect)))
        let eye = SIMD3<Float>(0, 0, camZ)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3<Float>(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 10, 0.28)
        u.light2Pos = SIMD4<Float>(-7, -4, 6, 1.0)

        let bx = (Self.tri(t * 0.24) * 2 - 1) * 0.65 * min(1.4, aspect)
        let by = (Self.tri(t * 0.19 + 0.4) * 2 - 1) * 0.55
        let style = options.textSpin.fixedStyle ?? (Int(t / 12.0) % 4)
        let (rx, ry, rz): (Float, Float, Float) = switch style {
        case 0: (sin(t * 0.92) * 0.24, sin(t * 1.45) * 0.68, cos(t * 0.64) * 0.08)
        case 1: (0.18, t * 1.45, 0)
        case 2: (sin(t * 1.8) * 0.45, cos(t * 1.8) * 0.45, sin(t * 1.2) * 0.24)
        default: (t * 0.95, t * 1.25, t * 0.55)
        }
        let isChrome = options.textSurface != .solid
        let col = isChrome ? SIMD3<Float>(0.88, 0.76, 0.44) : SIMD3<Float>(0.24, 0.68, 0.96)
        let baseM = M4.trs(bx, by, 0, rx: rx, ry: ry, rz: rz, sx: spanScale, sy: spanScale, sz: spanScale)
        var curX = -totalAdv * 0.5
        for e in entries {
            let gx = curX + e.adv * 0.5
            curX += e.adv
            guard let m = e.mesh else { continue }
            drawMesh(enc, m, uniforms: &u, model: baseM * M4.translate(gx, 0, 0), color: col, shininess: isChrome ? 132 : 76, spec: isChrome ? 1.0 : 0.75, ambient: 0.28, chrome: isChrome)
        }
    }

    // MARK: - 6-17. Authentic SGI / XScreenSaver / BeOS / NeXTSTEP OpenGL 1.1 Savers

    private func renderGears(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let yaw = sin(t * 0.55) * 0.62, pitch: Float = 0.34 + cos(t * 0.42) * 0.22, dist: Float = 12.2
        let eye = SIMD3<Float>(sin(yaw) * cos(pitch) * dist, sin(pitch) * dist, cos(yaw) * cos(pitch) * dist)
        u.view = M4.lookAt(eye: eye, center: SIMD3(0.2, 0.2, 0), up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(5, 5, 10, 0.24)
        u.light2Pos = SIMD4<Float>(-6, -4, 6, 0.55)
        let angle = t * 2.2
        drawMesh(enc, gearRedMesh, uniforms: &u, model: M4.trs(-1.5, -1.0, 0, rx: 0, ry: 0, rz: angle), color: SIMD3(0.84, 0.12, 0.12), shininess: 48, spec: 0.55)
        drawMesh(enc, gearGreenMesh, uniforms: &u, model: M4.trs(1.6, -1.0, 0, rx: 0, ry: 0, rz: -2 * angle - 0.16), color: SIMD3(0.12, 0.80, 0.24), shininess: 48, spec: 0.55)
        drawMesh(enc, gearBlueMesh, uniforms: &u, model: M4.trs(-1.55, 2.1, 0, rx: 0, ry: 0, rz: -2 * angle - 0.44), color: SIMD3(0.18, 0.36, 0.92), shininess: 48, spec: 0.55)
    }

    private func renderAtlantis(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(sin(t * 0.25) * 4.5, 1.4 + cos(t * 0.3) * 0.8, 12.5)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(0, 18, 8, 0.34)
        u.light2Pos = SIMD4<Float>(-8, -4, 6, 0.48)
        u.fogParams = SIMD4<Float>(0.0, 0.36, 0.64, 0.052)

        func drawSwimmer(_ cx: Float, _ cy: Float, _ cz: Float, _ yaw: Float, _ sc: Float, _ len: Float, _ topC: SIMD3<Float>, _ botC: SIMD3<Float>, _ ph: Float, _ isWhale: Bool) {
            dynVerts.removeAll(keepingCapacity: true)
            dynIdx.removeAll(keepingCapacity: true)
            let segs = 14, rings = 10, st = rings + 1
            for i in 0...segs {
                let fu = Float(i) / Float(segs)
                let z0 = (0.5 - fu) * len
                let wag = sin(t * (isWhale ? 2.4 : 4.8) - fu * 4.2 + ph) * fu * fu * 0.55
                let prof: Float = fu < 0.25 ? sin((fu / 0.25) * .pi * 0.5)
                    : (fu < 0.82 ? cos(((fu - 0.25) / 0.57) * .pi * 0.46) : 0.14 + (fu - 0.82) * 2.2)
                let rx = sc * prof * (fu > 0.84 ? (isWhale ? 2.4 : 0.55) : 0.78)
                let ry = sc * prof * (fu > 0.84 ? (isWhale ? 0.35 : 2.2) : 0.92)
                for j in 0...rings {
                    let a = Float(j) / Float(rings) * .pi * 2
                    let ca = cos(a), sa = sin(a)
                    let c = sa > -0.15 ? topC : botC
                    dynVerts.append(GLVertex(px: ca * rx + (isWhale ? 0 : wag), py: sa * ry + (isWhale ? wag * 0.75 : 0), pz: z0, nx: ca, ny: sa, nz: 0.12, u: 0, v: 0, r: c.x, g: c.y, b: c.z))
                }
            }
            for i in 0..<segs {
                for j in 0..<rings {
                    let a = UInt16(i * st + j), b = a + UInt16(st)
                    dynIdx.append(contentsOf: [a, b, a + 1, b, b + 1, a + 1])
                }
            }
            func addFin(_ p0: SIMD3<Float>, _ p1: SIMD3<Float>, _ p2: SIMD3<Float>, _ n: SIMD3<Float>) {
                let k = UInt16(dynVerts.count)
                for p in [p0, p1, p2] { dynVerts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: topC.x, g: topC.y, b: topC.z)) }
                dynIdx.append(contentsOf: [k, k + 1, k + 2])
            }
            if !isWhale { addFin(SIMD3(0, sc * 0.72, len * 0.14), SIMD3(0, sc * 1.65, -len * 0.08), SIMD3(0, sc * 0.55, -len * 0.16), SIMD3(1, 0, 0)) }
            for sgn: Float in [-1, 1] {
                addFin(SIMD3(sgn * sc * 0.5, -sc * 0.1, len * 0.16), SIMD3(sgn * sc * (isWhale ? 2.5 : 1.7), -sc * 0.45, -len * 0.08), SIMD3(sgn * sc * 0.45, -sc * 0.15, -len * 0.06), SIMD3(0, 1, 0))
            }
            drawDynamic(enc, uniforms: &u, model: M4.trs(cx, cy, cz, rx: 0, ry: yaw, rz: 0), color: SIMD3(1, 1, 1), shininess: 46, spec: 0.48, ambient: 0.34)
        }
        let wa = t * 0.38
        drawSwimmer(cos(wa) * 4.2, -0.6 + sin(t * 0.5) * 0.6, sin(wa) * 4.2 - 1.5, -wa, 0.78, 5.4, SIMD3(0.24, 0.34, 0.48), SIMD3(0.76, 0.84, 0.90), 0, true)
        for s in 0..<4 {
            let sa = -t * (0.62 + Float(s) * 0.08) + Float(s) * 1.57
            let rad: Float = 3.2 + Float(s % 2) * 1.8
            drawSwimmer(cos(sa) * rad, 1.4 - Float(s) * 0.7 + sin(t + Float(s)) * 0.4, sin(sa) * rad, -sa + .pi, 0.38, 2.7, SIMD3(0.46, 0.54, 0.62), SIMD3(0.88, 0.92, 0.95), Float(s) * 1.4, false)
        }
        for d in 0..<2 {
            let da = t * 0.95 + Float(d) * .pi
            drawSwimmer(cos(da) * 3.8, 2.2 + sin(t * 1.4 + Float(d)) * 0.45, sin(da) * 2.8, -da, 0.28, 2.0, SIMD3(0.38, 0.56, 0.74), SIMD3(0.85, 0.92, 0.96), Float(d) * 2.1, true)
        }
    }

    private func renderBeOSTeapot(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(0, 0.6, 4.6)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 9, 0.34)
        u.light2Pos = SIMD4<Float>(-6, -5, 5, 1.0)
        let bx = (Self.tri(t * 0.28) * 2 - 1) * 0.85, by = (Self.tri(t * 0.22 + 0.3) * 2 - 1) * 0.45
        drawMesh(enc, teapotMesh, uniforms: &u, model: M4.trs(bx, by, 0, rx: 0.22 + sin(t * 0.85) * 0.38, ry: t * 1.35, rz: cos(t * 0.55) * 0.16, sx: 2.35, sy: 2.35, sz: 2.35), color: SIMD3(0.36, 0.68, 1.0), shininess: 112, spec: 1.0, ambient: 0.34)
    }

    private func renderHypercube(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(0, 0, 6.2)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 9, 0.28)
        u.light2Pos = SIMD4<Float>(-6, -6, 6, 0.88)

        let cXW = cos(t * 0.95), sXW = sin(t * 0.95), cYW = cos(t * 0.68), sYW = sin(t * 0.68), cXZ = cos(t * 0.52), sXZ = sin(t * 0.52)
        var verts: [(SIMD3<Float>, Float)] = []
        for i in 0..<16 {
            var x: Float = (i & 1) != 0 ? 1 : -1, y: Float = (i & 2) != 0 ? 1 : -1, z: Float = (i & 4) != 0 ? 1 : -1, w: Float = (i & 8) != 0 ? 1 : -1
            let nx1 = x * cXW - w * sXW; w = x * sXW + w * cXW; x = nx1
            let ny1 = y * cYW - w * sYW; w = y * sYW + w * cYW; y = ny1
            let nx2 = x * cXZ - z * sXZ; z = x * sXZ + z * cXZ; x = nx2
            let p4 = 2.4 / (3.2 - w)
            verts.append((SIMD3(x * p4, y * p4, z * p4), w))
        }
        for (p, w) in verts {
            drawMesh(enc, sphereMesh, uniforms: &u, model: M4.trs(p.x, p.y, p.z, rx: 0, ry: 0, rz: 0, sx: 0.36, sy: 0.36, sz: 0.36), color: w > 0 ? SIMD3(0.96, 0.78, 0.18) : SIMD3(0.22, 0.84, 0.96), shininess: 96, spec: 0.9, ambient: 0.28)
        }
        for i in 0..<16 {
            for b in 0..<4 {
                let j = i ^ (1 << b)
                if j <= i { continue }
                let a = verts[i].0, c = verts[j].0, d = c - a
                let len = simd_length(d)
                if len < 1e-4 { continue }
                let m = M4.translate(a.x, a.y, a.z) * M4.alignY(d.x, d.y, d.z) * M4.scale(1, len, 1)
                drawMesh(enc, unitCylMesh, uniforms: &u, model: m, color: b == 3 ? SIMD3(0.94, 0.28, 0.62) : SIMD3(0.24, 0.64, 0.98), shininess: 88, spec: 0.85, ambient: 0.28)
            }
        }
    }

    private func renderElectroPaint(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(0, 0, 7.4)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 10, 0.45)
        u.light2Pos = SIMD4<Float>(-6, -6, 6, 0.85)
        dynVerts.removeAll(keepingCapacity: true)
        dynIdx.removeAll(keepingCapacity: true)
        let segs = 72
        for r in 0..<4 {
            let b = UInt16(dynVerts.count), ph = Float(r) * 1.57
            for i in 0...segs {
                let fu = Float(i) / Float(segs)
                let tt = t * 1.45 - fu * 3.8 + ph
                let cx = sin(tt * 1.3 + Float(r)) * 2.8 + cos(tt * 2.1) * 0.7
                let cy = cos(tt * 1.1 - Float(r) * 0.7) * 1.9 + sin(tt * 2.4) * 0.5
                let cz = sin(tt * 0.85 + Float(r) * 1.2) * 2.4
                let tw = tt * 2.2 + fu * 5.0
                let hw = 0.24 * sin(fu * .pi)
                let wx = cos(tw) * hw, wy = sin(tw) * hw
                let fade = 0.25 + 0.75 * (1 - fu)
                let h6 = ((t * 0.18 + fu * 0.75 + Float(r) * 0.25).truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0) * 6.0
                let rr = max(0, min(1, abs(h6 - 3) - 1)) * fade
                let gg = max(0, min(1, 2 - abs(h6 - 2))) * fade
                let bb = max(0, min(1, 2 - abs(h6 - 4))) * fade
                let n = simd_normalize(SIMD3<Float>(-sin(tw), cos(tw), 0.45))
                dynVerts.append(GLVertex(px: cx - wx, py: cy - wy, pz: cz, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: rr, g: gg, b: bb))
                dynVerts.append(GLVertex(px: cx + wx, py: cy + wy, pz: cz, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: rr, g: gg, b: bb))
            }
            for i in 0..<segs {
                let a = b + UInt16(i * 2)
                dynIdx.append(contentsOf: [a, a + 1, a + 2, a + 1, a + 3, a + 2])
            }
        }
        drawDynamic(enc, uniforms: &u, model: M4.identity, color: SIMD3(1, 1, 1), shininess: 72, spec: 0.85, ambient: 0.45)
    }

    private func renderSproingies(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(8.2, 8.4, 8.2)
        u.view = M4.lookAt(eye: eye, center: SIMD3(0, -0.8, 0), up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(10, 16, 10, 0.30)
        u.light2Pos = SIMD4<Float>(-8, 4, 8, 0.38)
        let scroll = (t * 0.95).truncatingRemainder(dividingBy: 1.0)
        for step in -5...6 {
            for row in -3...3 {
                let sx = Float(step + row) - scroll
                let sy = -(Float(step) - scroll) * 0.92
                let sz = Float(step - row) - scroll
                let col = ((step + row + 20) & 1) == 0 ? SIMD3<Float>(0.68, 0.72, 0.80) : SIMD3<Float>(0.36, 0.42, 0.54)
                drawMesh(enc, unitCubeMesh, uniforms: &u, model: M4.trs(sx, sy - 0.5, sz, rx: 0, ry: 0, rz: 0, sx: 0.98, sy: 0.98, sz: 0.98), color: col, shininess: 32, spec: 0.35, ambient: 0.30)
            }
        }
        let cols = [SIMD3<Float>(0.96,0.22,0.20), SIMD3<Float>(0.20,0.88,0.34), SIMD3<Float>(0.98,0.82,0.14), SIMD3<Float>(0.22,0.78,0.96), SIMD3<Float>(0.92,0.28,0.86)]
        for k in 0..<5 {
            let hp = (t * 1.45 + Float(k) * 0.37).truncatingRemainder(dividingBy: 1.0)
            let stIdx = -3.0 + Float(k) * 1.5, row = Float(k - 2)
            let arc = sin(hp * .pi)
            let sq: Float = hp < 0.18 ? (0.58 + (hp / 0.18) * 0.42) : (1.0 + arc * 0.32)
            let sx = stIdx + row + hp - scroll, sy = -(stIdx + hp - scroll) * 0.92 + arc * 1.35, sz = stIdx - row + hp - scroll
            drawMesh(enc, coilMesh, uniforms: &u, model: M4.trs(sx, sy, sz, rx: 0, ry: t * 2.5 + Float(k), rz: 0, sx: 1 / sqrt(sq), sy: sq, sz: 1 / sqrt(sq)), color: cols[k], shininess: 96, spec: 0.92, ambient: 0.28)
        }
    }

    private func getPlanetTex(hiDef: Bool) -> MTLTexture? {
        if hiDef, let t = planetTexHD { return t }
        if !hiDef, let t = planetTexRetro { return t }
        let S = hiDef ? 256 : 128
        var rgba = [UInt8](repeating: 255, count: S * S * 4)
        for y in 0..<S {
            let lat = (Double(y) / Double(S) - 0.5) * .pi
            for x in 0..<S {
                let lon = (Double(x) / Double(S)) * .pi * 2
                let px = cos(lon) * cos(lat) * 2.4 + 4.1
                let py = sin(lon) * cos(lat) * 2.4 + 2.3
                let pz = sin(lat) * 2.4
                let land = RetroHDMath.fbm(px + pz * 0.65, py - pz * 0.55, octaves: 4)
                let polar = abs(lat) > 1.22 + (land - 0.5) * 0.22
                var R: Double, G: Double, B: Double
                if polar { R = 236; G = 242; B = 248 }
                else if land > 0.50 {
                    let el = min(1, (land - 0.50) * 3.5)
                    let arid = abs(lat) < 0.55 ? max(0, min(1, (RetroHDMath.fbm(px * 1.8, py * 1.8, octaves: 2) - 0.42) * 2.8)) : 0
                    R = 52 + arid * 125 + el * 72; G = 128 + arid * 44 + el * 50; B = 48 + arid * 32 + el * 36
                } else {
                    let sh = max(0, (land - 0.43) / 0.07)
                    R = 14 + sh * 28; G = 68 + sh * 82; B = 152 + sh * 58
                }
                let cl = max(0, min(1, (RetroHDMath.fbm(px * 2.1 + 7.2, py * 2.1 + pz * 1.4, octaves: 3) - 0.55) * 3.8))
                let idx = (y * S + x) * 4
                rgba[idx] = UInt8(RetroHDMath.clamp(R * (1 - cl * 0.78) + 248 * cl * 0.78, 0, 255))
                rgba[idx + 1] = UInt8(RetroHDMath.clamp(G * (1 - cl * 0.78) + 250 * cl * 0.78, 0, 255))
                rgba[idx + 2] = UInt8(RetroHDMath.clamp(B * (1 - cl * 0.78) + 255 * cl * 0.78, 0, 255))
            }
        }
        let tex = Self.makeTexture(device: device, width: S, height: S, rgba: rgba)
        if hiDef { planetTexHD = tex } else { planetTexRetro = tex }
        return tex
    }

    private func renderGLPlanet(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float, hiDef: Bool) {
        let eye = SIMD3<Float>(0, 0, 4.2)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(9, 5, 11, 0.22)
        u.light2Pos = SIMD4<Float>(-8, -4, 4, 0.42)
        drawMesh(enc, unitSphereMesh, uniforms: &u, model: M4.trs(0, 0, 0, rx: 0.32, ry: t * 0.68, rz: -0.22, sx: 1.38, sy: 1.38, sz: 1.38), color: SIMD3(1, 1, 1), shininess: 32, spec: 0.42, ambient: 0.22, tex: getPlanetTex(hiDef: hiDef))
    }

    private func renderRubik(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(0, 0, 7.2)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(7, 9, 10, 0.26)
        u.light2Pos = SIMD4<Float>(-7, -5, 6, 0.80)

        let moveP: Float = 1.6
        let moveIdx = Int(t / moveP)
        let f = (t.truncatingRemainder(dividingBy: moveP)) / moveP
        let ease: Float = f < 0.72 ? (f / 0.72) * (f / 0.72) * (3 - 2 * (f / 0.72)) : 1.0
        let axis = moveIdx % 3, layer = ((moveIdx * 7) % 3) - 1
        let tw = ease * .pi * 0.5 * ((moveIdx & 1) == 1 ? 1 : -1)
        let cubeRot = M4.trs(0, 0, 0, rx: t * 0.58, ry: t * 0.82, rz: t * 0.32)
        let cols = [SIMD3<Float>(0.92,0.14,0.12), SIMD3<Float>(0.96,0.52,0.08), SIMD3<Float>(0.12,0.74,0.24), SIMD3<Float>(0.14,0.36,0.92), SIMD3<Float>(0.96,0.96,0.96), SIMD3<Float>(0.96,0.84,0.12)]
        let sp: Float = 0.72
        for ix in -1...1 {
            for iy in -1...1 {
                for iz in -1...1 {
                    let inS = (axis == 0 && ix == layer) || (axis == 1 && iy == layer) || (axis == 2 && iz == layer)
                    let sMat = inS ? (axis == 0 ? M4.rotX(tw) : (axis == 1 ? M4.rotY(tw) : M4.rotZ(tw))) : M4.identity
                    let lx = Float(ix) * sp, ly = Float(iy) * sp, lz = Float(iz) * sp
                    drawMesh(enc, unitCubeMesh, uniforms: &u, model: cubeRot * sMat * M4.translate(lx, ly, lz) * M4.scale(0.66, 0.66, 0.66), color: SIMD3(0.10, 0.10, 0.12), shininess: 64, spec: 0.55)
                    let faces: [(Bool, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)] = [
                        (iz == 1, SIMD3(0,0,0.34), SIMD3(0.54,0.54,0.04), cols[0]),
                        (iz == -1, SIMD3(0,0,-0.34), SIMD3(0.54,0.54,0.04), cols[1]),
                        (ix == 1, SIMD3(0.34,0,0), SIMD3(0.04,0.54,0.54), cols[2]),
                        (ix == -1, SIMD3(-0.34,0,0), SIMD3(0.04,0.54,0.54), cols[3]),
                        (iy == 1, SIMD3(0,0.34,0), SIMD3(0.54,0.04,0.54), cols[4]),
                        (iy == -1, SIMD3(0,-0.34,0), SIMD3(0.54,0.04,0.54), cols[5])
                    ]
                    for (show, off, sc, col) in faces where show {
                        drawMesh(enc, unitCubeMesh, uniforms: &u, model: cubeRot * sMat * M4.translate(lx + off.x, ly + off.y, lz + off.z) * M4.scale(sc.x, sc.y, sc.z), color: col, shininess: 92, spec: 0.80, ambient: 0.26)
                    }
                }
            }
        }
    }

    private func renderMoebius(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(0, 0, 6.2)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 10, 0.28)
        u.light2Pos = SIMD4<Float>(-6, -6, 6, 0.92)
        dynVerts.removeAll(keepingCapacity: true)
        dynIdx.removeAll(keepingCapacity: true)
        let uSegs = 64, vSegs = 10, st = vSegs + 1
        for i in 0...uSegs {
            let fu = Float(i) / Float(uSegs) * .pi * 2
            let ch = cos(fu * 0.5), sh = sin(fu * 0.5)
            for j in 0...vSegs {
                let fv = (Float(j) / Float(vSegs) - 0.5) * 0.88
                let rr = 1.65 + fv * ch
                let chk = (((i >> 1) + (j >> 1)) & 1) == 1
                let c = chk ? SIMD3<Float>(0.90, 0.68, 0.24) : SIMD3<Float>(0.24, 0.52, 0.88)
                dynVerts.append(GLVertex(px: rr * cos(fu), py: fv * sh, pz: rr * sin(fu), nx: -sh * cos(fu), ny: ch, nz: -sh * sin(fu), u: 0, v: 0, r: c.x, g: c.y, b: c.z))
            }
        }
        for i in 0..<uSegs {
            for j in 0..<vSegs {
                let a = UInt16(i * st + j), d = a + UInt16(st)
                dynIdx.append(contentsOf: [a, d, a + 1, d, d + 1, a + 1])
            }
        }
        let rotMat = M4.trs(0, 0, 0, rx: 0.55 + sin(t * 0.6) * 0.35, ry: t * 0.72, rz: t * 0.28)
        drawDynamic(enc, uniforms: &u, model: rotMat, color: SIMD3(1, 1, 1), shininess: 96, spec: 0.92, ambient: 0.28)
        for g in 0..<4 {
            let fu = (t * 0.85 + Float(g) * .pi * 0.5).truncatingRemainder(dividingBy: .pi * 2)
            let local = M4.trs(cos(fu) * 1.65, 0, sin(fu) * 1.65, rx: fu * 0.5, ry: -fu, rz: t * 3.5 * (g % 2 == 1 ? 1 : -1), sx: 0.34, sy: 0.34, sz: 0.34)
            drawMesh(enc, gearGreenMesh, uniforms: &u, model: rotMat * local, color: g % 2 == 1 ? SIMD3(0.92, 0.32, 0.24) : SIMD3(0.22, 0.84, 0.44), shininess: 88, spec: 0.85, ambient: 0.28)
        }
    }

    private func renderSuperquadrics(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(0, 0, 5.4)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 10, 0.26)
        u.light2Pos = SIMD4<Float>(-6, -5, 6, 0.94)
        func spow(_ v: Float, _ e: Float) -> Float { v < 0 ? -pow(-v, e) : pow(v, e) }
        let e1: Float = 0.35 + (0.5 + 0.5 * sin(t * 0.85)) * 2.15
        let e2: Float = 0.35 + (0.5 + 0.5 * cos(t * 0.65)) * 2.15
        dynVerts.removeAll(keepingCapacity: true)
        dynIdx.removeAll(keepingCapacity: true)
        let lat = 26, lon = 34, st = lon + 1
        for i in 0...lat {
            let eta = (Float(i) / Float(lat) - 0.5) * .pi
            let ce = cos(eta), se = sin(eta)
            for j in 0...lon {
                let omg = (Float(j) / Float(lon) - 0.5) * .pi * 2
                let co = cos(omg), so = sin(omg)
                let p = SIMD3<Float>(spow(ce, e1) * spow(co, e2), spow(se, e1), spow(ce, e1) * spow(so, e2)) * 1.45
                let n = simd_normalize(SIMD3<Float>(spow(ce, 2 - e1) * spow(co, 2 - e2), spow(se, 2 - e1), spow(ce, 2 - e1) * spow(so, 2 - e2)))
                let sn = (n.x.isFinite && n.y.isFinite && n.z.isFinite) ? n : SIMD3<Float>(0, 1, 0)
                dynVerts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: sn.x, ny: sn.y, nz: sn.z, u: 0, v: 0, r: 0.5 + 0.45 * sin(t * 0.7 + eta * 1.4), g: 0.5 + 0.45 * cos(t * 0.5 + omg), b: 0.78))
            }
        }
        for i in 0..<lat {
            for j in 0..<lon {
                let a = UInt16(i * st + j), d = a + UInt16(st)
                dynIdx.append(contentsOf: [a, d, a + 1, d, d + 1, a + 1])
            }
        }
        drawDynamic(enc, uniforms: &u, model: M4.trs(0, 0, 0, rx: t * 0.9, ry: t * 1.25, rz: t * 0.4), color: SIMD3(1, 1, 1), shininess: 108, spec: 0.94, ambient: 0.26)
    }

    private func renderNextCube(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(0, 0, 5.4)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 9, 0.26)
        u.light2Pos = SIMD4<Float>(-6, -5, 6, 0.88)
        let bx = (Self.tri(t * 0.34) * 2 - 1) * 1.15, by = (Self.tri(t * 0.26 + 0.3) * 2 - 1) * 0.65
        drawMesh(enc, nextCubeMesh, uniforms: &u, model: M4.trs(bx, by, 0, rx: t * 0.95, ry: t * 1.25, rz: t * 0.45), color: SIMD3(1, 1, 1), shininess: 102, spec: 0.88, ambient: 0.26, vertColor: true)
    }

    private func renderNextPolyhedra(_ enc: MTLRenderCommandEncoder, _ u: inout GLUniforms, t: Float) {
        let eye = SIMD3<Float>(0, 0, 5.6)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)
        u.lightPos = SIMD4<Float>(6, 8, 9, 0.26)
        u.light2Pos = SIMD4<Float>(-6, -5, 6, 0.90)
        let bx = (Self.tri(t * 0.32) * 2 - 1) * 1.1, by = (Self.tri(t * 0.24 + 0.4) * 2 - 1) * 0.6
        if Int(t / 8.0) % 2 == 0 {
            drawMesh(enc, octaMesh, uniforms: &u, model: M4.trs(bx, by, 0, rx: t * 1.05, ry: t * 1.38, rz: t * 0.48, sx: 1.15, sy: 1.15, sz: 1.15), color: SIMD3(1, 1, 1), shininess: 96, spec: 0.90, ambient: 0.26, vertColor: true)
        } else {
            drawMesh(enc, icosaMesh, uniforms: &u, model: M4.trs(bx, by, 0, rx: t * 1.05, ry: t * 1.38, rz: t * 0.48, sx: 4.6, sy: 4.6, sz: 4.6), color: SIMD3(0.32, 0.78, 0.96), shininess: 112, spec: 0.96, ambient: 0.28, chrome: true)
        }
    }

    // 18. Official Mac OS X 10.2 Jaguar Flurry (Calum Robinson BSD Particle Physics on Metal GPU):
    // All 5 chromatic smoke streams erupt from ONE shared incandescent white-hot central star core
    // and whip outward into wide velvety blue/cyan/magenta/emerald/orange plumes across pure black!
    private func renderFlurry(
        _ enc: MTLRenderCommandEncoder,
        _ u: inout GLUniforms,
        addPso: MTLRenderPipelineState,
        t: Float,
        aspect: Float,
        density: StarDensity,
        hiDef: Bool,
        options: SaverOptions
    ) {
        let eye = SIMD3<Float>(0, 0, 6.0)
        u.view = M4.lookAt(eye: eye, center: .zero, up: SIMD3(0, 1, 0))
        u.camPos = SIMD4<Float>(eye, 0)

        let ft = t * 1.55
        let aspectScale = min(1.65, aspect * 0.95)
        func starAt(_ tau: Float) -> SIMD3<Float> {
            let rot = tau * 0.30
            return SIMD3<Float>(
                (sin(rot * 1.07) * 0.56 + cos(rot * 0.61) * 0.34) * aspectScale,
                cos(rot * 0.89) * 0.42 + sin(rot * 1.43) * 0.22,
                sin(rot * 0.71) * 0.38
            )
        }
        func jetDir(_ s: Int, _ tau: Float) -> SIMD3<Float> {
            let fs = Float(s)
            let ph: Float = fs * 1.256637
            let a1 = tau * (0.72 + fs * 0.13) + ph
            let a2 = tau * (0.53 - fs * 0.09) + ph * 1.7
            let r: Float = 1.0 + 0.34 * sin(tau * 0.65 + ph * 2.1)
            return SIMD3<Float>(
                cos(a1) * cos(a2 * 0.42) * r * aspectScale * 1.38,
                sin(a1) * r * 1.08 + sin(a2) * 0.28,
                sin(a2) * 0.65
            )
        }
        func hsv(_ h: Float, _ sat: Float, _ v: Float) -> SIMD3<Float> {
            let hh = ((h.truncatingRemainder(dividingBy: 1.0) + 1.0).truncatingRemainder(dividingBy: 1.0)) * 6.0
            let i = Int(floor(hh)), f = hh - Float(i)
            let p = v * (1 - sat), q = v * (1 - f * sat), tt = v * (1 - (1 - f) * sat)
            switch i {
            case 0: return SIMD3(v, tt, p)
            case 1: return SIMD3(q, v, p)
            case 2: return SIMD3(p, v, tt)
            case 3: return SIMD3(p, q, v)
            case 4: return SIMD3(tt, p, v)
            default: return SIMD3(v, p, q)
            }
        }

        let perStream = density == .low ? 140 : (density == .high ? 230 : 185)
        let trailSpan: Float = 3.25
        let streamHues: [Float] = switch options.flurryPreset {
        case .classic: [0.60, 0.51, 0.78, 0.38, 0.08]
        case .fire: [0.02, 0.06, 0.11, 0.98, 0.09]
        case .water: [0.54, 0.58, 0.63, 0.48, 0.67]
        case .psychedelic: [0.84, 0.16, 0.46, 0.68, 0.96]
        case .rgb: [0.00, 0.33, 0.66, 0.00, 0.66]
        }
        let hueDrift: Float = options.flurryPreset == .psychedelic ? ft * 0.14 : (options.flurryPreset == .classic ? ft * 0.036 : ft * 0.012)
        dynVerts.removeAll(keepingCapacity: true)
        dynIdx.removeAll(keepingCapacity: true)

        for s in 0..<5 {
            let hueBase = hueDrift + streamHues[s]
            let spinSign: Float = (s & 1) == 0 ? 1.0 : -1.0
            for k in 0..<perStream {
                let age = (Float(k) + 0.5) / Float(perStream)
                let tauEmit = ft - age * trailSpan
                let origin = starAt(tauEmit)
                let d0 = jetDir(s, tauEmit)
                let d1 = jetDir(s, tauEmit - 0.05)

                let reach = (1.0 - exp(-age * 2.45)) * 1.48
                let curl = age * age * 1.55 * spinSign + sin(age * 4.5 + Float(s) * 1.3) * 0.28
                let cs = cos(curl), sn = sin(curl)
                let rx = d0.x * cs - d0.y * sn
                let ry = d0.x * sn + d0.y * cs
                let px = origin.x + rx * reach
                let py = origin.y + ry * reach
                let pz = origin.z + d0.z * reach * 0.7

                let vx = (d0.x - d1.x) * 12.0 + rx * 2.4
                let vy = (d0.y - d1.y) * 12.0 + ry * 2.4
                let tLen = max(1e-4, hypot(vx, vy))
                let tx = vx / tLen, ty = vy / tLen
                let nx = -ty, ny = tx

                let baseRad: Float = (hiDef ? 0.145 : 0.165) * (0.44 + age * 2.05)
                let stretch = baseRad * (1.85 + min(1.8, tLen * 0.24))
                let width = baseRad * (1.08 + age * 0.55)

                let coreHot = exp(-age * 11.5)
                let fadeTail = pow(1.0 - age, 1.08)
                let intensity = fadeTail * (hiDef ? 0.165 : 0.195) + coreHot * 0.18
                let sat = max(0.08, 0.94 * (1.0 - coreHot * 0.78))
                let col = hsv(hueBase - age * 0.18, sat, 1.0) * intensity

                let b = UInt16(dynVerts.count)
                dynVerts.append(GLVertex(px: px - tx * stretch - nx * width, py: py - ty * stretch - ny * width, pz: pz, nx: 0, ny: 0, nz: 1, u: 0, v: 0, r: col.x, g: col.y, b: col.z))
                dynVerts.append(GLVertex(px: px + tx * stretch - nx * width, py: py + ty * stretch - ny * width, pz: pz, nx: 0, ny: 0, nz: 1, u: 1, v: 0, r: col.x, g: col.y, b: col.z))
                dynVerts.append(GLVertex(px: px + tx * stretch + nx * width, py: py + ty * stretch + ny * width, pz: pz, nx: 0, ny: 0, nz: 1, u: 1, v: 1, r: col.x, g: col.y, b: col.z))
                dynVerts.append(GLVertex(px: px - tx * stretch + nx * width, py: py - ty * stretch + ny * width, pz: pz, nx: 0, ny: 0, nz: 1, u: 0, v: 1, r: col.x, g: col.y, b: col.z))
                dynIdx.append(contentsOf: [b, b + 1, b + 2, b, b + 2, b + 3])
            }
        }

        let vc = min(dynVerts.count, maxDynVerts)
        let ic = min(dynIdx.count, maxDynIdx)
        guard vc > 0, ic > 0 else { return }
        dynVerts.withUnsafeBytes { raw in
            if let src = raw.baseAddress { memcpy(dynVertBuf.contents(), src, vc * MemoryLayout<GLVertex>.stride) }
        }
        dynIdx.withUnsafeBytes { raw in
            if let src = raw.baseAddress { memcpy(dynIdxBuf.contents(), src, ic * MemoryLayout<UInt16>.stride) }
        }

        enc.setRenderPipelineState(addPso)
        enc.setDepthStencilState(blitDepthState)
        u.model = M4.identity
        u.colorAlpha = SIMD4<Float>(1, 1, 1, 1)
        u.material = SIMD4<Float>(1, 1, 1, 1) // vertColor=1, useTex=1, unlitTex=1
        u.glMode.x = 0
        enc.setVertexBuffer(dynVertBuf, offset: 0, index: 0)
        enc.setVertexBytes(&u, length: MemoryLayout<GLUniforms>.stride, index: 1)
        enc.setFragmentBytes(&u, length: MemoryLayout<GLUniforms>.stride, index: 1)
        enc.setFragmentTexture(flurryTex, index: 0)
        enc.setFragmentSamplerState(sampLinear, index: 0)
        enc.drawIndexedPrimitives(type: .triangle, indexCount: ic, indexType: .uint16, indexBuffer: dynIdxBuf, indexBufferOffset: 0)
    }

    // MARK: - Procedural Static Geometry Builders

    private static func buildCylinder(_ device: MTLDevice, segs: Int, r: Float, len: Float, capped: Bool) -> GLMesh {
        var verts: [GLVertex] = [], idx: [UInt16] = []
        for i in 0...segs {
            let a = Float(i) / Float(segs) * .pi * 2
            let cx = cos(a), cz = sin(a), fu = Float(i) / Float(segs)
            verts.append(GLVertex(px: cx * r, py: 0, pz: cz * r, nx: cx, ny: 0, nz: cz, u: fu, v: 0, r: 1, g: 1, b: 1))
            verts.append(GLVertex(px: cx * r, py: len, pz: cz * r, nx: cx, ny: 0, nz: cz, u: fu, v: 1, r: 1, g: 1, b: 1))
        }
        for i in 0..<segs {
            let a = UInt16(i * 2)
            idx.append(contentsOf: [a, a + 2, a + 1, a + 1, a + 2, a + 3])
        }
        if capped {
            for (yy, ny): (Float, Float) in [(0, -1), (len, 1)] {
                let cIdx = UInt16(verts.count)
                verts.append(GLVertex(px: 0, py: yy, pz: 0, nx: 0, ny: ny, nz: 0, u: 0.5, v: 0.5, r: 1, g: 1, b: 1))
                for i in 0...segs {
                    let a = Float(i) / Float(segs) * .pi * 2
                    verts.append(GLVertex(px: cos(a) * r, py: yy, pz: sin(a) * r, nx: 0, ny: ny, nz: 0, u: 0.5, v: 0.5, r: 1, g: 1, b: 1))
                }
                for i in 0..<segs {
                    if ny > 0 { idx.append(contentsOf: [cIdx, cIdx + UInt16(2 + i), cIdx + UInt16(1 + i)]) }
                    else { idx.append(contentsOf: [cIdx, cIdx + UInt16(1 + i), cIdx + UInt16(2 + i)]) }
                }
            }
        }
        return makeMesh(device, verts: verts, indices: idx)
    }

    private static func buildSphere(_ device: MTLDevice, lat: Int, lon: Int, r: Float) -> GLMesh {
        var verts: [GLVertex] = [], idx: [UInt16] = []
        for i in 0...lat {
            let th = Float(i) / Float(lat) * .pi
            let st = sin(th), ct = cos(th)
            for j in 0...lon {
                let ph = Float(j) / Float(lon) * .pi * 2
                let x = st * cos(ph), y = ct, z = st * sin(ph)
                verts.append(GLVertex(px: x * r, py: y * r, pz: z * r, nx: x, ny: y, nz: z, u: Float(j) / Float(lon), v: Float(i) / Float(lat), r: 1, g: 1, b: 1))
            }
        }
        for i in 0..<lat {
            for j in 0..<lon {
                let a = UInt16(i * (lon + 1) + j), b = a + UInt16(lon + 1)
                idx.append(contentsOf: [a, b, a + 1, b, b + 1, a + 1])
            }
        }
        return makeMesh(device, verts: verts, indices: idx)
    }

    private static func buildTeapot(_ device: MTLDevice) -> GLMesh {
        var verts: [GLVertex] = [], idx: [UInt16] = []
        let profile: [(Float, Float)] = [
            (0.001, -0.28), (0.21, -0.28), (0.33, -0.18), (0.40, -0.02),
            (0.37, 0.15), (0.27, 0.24), (0.30, 0.27), (0.23, 0.29),
            (0.13, 0.34), (0.04, 0.35), (0.085, 0.41), (0.045, 0.45), (0.001, 0.46)
        ]
        let segs = 24
        for i in 0..<profile.count {
            let (rr, yy) = profile[i]
            let prev = profile[max(0, i - 1)], next = profile[min(profile.count - 1, i + 1)]
            let dr = next.0 - prev.0, dy = next.1 - prev.1
            let nl = max(1e-4, hypot(dy, -dr))
            let nx = dy / nl, ny = -dr / nl
            for j in 0...segs {
                let a = Float(j) / Float(segs) * .pi * 2, ca = cos(a), sa = sin(a)
                verts.append(GLVertex(px: rr * ca, py: yy, pz: rr * sa, nx: nx * ca, ny: ny, nz: nx * sa, u: Float(j) / Float(segs), v: Float(i) / Float(profile.count - 1), r: 1, g: 1, b: 1))
            }
        }
        for i in 0..<(profile.count - 1) {
            for j in 0..<segs {
                let a = UInt16(i * (segs + 1) + j), b = a + UInt16(segs + 1)
                idx.append(contentsOf: [a, a + 1, b, b, a + 1, b + 1])
            }
        }

        func addTube(_ pts: [SIMD3<Float>], _ radFn: (Float) -> Float, _ tSegs: Int) {
            let base = UInt16(verts.count)
            for i in 0..<pts.count {
                let p = pts[i], prev = pts[max(0, i - 1)], next = pts[min(pts.count - 1, i + 1)]
                let tv = simd_normalize(next - prev)
                let nx = -tv.y, ny = tv.x
                let rad = radFn(Float(i) / Float(pts.count - 1))
                for j in 0...tSegs {
                    let a = Float(j) / Float(tSegs) * .pi * 2, ca = cos(a), sa = sin(a)
                    let d = SIMD3<Float>(nx * ca, ny * ca, sa)
                    verts.append(GLVertex(px: p.x + d.x * rad, py: p.y + d.y * rad, pz: p.z + d.z * rad, nx: d.x, ny: d.y, nz: d.z, u: 0, v: 0, r: 1, g: 1, b: 1))
                }
            }
            for i in 0..<(pts.count - 1) {
                for j in 0..<tSegs {
                    let a = base + UInt16(i * (tSegs + 1) + j), b = a + UInt16(tSegs + 1)
                    idx.append(contentsOf: [a, b, a + 1, b, b + 1, a + 1])
                }
            }
        }
        let spout = (0...10).map { i -> SIMD3<Float> in
            let ft = Float(i) / 10.0
            return SIMD3(0.32 + ft * 0.35, -0.07 + sin(ft * 1.45) * 0.32 + ft * 0.08, 0)
        }
        addTube(spout, { 0.11 * (1 - $0 * 0.52) }, 12)
        let handle = (0...14).map { i -> SIMD3<Float> in
            let a: Float = -1.25 + (Float(i) / 14.0) * 2.55
            return SIMD3(-0.24 - cos(a) * 0.28, 0.03 + sin(a) * 0.22, 0)
        }
        addTube(handle, { _ in 0.046 }, 10)
        return makeMesh(device, verts: verts, indices: idx)
    }

    private static func buildGear(_ device: MTLDevice, innerR: Float, outerR: Float, width: Float, teeth: Int, depth: Float) -> GLMesh {
        let r0 = innerR, r1 = outerR - depth * 0.5, r2 = outerR + depth * 0.5
        let da = (2 * Float.pi) / Float(teeth) / 4.0, hz = width * 0.5
        var verts: [GLVertex] = [], idx: [UInt16] = []
        func pushQ(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ d: SIMD3<Float>, _ n: SIMD3<Float>) {
            let k = UInt16(verts.count)
            for p in [a, b, c, d] { verts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: 1, g: 1, b: 1)) }
            idx.append(contentsOf: [k, k + 1, k + 2, k, k + 2, k + 3])
        }
        func pt(_ r: Float, _ a: Float, _ z: Float) -> SIMD3<Float> { SIMD3(r * cos(a), r * sin(a), z) }
        for i in 0..<teeth {
            let a0 = Float(i) * 2 * .pi / Float(teeth)
            let a1 = a0 + da, a2 = a0 + 2 * da, a3 = a0 + 3 * da, a4 = Float(i + 1) * 2 * .pi / Float(teeth)
            pushQ(pt(r0, a0, hz), pt(r1, a0, hz), pt(r1, a3, hz), pt(r0, a3, hz), SIMD3(0, 0, 1))
            pushQ(pt(r0, a3, hz), pt(r1, a3, hz), pt(r1, a4, hz), pt(r0, a4, hz), SIMD3(0, 0, 1))
            pushQ(pt(r1, a0, hz), pt(r2, a1, hz), pt(r2, a2, hz), pt(r1, a3, hz), SIMD3(0, 0, 1))
            pushQ(pt(r0, a3, -hz), pt(r1, a3, -hz), pt(r1, a0, -hz), pt(r0, a0, -hz), SIMD3(0, 0, -1))
            pushQ(pt(r0, a4, -hz), pt(r1, a4, -hz), pt(r1, a3, -hz), pt(r0, a3, -hz), SIMD3(0, 0, -1))
            pushQ(pt(r1, a3, -hz), pt(r2, a2, -hz), pt(r2, a1, -hz), pt(r1, a0, -hz), SIMD3(0, 0, -1))
            let segs = [
                (pt(r1, a0, hz), pt(r2, a1, hz), pt(r2, a1, -hz), pt(r1, a0, -hz)),
                (pt(r2, a1, hz), pt(r2, a2, hz), pt(r2, a2, -hz), pt(r2, a1, -hz)),
                (pt(r2, a2, hz), pt(r1, a3, hz), pt(r1, a3, -hz), pt(r2, a2, -hz)),
                (pt(r1, a3, hz), pt(r1, a4, hz), pt(r1, a4, -hz), pt(r1, a3, -hz))
            ]
            for (q0, q1, q2, q3) in segs {
                let dx = q1.x - q0.x, dy = q1.y - q0.y
                let l = max(1e-4, hypot(dx, dy))
                pushQ(q0, q1, q2, q3, SIMD3(dy / l, -dx / l, 0))
            }
            let bm = (a0 + a4) * 0.5
            pushQ(pt(r0, a4, hz), pt(r0, a0, hz), pt(r0, a0, -hz), pt(r0, a4, -hz), SIMD3(-cos(bm), -sin(bm), 0))
        }
        return makeMesh(device, verts: verts, indices: idx)
    }

    private static func buildUnitCube(_ device: MTLDevice, r: Float, faceCols: [SIMD3<Float>]?) -> GLMesh {
        var verts: [GLVertex] = [], idx: [UInt16] = []
        let faces: [(SIMD3<Float>, [SIMD3<Float>])] = [
            (SIMD3(0,0,1), [SIMD3(-r,-r,r), SIMD3(r,-r,r), SIMD3(r,r,r), SIMD3(-r,r,r)]),
            (SIMD3(0,0,-1), [SIMD3(r,-r,-r), SIMD3(-r,-r,-r), SIMD3(-r,r,-r), SIMD3(r,r,-r)]),
            (SIMD3(1,0,0), [SIMD3(r,-r,r), SIMD3(r,-r,-r), SIMD3(r,r,-r), SIMD3(r,r,r)]),
            (SIMD3(-1,0,0), [SIMD3(-r,-r,-r), SIMD3(-r,-r,r), SIMD3(-r,r,r), SIMD3(-r,r,-r)]),
            (SIMD3(0,1,0), [SIMD3(-r,r,r), SIMD3(r,r,r), SIMD3(r,r,-r), SIMD3(-r,r,-r)]),
            (SIMD3(0,-1,0), [SIMD3(-r,-r,-r), SIMD3(r,-r,-r), SIMD3(r,-r,r), SIMD3(-r,-r,r)])
        ]
        for (fi, (n, pts)) in faces.enumerated() {
            let b = UInt16(verts.count)
            let c = faceCols?[fi % (faceCols?.count ?? 1)] ?? SIMD3(1, 1, 1)
            for p in pts { verts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: c.x, g: c.y, b: c.z)) }
            idx.append(contentsOf: [b, b + 1, b + 2, b, b + 2, b + 3])
        }
        return makeMesh(device, verts: verts, indices: idx)
    }

    private static func buildOctahedron(_ device: MTLDevice, r: Float) -> GLMesh {
        let v: [SIMD3<Float>] = [SIMD3(0,r,0), SIMD3(0,-r,0), SIMD3(r,0,0), SIMD3(-r,0,0), SIMD3(0,0,r), SIMD3(0,0,-r)]
        let f = [(0,4,2), (0,2,5), (0,5,3), (0,3,4), (1,2,4), (1,5,2), (1,3,5), (1,4,3)]
        let cols: [SIMD3<Float>] = [SIMD3(0.92,0.22,0.20), SIMD3(0.20,0.82,0.34), SIMD3(0.22,0.48,0.95), SIMD3(0.96,0.82,0.16), SIMD3(0.18,0.84,0.86), SIMD3(0.88,0.24,0.82), SIMD3(0.95,0.52,0.16), SIMD3(0.78,0.82,0.90)]
        var verts: [GLVertex] = [], idx: [UInt16] = []
        for (i, (a, b, c)) in f.enumerated() {
            let va = v[a], vb = v[b], vc = v[c]
            let n = simd_normalize(simd_cross(vb - va, vc - va))
            let col = cols[i]
            let k = UInt16(verts.count)
            for p in [va, vb, vc] { verts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: col.x, g: col.y, b: col.z)) }
            idx.append(contentsOf: [k, k + 1, k + 2])
        }
        return makeMesh(device, verts: verts, indices: idx)
    }

    private static func buildIcosahedron(_ device: MTLDevice, r: Float) -> (mesh: GLMesh, verts: [SIMD3<Float>], faces: [(Int, Int, Int)]) {
        let phi = (1.0 + sqrt(Float(5))) * 0.5
        let raw: [SIMD3<Float>] = [
            SIMD3(-1,phi,0), SIMD3(1,phi,0), SIMD3(-1,-phi,0), SIMD3(1,-phi,0),
            SIMD3(0,-1,phi), SIMD3(0,1,phi), SIMD3(0,-1,-phi), SIMD3(0,1,-phi),
            SIMD3(phi,0,-1), SIMD3(phi,0,1), SIMD3(-phi,0,-1), SIMD3(-phi,0,1)
        ].map { simd_normalize($0) * r }
        let faces = [
            (0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),
            (1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),
            (3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),
            (4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)
        ]
        var verts: [GLVertex] = [], idx: [UInt16] = []
        for (a, b, c) in faces {
            let va = raw[a], vb = raw[b], vc = raw[c]
            let n = simd_normalize(simd_cross(vb - va, vc - va))
            let k = UInt16(verts.count)
            for p in [va, vb, vc] { verts.append(GLVertex(px: p.x, py: p.y, pz: p.z, nx: n.x, ny: n.y, nz: n.z, u: 0, v: 0, r: 1, g: 1, b: 1)) }
            idx.append(contentsOf: [k, k + 1, k + 2])
        }
        return (makeMesh(device, verts: verts, indices: idx), raw, faces)
    }

    private static func buildSpriteQuad(_ device: MTLDevice) -> GLMesh {
        let verts = [
            GLVertex(px: -0.5, py: -0.5, pz: 0, nx: 0, ny: 0, nz: 1, u: 0, v: 1, r: 1, g: 1, b: 1),
            GLVertex(px:  0.5, py: -0.5, pz: 0, nx: 0, ny: 0, nz: 1, u: 1, v: 1, r: 1, g: 1, b: 1),
            GLVertex(px:  0.5, py:  0.5, pz: 0, nx: 0, ny: 0, nz: 1, u: 1, v: 0, r: 1, g: 1, b: 1),
            GLVertex(px: -0.5, py:  0.5, pz: 0, nx: 0, ny: 0, nz: 1, u: 0, v: 0, r: 1, g: 1, b: 1)
        ]
        return makeMesh(device, verts: verts, indices: [0, 1, 2, 0, 2, 3])
    }

    private static func buildCoil(_ device: MTLDevice) -> GLMesh {
        var verts: [GLVertex] = [], idx: [UInt16] = []
        let segs = 96, ringSegs = 8, st = ringSegs + 1
        for i in 0...segs {
            let fu = Float(i) / Float(segs)
            let a = fu * .pi * 2 * 3.5
            let R = 0.24 + 0.12 * sin(fu * .pi)
            let y = fu * 1.15
            let rx = cos(a), rz = sin(a), cx = rx * R, cz = rz * R
            for j in 0...ringSegs {
                let b = Float(j) / Float(ringSegs) * .pi * 2
                let cb = cos(b), sb = sin(b)
                let nx = rx * cb, ny = sb, nz = rz * cb
                verts.append(GLVertex(px: cx + nx * 0.068, py: y + ny * 0.068, pz: cz + nz * 0.068, nx: nx, ny: ny, nz: nz, u: 0, v: 0, r: 1, g: 1, b: 1))
            }
        }
        for i in 0..<segs {
            for j in 0..<ringSegs {
                let a = UInt16(i * st + j), b = a + UInt16(st)
                idx.append(contentsOf: [a, b, a + 1, b, b + 1, a + 1])
            }
        }
        return makeMesh(device, verts: verts, indices: idx)
    }
}
