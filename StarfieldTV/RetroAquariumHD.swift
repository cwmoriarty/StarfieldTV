import CoreGraphics
import SwiftUI

// MARK: - Shared Hi-Def Noise, Color & Offscreen Bitmap Helpers

enum RetroHDMath {
    static let colorSpace = CGColorSpaceCreateDeviceRGB()
    static let bitmapInfo = CGBitmapInfo(
        rawValue: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
    )

    @inline(__always)
    static func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        v < lo ? lo : (v > hi ? hi : v)
    }

    @inline(__always)
    static func smoothstep(_ e0: Double, _ e1: Double, _ x: Double) -> Double {
        let t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
        return t * t * (3.0 - 2.0 * t)
    }

    /// Polynomial smooth-max for seamless organic limestone reef blending (eliminates geometric boulder seams).
    @inline(__always)
    static func smax(_ a: Double, _ b: Double, _ k: Double) -> Double {
        let h = max(k - abs(a - b), 0.0) / k
        return max(a, b) + h * h * k * 0.25
    }

    @inline(__always)
    static func hash2(_ ix: Int, _ iy: Int) -> Double {
        let ux = UInt32(bitPattern: Int32(truncatingIfNeeded: ix))
        let uy = UInt32(bitPattern: Int32(truncatingIfNeeded: iy))
        var n = ux &* 374_761_393 &+ uy &* 668_265_263
        n = (n ^ (n >> 13)) &* 1_274_126_177
        let u = n ^ (n >> 16)
        return Double(u) / 4_294_967_296.0
    }

    @inline(__always)
    static func vnoise(_ x: Double, _ y: Double) -> Double {
        let ix = Int(floor(x))
        let iy = Int(floor(y))
        let fx = x - Double(ix)
        let fy = y - Double(iy)
        let ux = fx * fx * (3.0 - 2.0 * fx)
        let uy = fy * fy * (3.0 - 2.0 * fy)
        let a = hash2(ix, iy)
        let b = hash2(ix + 1, iy)
        let c = hash2(ix, iy + 1)
        let d = hash2(ix + 1, iy + 1)
        return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy
    }

    static func fbm(_ x: Double, _ y: Double, octaves: Int = 4) -> Double {
        var val = 0.0, amp = 0.5, freq = 1.0
        for _ in 0..<octaves {
            val += vnoise(x * freq, y * freq) * amp
            freq *= 2.04
            amp *= 0.5
        }
        return val
    }

    static func ridgedFbm(_ x: Double, _ y: Double, octaves: Int = 4) -> Double {
        var val = 0.0, amp = 0.5, freq = 1.0
        for _ in 0..<octaves {
            let n = 1.0 - abs(vnoise(x * freq, y * freq) * 2.0 - 1.0)
            val += n * n * amp
            freq *= 2.08
            amp *= 0.5
        }
        return val
    }

    @inline(__always)
    static func cgRGBA(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1.0) -> CGColor {
        CGColor(
            colorSpace: colorSpace,
            components: [
                CGFloat(clamp(r, 0, 1)),
                CGFloat(clamp(g, 0, 1)),
                CGFloat(clamp(b, 0, 1)),
                CGFloat(clamp(a, 0, 1))
            ]
        )!
    }

    @inline(__always)
    static func cgRGB255(_ r: Int, _ g: Int, _ b: Int, _ a: Double = 1.0) -> CGColor {
        cgRGBA(Double(r) / 255.0, Double(g) / 255.0, Double(b) / 255.0, a)
    }

    @inline(__always)
    static func cgHSLA(_ hueDeg: Double, _ s: Double, _ l: Double, _ a: Double = 1.0) -> CGColor {
        let h = ((hueDeg.truncatingRemainder(dividingBy: 360.0)) + 360.0).truncatingRemainder(dividingBy: 360.0) / 360.0
        let c = (1.0 - abs(2.0 * l - 1.0)) * s
        let x = c * (1.0 - abs((h * 6.0).truncatingRemainder(dividingBy: 2.0) - 1.0))
        let m = l - c * 0.5
        let (r1, g1, b1): (Double, Double, Double) = switch Int(h * 6.0) % 6 {
        case 0: (c, x, 0)
        case 1: (x, c, 0)
        case 2: (0, c, x)
        case 3: (0, x, c)
        case 4: (x, 0, c)
        default: (c, 0, x)
        }
        return cgRGBA(r1 + m, g1 + m, b1 + m, a)
    }

    static func makeLinearGradient(_ stops: [(CGFloat, CGColor)]) -> CGGradient? {
        let colors = stops.map { $0.1 } as CFArray
        let locs = stops.map { $0.0 }
        return CGGradient(colorsSpace: colorSpace, colors: colors, locations: locs)
    }

    /// Create a top-down RGBA8888 CGContext initialized from optional raw pixels `[R, G, B, A]`.
    static func makeBitmapContext(width: Int, height: Int, pixels: UnsafeMutableRawPointer? = nil) -> CGContext? {
        CGContext(
            data: pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo.rawValue
        )
    }

    /// Build a CGImage directly from an array of packed `RetroPixelBuffer.rgba(...)` words.
    static func makeImage(width: Int, height: Int, words: [UInt32], smooth: Bool = true) -> CGImage? {
        let byteCount = width * height * 4
        return words.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return nil }
            let data = Data(bytes: base, count: byteCount)
            guard let provider = CGDataProvider(data: data as CFData) else { return nil }
            return CGImage(
                width: width,
                height: height,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: bitmapInfo,
                provider: provider,
                decode: nil,
                shouldInterpolate: smooth,
                intent: .defaultIntent
            )
        }
    }

    /// Draw a top-down `CGImage` upright inside SwiftUI's flipped top-down `CGContext`.
    static func drawImageTopDown(_ cg: CGContext, _ image: CGImage, in rect: CGRect, smooth: Bool = true) {
        cg.saveGState()
        cg.interpolationQuality = smooth ? .high : .none
        cg.translateBy(x: rect.minX, y: rect.maxY)
        cg.scaleBy(x: 1, y: -1)
        cg.draw(image, in: CGRect(origin: .zero, size: rect.size))
        cg.restoreGState()
    }

    /// Apply CRT display palette remapping (Amber CRT, Green CRT, Mono White) over a full-color Hi-Def render.
    static func applyPaletteOverlay(_ cg: CGContext, size: CGSize, palette: DisplayPalette) {
        guard palette != .ega else { return }
        let rect = CGRect(origin: .zero, size: size)
        cg.saveGState()
        cg.setBlendMode(.saturation)
        cg.setFillColor(cgRGBA(0, 0, 0, 1))
        cg.fill(rect)
        if palette == .amber || palette == .phosphor {
            cg.setBlendMode(.multiply)
            cg.setFillColor(palette == .amber ? cgRGB255(255, 180, 50) : cgRGB255(82, 255, 110))
            cg.fill(rect)
        }
        cg.restoreGState()
    }
}

// MARK: - Commercial-Grade Hi-Def Marine Aquarium (SereneScreen-class Reef Tank)

enum RetroAquariumHD {
    private final class ReefLayerCache: @unchecked Sendable {
        let bgImage: CGImage
        let fgImage: CGImage
        let causticW: Int
        let causticH: Int
        let causticMask: [Float]
        var causticWords: [UInt32]
        var surfWords: [UInt32]

        init(bgImage: CGImage, fgImage: CGImage, causticW: Int, causticH: Int, causticMask: [Float]) {
            self.bgImage = bgImage
            self.fgImage = fgImage
            self.causticW = causticW
            self.causticH = causticH
            self.causticMask = causticMask
            self.causticWords = [UInt32](repeating: 0, count: causticW * causticH)
            self.surfWords = [UInt32](repeating: 0, count: 180 * 22)
        }
    }

    private static let cacheLock = NSLock()
    nonisolated(unsafe) private static var caches: [Bool: ReefLayerCache] = [:]

    private struct ReefSample {
        let field: Double
        let strata: Double
        let crag: Double
        let grain: Double
        let brain: Double
    }

    private static func evalReefField(_ nx: Double, _ ny: Double, _ seed: Double) -> ReefSample {
        // True rule-of-thirds asymmetric aquascape (zero bilateral symmetry!):
        // Towering coral pinnacle on left-center (0.26, 0.56), rocky left terrace (0.06, 0.69),
        // sweeping natural limestone arch over a jagged right-of-center grotto (0.575, 0.745),
        // descending into a lower sunlit coral outcrop on the far right (0.85, 0.67).
        let dPeakMain   = hypot((nx - 0.26) * 1.18, (ny - 0.56) * 1.50)
        let dLeftSpire  = hypot((nx - 0.15) * 1.45, (ny - 0.50) * 1.80)
        let dLeftFlank  = hypot((nx - 0.06) * 1.18, (ny - 0.69) * 1.72)
        let dMidRidge   = hypot((nx - 0.44) * 1.38, (ny - 0.63) * 2.25)
        let dArchBridge = hypot((nx - 0.60) * 1.32, (ny - 0.60) * 2.95)
        let dRightShelf = hypot((nx - 0.85) * 1.16, (ny - 0.67) * 1.75)
        let dRightCrown = hypot((nx - 0.77) * 1.58, (ny - 0.58) * 2.10)

        var baseMound = RetroHDMath.smax(0.42 - dPeakMain, 0.29 - dLeftSpire, 0.11)
        baseMound = RetroHDMath.smax(baseMound, 0.34 - dLeftFlank, 0.10)
        baseMound = RetroHDMath.smax(baseMound, 0.28 - dMidRidge, 0.12)
        baseMound = RetroHDMath.smax(baseMound, 0.24 - dArchBridge, 0.13)
        baseMound = RetroHDMath.smax(baseMound, 0.36 - dRightShelf, 0.11)
        baseMound = RetroHDMath.smax(baseMound, 0.26 - dRightCrown, 0.10)

        let caveCrag = (RetroHDMath.fbm(nx * 14.0 + seed, ny * 14.0 + 2.4, octaves: 3) - 0.5) * 0.16
            + (RetroHDMath.ridgedFbm(nx * 22.0 + 4.1, ny * 22.0, octaves: 2) - 0.45) * 0.07
        let dCave = hypot((nx - 0.575) * 2.45 + (ny - 0.72) * 0.42, (ny - 0.745) * 3.30) + caveCrag
        let caveCut = RetroHDMath.smoothstep(0.28, 0.12, dCave) * 0.46

        let sandMask = RetroHDMath.smoothstep(0.875, 0.775, ny)
        let core = (baseMound - caveCut) * sandMask - (1.0 - sandMask) * 0.12
        let attach = RetroHDMath.smoothstep(-0.04, 0.12, core)
        if attach <= 0.001 {
            return ReefSample(field: core, strata: 0, crag: 0, grain: 0, brain: 0)
        }

        let warp = RetroHDMath.fbm(nx * 4.8 + seed, ny * 4.8, octaves: 3) * 0.18
        let strata = RetroHDMath.fbm(nx * 6.0 + warp + seed, ny * 12.5 - warp * 0.5, octaves: 4)
        let crag = RetroHDMath.ridgedFbm(nx * 10.5 + seed * 1.7, ny * 10.5 + warp, octaves: 4)
        let grain = RetroHDMath.fbm(nx * 48.0 + seed * 3.1, ny * 48.0, octaves: 2)

        // Asymmetric embedded Meandroid Brain Coral boulders
        let dBrain1 = hypot((nx - 0.25) * 3.0, (ny - 0.735) * 4.4)
        let dBrain2 = hypot((nx - 0.76) * 4.2, (ny - 0.695) * 5.8)
        let brainDome = max(max(0.0, 0.20 - dBrain1), max(0.0, 0.15 - dBrain2))
        var brainMaze = 0.0
        if brainDome > 0.005 {
            let bw = RetroHDMath.fbm(nx * 24.0 + seed, ny * 24.0 + seed, octaves: 3) * 4.6
            let s = sin((nx * 66.0 + ny * 40.0) + bw * 2.9) * 0.5 + 0.5
            brainMaze = s * s * RetroHDMath.smoothstep(0.005, 0.032, brainDome)
        }

        let field = core
            + attach * ((strata - 0.48) * 0.13 + (crag - 0.42) * 0.10 + (grain - 0.5) * 0.026)
            + brainDome * 0.58 + brainMaze * 0.032

        return ReefSample(field: field, strata: strata, crag: crag, grain: grain, brain: brainDome > 0.015 ? (0.35 + brainMaze * 0.65) : 0.0)
    }

    // MARK: - Photorealistic Corals Painted Onto Reef Cache

    private static func drawTaperedCoralLimb(
        _ cg: CGContext,
        x0: CGFloat, y0: CGFloat, x1: CGFloat, y1: CGFloat,
        r0: CGFloat, r1: CGFloat,
        baseRGB: (Int, Int, Int), tipRGB: (Int, Int, Int),
        seed: Double
    ) {
        let dx = x1 - x0, dy = y1 - y0
        let len = hypot(dx, dy)
        guard len >= 1.5 else { return }
        let nx = -dy / len, ny = dx / len
        let bend = CGFloat(sin(seed * 7.3)) * len * 0.14
        let mx = (x0 + x1) * 0.5 + nx * bend
        let my = (y0 + y1) * 0.5 + ny * bend
        let rm = (r0 + r1) * 0.52

        let path = CGMutablePath()
        path.move(to: CGPoint(x: x0 - nx * r0, y: y0 - ny * r0))
        path.addQuadCurve(to: CGPoint(x: x1 - nx * r1, y: y1 - ny * r1), control: CGPoint(x: mx - nx * rm, y: my - ny * rm))
        path.addArc(center: CGPoint(x: x1, y: y1), radius: r1, startAngle: atan2(-ny, -nx), endAngle: atan2(ny, nx), clockwise: false)
        path.addQuadCurve(to: CGPoint(x: x0 + nx * r0, y: y0 + ny * r0), control: CGPoint(x: mx + nx * rm, y: my + ny * rm))
        path.closeSubpath()

        cg.saveGState()
        cg.addPath(path)
        cg.clip()
        if let grad = RetroHDMath.makeLinearGradient([
            (0.0, RetroHDMath.cgRGB255(min(255, tipRGB.0 + 24), min(255, tipRGB.1 + 22), min(255, tipRGB.2 + 26))),
            (0.32, RetroHDMath.cgRGB255(baseRGB.0, baseRGB.1, baseRGB.2)),
            (0.80, RetroHDMath.cgRGB255(max(0, baseRGB.0 - 68), max(0, baseRGB.1 - 58), max(0, baseRGB.2 - 46))),
            (1.0, RetroHDMath.cgRGB255(max(0, baseRGB.0 - 96), max(0, baseRGB.1 - 84), max(0, baseRGB.2 - 68)))
        ]) {
            cg.drawLinearGradient(
                grad,
                start: CGPoint(x: mx - nx * rm * 1.4, y: my - ny * rm * 1.4),
                end: CGPoint(x: mx + nx * rm * 1.4, y: my + ny * rm * 1.4),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
        }
        cg.restoreGState()

        // Calcified sunlit growing tip
        if r1 < r0 * 0.85,
           let tg = RetroHDMath.makeLinearGradient([
               (0.0, RetroHDMath.cgRGB255(min(255, tipRGB.0 + 45), min(255, tipRGB.1 + 42), min(255, tipRGB.2 + 45), 0.92)),
               (1.0, RetroHDMath.cgRGB255(tipRGB.0, tipRGB.1, tipRGB.2, 0.0))
           ]) {
            cg.drawRadialGradient(
                tg,
                startCenter: CGPoint(x: x1 - r1 * 0.25, y: y1 - r1 * 0.25),
                startRadius: 0,
                endCenter: CGPoint(x: x1, y: y1),
                endRadius: r1 * 1.45,
                options: []
            )
        }

        // Fine calcareous polyp stipple dots along sunlit flank
        let dots = max(2, Int(len / 4.2))
        for i in 1..<dots {
            let f = CGFloat(i) / CGFloat(dots)
            let inv = 1.0 - f
            let px = inv * inv * x0 + 2 * inv * f * mx + f * f * x1
            let py = inv * inv * y0 + 2 * inv * f * my + f * f * y1
            let off = CGFloat(RetroHDMath.hash2(Int(px * 3), Int(py * 3)) - 0.5) * rm * 1.1
            cg.setFillColor(i % 2 == 0 ? RetroHDMath.cgRGBA(1, 0.96, 0.98, 0.22) : RetroHDMath.cgRGBA(0.07, 0.03, 0.09, 0.22))
            let dr = max(0.6, rm * 0.20)
            cg.fillEllipse(in: CGRect(x: px + nx * off - dr, y: py + ny * off - dr, width: dr * 2, height: dr * 2))
        }
    }

    private static func drawStaghornColony(
        _ cg: CGContext,
        x: CGFloat, y: CGFloat, len: CGFloat, angle: CGFloat, radius: CGFloat, depth: Int,
        baseRGB: (Int, Int, Int), tipRGB: (Int, Int, Int),
        rng: inout RetroRNG
    ) {
        guard depth > 0, len >= 4.5 else { return }
        let ex = x + cos(angle) * len
        let ey = y + sin(angle) * len
        let rEnd = radius * (depth == 1 ? 0.52 : 0.72)

        cg.saveGState()
        cg.setStrokeColor(RetroHDMath.cgRGB255(2, 12, 26, 0.26))
        cg.setLineWidth(radius * 2.1)
        cg.setLineCap(.round)
        cg.move(to: CGPoint(x: x + 2, y: y + 3))
        cg.addLine(to: CGPoint(x: ex + 2, y: ey + 3))
        cg.strokePath()
        cg.restoreGState()

        drawTaperedCoralLimb(cg, x0: x, y0: y, x1: ex, y1: ey, r0: radius, r1: rEnd, baseRGB: baseRGB, tipRGB: tipRGB, seed: rng.nextUnit() * 100.0)

        let spread = CGFloat(0.34 + rng.nextUnit() * 0.24)
        let lift: CGFloat = -0.06
        drawStaghornColony(cg, x: ex, y: ey, len: len * CGFloat(0.68 + rng.nextUnit() * 0.14), angle: angle - spread + lift, radius: rEnd * 0.94, depth: depth - 1, baseRGB: baseRGB, tipRGB: tipRGB, rng: &rng)
        drawStaghornColony(cg, x: ex, y: ey, len: len * CGFloat(0.66 + rng.nextUnit() * 0.14), angle: angle + spread + lift, radius: rEnd * 0.94, depth: depth - 1, baseRGB: baseRGB, tipRGB: tipRGB, rng: &rng)
        if depth >= 3 && rng.nextUnit() > 0.30 {
            let f = CGFloat(0.42 + rng.nextUnit() * 0.25)
            drawStaghornColony(cg, x: x + (ex - x) * f, y: y + (ey - y) * f, len: len * 0.58, angle: angle + CGFloat(rng.nextUnit() - 0.5) * 0.95, radius: radius * 0.68, depth: depth - 2, baseRGB: baseRGB, tipRGB: tipRGB, rng: &rng)
        }
    }

    private static func drawGorgonianFan(
        _ cg: CGContext,
        x: CGFloat, y: CGFloat, len: CGFloat, angle: CGFloat, width: CGFloat, depth: Int,
        col: CGColor, tipCol: CGColor,
        rng: inout RetroRNG
    ) {
        guard depth > 0, len >= 3.0 else { return }
        let ex = x + cos(angle) * len
        let ey = y + sin(angle) * len
        let mx = (x + ex) * 0.5 + CGFloat(rng.nextUnit() - 0.5) * len * 0.22
        let my = (y + ey) * 0.5 + CGFloat(rng.nextUnit() - 0.5) * len * 0.18
        cg.setStrokeColor(depth <= 2 ? tipCol : col)
        cg.setLineWidth(max(0.7, width))
        cg.setLineCap(.round)
        cg.move(to: CGPoint(x: x, y: y))
        cg.addQuadCurve(to: CGPoint(x: ex, y: ey), control: CGPoint(x: mx, y: my))
        cg.strokePath()

        let branches = depth >= 4 ? 3 : 2
        for i in 0..<branches {
            let f = CGFloat(0.45 + (Double(i) / Double(branches)) * 0.55)
            let inv = 1.0 - f
            let bx = inv * inv * x + 2 * inv * f * mx + f * f * ex
            let by = inv * inv * y + 2 * inv * f * my + f * f * ey
            let da = CGFloat(i % 2 == 0 ? -1.0 : 1.0) * CGFloat(0.28 + rng.nextUnit() * 0.36)
            drawGorgonianFan(cg, x: bx, y: by, len: len * CGFloat(0.64 + rng.nextUnit() * 0.14), angle: angle + da, width: width * 0.68, depth: depth - 1, col: col, tipCol: tipCol, rng: &rng)
        }
    }

    private static func drawPlateCoral(
        _ cg: CGContext,
        cx: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat,
        topCol: CGColor, midCol: CGColor, botCol: CGColor, rimCol: CGColor,
        seed: Double
    ) {
        cg.saveGState()
        // Soft ground shadow under Montipora coral shelf
        if let sh = RetroHDMath.makeLinearGradient([
            (0.0, RetroHDMath.cgRGB255(1, 9, 22, 0.78)),
            (0.65, RetroHDMath.cgRGB255(2, 12, 28, 0.35)),
            (1.0, RetroHDMath.cgRGB255(2, 12, 28, 0.0))
        ]) {
            cg.saveGState()
            cg.translateBy(x: cx, y: cy + ry * 0.85)
            cg.scaleBy(x: 1.0, y: (ry * 1.28) / max(1, rx * 1.12))
            cg.drawRadialGradient(sh, startCenter: .zero, startRadius: rx * 0.12, endCenter: .zero, endRadius: rx * 1.12, options: [.drawsBeforeStartLocation])
            cg.restoreGState()
        }

        let petals: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (0.0, 0.12, 1.04, 1.00),
            (-0.26, -0.24, 0.72, 0.76),
            (0.24, -0.20, 0.70, 0.74),
            (0.02, -0.46, 0.56, 0.62)
        ]
        for (pIdx, pt) in petals.enumerated() {
            let px0 = cx + pt.0 * rx
            let py0 = cy + pt.1 * ry
            let prx = rx * pt.2
            let pry = ry * pt.3

            let path = CGMutablePath()
            let segs = 48
            for i in 0...segs {
                let a = (Double(i) / Double(segs)) * .pi * 2.0
                let n = RetroHDMath.fbm(cos(a) * 3.2 + seed + Double(pIdx) * 4.1, sin(a) * 3.2 + seed + Double(pIdx) * 2.3, octaves: 3)
                let frill = CGFloat(0.82 + 0.30 * n + 0.05 * sin(a * 9.0 + Double(pIdx) * 2.0))
                let px = px0 + CGFloat(cos(a)) * prx * frill
                let py = py0 + CGFloat(sin(a)) * pry * frill
                if i == 0 { path.move(to: CGPoint(x: px, y: py)) } else { path.addLine(to: CGPoint(x: px, y: py)) }
            }
            path.closeSubpath()

            cg.saveGState()
            cg.addPath(path)
            cg.clip()
            if let g = RetroHDMath.makeLinearGradient([(0.0, botCol), (0.42, midCol), (0.84, topCol), (1.0, rimCol)]) {
                cg.drawRadialGradient(
                    g,
                    startCenter: CGPoint(x: px0 - prx * 0.18, y: py0 - pry * 0.45),
                    startRadius: prx * 0.06,
                    endCenter: CGPoint(x: px0, y: py0),
                    endRadius: prx * 1.15,
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            }
            // Radial calcareous septa growth lines
            cg.setStrokeColor(RetroHDMath.cgRGBA(1.0, 0.97, 0.91, 0.20))
            cg.setLineWidth(max(0.7, ry * 0.055))
            for r in 0..<24 {
                let a = (Double(r) / 24.0) * .pi * 2.0
                cg.move(to: CGPoint(x: px0 + CGFloat(cos(a)) * prx * 0.18, y: py0 + CGFloat(sin(a)) * pry * 0.18))
                cg.addLine(to: CGPoint(x: px0 + CGFloat(cos(a)) * prx * 1.12, y: py0 + CGFloat(sin(a)) * pry * 1.12))
            }
            cg.strokePath()
            cg.restoreGState()

            cg.saveGState()
            cg.setAlpha(0.52)
            cg.setStrokeColor(rimCol)
            cg.setLineWidth(max(0.9, ry * 0.08))
            cg.addPath(path)
            cg.strokePath()
            cg.restoreGState()
        }
        cg.restoreGState()
    }

    private static func drawCoralHoldfast(_ cg: CGContext, hx: CGFloat, hy: CGFloat, hr: CGFloat, col: (Int, Int, Int)) {
        cg.saveGState()
        if let sh = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(2, 10, 22, 0.72)), (1.0, RetroHDMath.cgRGB255(2, 10, 22, 0.0))]) {
            cg.saveGState()
            cg.translateBy(x: hx, y: hy + hr * 0.18)
            cg.scaleBy(x: 1.0, y: 0.44)
            cg.drawRadialGradient(sh, startCenter: .zero, startRadius: hr * 0.1, endCenter: .zero, endRadius: hr * 1.48, options: [.drawsBeforeStartLocation])
            cg.restoreGState()
        }
        cg.saveGState()
        cg.addEllipse(in: CGRect(x: hx - hr * 1.05, y: hy - hr * 0.40, width: hr * 2.10, height: hr * 0.88))
        cg.clip()
        if let hg = RetroHDMath.makeLinearGradient([
            (0.0, RetroHDMath.cgRGB255(min(255, col.0 + 24), min(255, col.1 + 24), min(255, col.2 + 24))),
            (0.65, RetroHDMath.cgRGB255(Int(Double(col.0) * 0.58), Int(Double(col.1) * 0.58), Int(Double(col.2) * 0.58))),
            (1.0, RetroHDMath.cgRGB255(18, 28, 34, 0.85))
        ]) {
            cg.drawRadialGradient(hg, startCenter: CGPoint(x: hx - hr * 0.2, y: hy - hr * 0.15), startRadius: hr * 0.05, endCenter: CGPoint(x: hx, y: hy), endRadius: hr, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()
        cg.restoreGState()
    }

    /// Giant Tridacna Reef Clam with fluted calcium shell valves and electric-cobalt velvet mantle.
    private static func drawTridacnaClam(_ cg: CGContext, cx: CGFloat, cy: CGFloat, scale: CGFloat) {
        cg.saveGState()
        cg.setFillColor(RetroHDMath.cgRGB255(2, 10, 24, 0.58))
        cg.fillEllipse(in: CGRect(x: cx - scale * 0.72, y: cy, width: scale * 1.44, height: scale * 0.48))

        let shell = CGMutablePath()
        shell.move(to: CGPoint(x: cx - scale * 0.62, y: cy - scale * 0.04))
        shell.addQuadCurve(to: CGPoint(x: cx, y: cy + scale * 0.30), control: CGPoint(x: cx - scale * 0.45, y: cy + scale * 0.34))
        shell.addQuadCurve(to: CGPoint(x: cx + scale * 0.62, y: cy - scale * 0.04), control: CGPoint(x: cx + scale * 0.45, y: cy + scale * 0.34))
        shell.closeSubpath()
        cg.saveGState()
        cg.addPath(shell)
        cg.clip()
        if let shG = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(239, 230, 207)), (0.55, RetroHDMath.cgRGB255(182, 170, 140)), (1.0, RetroHDMath.cgRGB255(76, 74, 66))]) {
            cg.drawLinearGradient(shG, start: CGPoint(x: cx, y: cy - scale * 0.15), end: CGPoint(x: cx, y: cy + scale * 0.32), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()

        cg.setStrokeColor(RetroHDMath.cgRGB255(52, 46, 36, 0.42))
        cg.setLineWidth(max(1.0, scale * 0.045))
        for r in -3...3 {
            cg.move(to: CGPoint(x: cx + CGFloat(r) * scale * 0.14, y: cy - scale * 0.02))
            cg.addLine(to: CGPoint(x: cx + CGFloat(r) * scale * 0.09, y: cy + scale * 0.28))
        }
        cg.strokePath()

        let mantle = CGMutablePath()
        for i in 0...28 {
            let f = Double(i) / 28.0
            let x = cx - scale * 0.64 + CGFloat(f) * scale * 1.28
            let wave = CGFloat(sin(f * .pi * 7.0)) * scale * 0.08
            let arch = CGFloat(sin(f * .pi)) * scale * 0.26
            let y = cy - arch + wave
            if i == 0 { mantle.move(to: CGPoint(x: x, y: y)) } else { mantle.addLine(to: CGPoint(x: x, y: y)) }
        }
        mantle.addQuadCurve(to: CGPoint(x: cx - scale * 0.64, y: cy), control: CGPoint(x: cx, y: cy + scale * 0.18))
        mantle.closeSubpath()

        cg.saveGState()
        cg.addPath(mantle)
        cg.clip()
        if let mG = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(60, 244, 255)), (0.45, RetroHDMath.cgRGB255(20, 94, 245)), (1.0, RetroHDMath.cgRGB255(11, 25, 82))]) {
            cg.drawLinearGradient(mG, start: CGPoint(x: cx, y: cy - scale * 0.32), end: CGPoint(x: cx, y: cy + scale * 0.12), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()
        cg.setStrokeColor(RetroHDMath.cgRGB255(156, 255, 255, 0.72))
        cg.setLineWidth(max(1.0, scale * 0.036))
        cg.addPath(mantle)
        cg.strokePath()
        cg.restoreGState()
    }

    /// Clustered glowing Zoanthid soft coral polyp bed anchored on dark live-rock mat.
    private static func drawZoanthidColony(
        _ cg: CGContext, cx: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat,
        innerRGB: (Int, Int, Int), rimRGB: (Int, Int, Int), rng: inout RetroRNG
    ) {
        cg.saveGState()
        if let mat = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(6, 16, 26, 0.72)), (0.7, RetroHDMath.cgRGB255(10, 22, 34, 0.42)), (1.0, RetroHDMath.cgRGB255(10, 22, 34, 0.0))]) {
            cg.saveGState()
            cg.translateBy(x: cx, y: cy + ry * 0.12)
            cg.scaleBy(x: 1.0, y: ry / max(1, rx))
            cg.drawRadialGradient(mat, startCenter: .zero, startRadius: rx * 0.1, endCenter: .zero, endRadius: rx * 1.18, options: [.drawsBeforeStartLocation])
            cg.restoreGState()
        }
        for _ in 0..<24 {
            let a = rng.nextUnit() * .pi * 2.0
            let dist = sqrt(rng.nextUnit())
            let px = cx + CGFloat(cos(a) * dist) * rx
            let py = cy + CGFloat(sin(a) * dist) * ry
            let pr = max(1.8, rx * CGFloat(0.09 + rng.nextUnit() * 0.06))

            cg.setFillColor(RetroHDMath.cgRGB255(2, 10, 22, 0.52))
            cg.fillEllipse(in: CGRect(x: px + 0.8 - pr * 1.14, y: py + 1.0 - pr * 1.14, width: pr * 2.28, height: pr * 2.28))

            cg.saveGState()
            cg.addEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
            cg.clip()
            if let g = RetroHDMath.makeLinearGradient([
                (0.0, RetroHDMath.cgRGB255(innerRGB.0, innerRGB.1, innerRGB.2)),
                (0.55, RetroHDMath.cgRGB255(rimRGB.0, rimRGB.1, rimRGB.2)),
                (1.0, RetroHDMath.cgRGB255(max(0, rimRGB.0 - 90), max(0, rimRGB.1 - 80), max(0, rimRGB.2 - 60)))
            ]) {
                cg.drawRadialGradient(g, startCenter: CGPoint(x: px, y: py), startRadius: pr * 0.12, endCenter: CGPoint(x: px, y: py), endRadius: pr, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()
        }
        cg.restoreGState()
    }

    /// Perspective-foreshortened textured crimson reef starfish resting on coral sand.
    private static func drawReefStarfish(_ cg: CGContext, cx: CGFloat, cy: CGFloat, scale: CGFloat) {
        cg.saveGState()
        cg.translateBy(x: cx, y: cy)
        cg.scaleBy(x: 1.0, y: 0.44)
        cg.rotate(by: 0.28)

        func makeStar(_ ox: CGFloat, _ oy: CGFloat, _ radMul: CGFloat) -> CGPath {
            let p = CGMutablePath()
            for i in 0..<10 {
                let a = (Double(i) / 10.0) * .pi * 2.0
                let bend = i % 2 == 0 ? sin(Double(i) * 1.7) * 0.08 : 0.0
                let rad = scale * radMul * (i % 2 == 0 ? 1.0 : 0.34)
                let pt = CGPoint(x: ox + CGFloat(cos(a + bend)) * rad, y: oy + CGFloat(sin(a + bend)) * rad)
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            p.closeSubpath()
            return p
        }

        cg.setFillColor(RetroHDMath.cgRGB255(8, 22, 36, 0.34))
        cg.addPath(makeStar(scale * 0.08, scale * 0.16, 1.04))
        cg.fillPath()

        let star = makeStar(0, 0, 1.0)
        cg.saveGState()
        cg.addPath(star)
        cg.clip()
        if let g = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255, 118, 68)), (0.55, RetroHDMath.cgRGB255(212, 52, 30)), (1.0, RetroHDMath.cgRGB255(108, 20, 14))]) {
            cg.drawRadialGradient(g, startCenter: CGPoint(x: -scale * 0.15, y: -scale * 0.15), startRadius: scale * 0.05, endCenter: .zero, endRadius: scale, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()

        cg.setFillColor(RetroHDMath.cgRGB255(255, 224, 186, 0.62))
        let tr = max(0.8, scale * 0.045)
        for arm in 0..<5 {
            let a = (Double(arm) / 5.0) * .pi * 2.0
            for d in 1...4 {
                let dist = scale * CGFloat(0.18 + Double(d) * 0.16)
                cg.fillEllipse(in: CGRect(x: CGFloat(cos(a)) * dist - tr, y: CGFloat(sin(a)) * dist - tr, width: tr * 2, height: tr * 2))
            }
        }
        cg.restoreGState()
    }

    private static func getOrBuildCache(isTropicalReef: Bool) -> ReefLayerCache? {
        cacheLock.lock()
        if let existing = caches[isTropicalReef] {
            cacheLock.unlock()
            return existing
        }
        cacheLock.unlock()

        // High-resolution 864x486 cached reef layer for razor-sharp limestone & sand detail on 1080p/4K Apple TV
        let rw = 864, rh = 486
        let cw = 216, ch = 122
        var words = [UInt32](repeating: 0, count: rw * rh)
        var cmask = [Float](repeating: 0, count: cw * ch)
        let seed = isTropicalReef ? 19.3 : 5.7
        let lx = -0.22, ly = -0.84, lz = 0.50

        for y in 0..<rh {
            let ny = Double(y) / Double(rh)
            for x in 0..<rw {
                let nx = Double(x) / Double(rw)

                // 1. Luminous Caribbean water column + asymmetric halide lamp pool over right open water
                let lampDist = hypot((nx - 0.54) * 0.92, ny * 1.05)
                let lamp = max(0.0, 1.0 - lampDist * 0.88)
                let lampSq = lamp * lamp
                var R = (isTropicalReef ? 8.0 : 6.0) + (1.0 - ny) * (isTropicalReef ? 26.0 : 20.0) + lampSq * 48.0
                var G = (isTropicalReef ? 54.0 : 44.0) + (1.0 - ny) * (isTropicalReef ? 116.0 : 104.0) + lampSq * 100.0
                var B = (isTropicalReef ? 102.0 : 90.0) + (1.0 - ny) * (isTropicalReef ? 118.0 : 112.0) + lampSq * 76.0

                let farRidge = 0.49 + sin(nx * 4.4 + 1.2) * 0.08 + (RetroHDMath.fbm(nx * 4.2 + seed, 1.8, octaves: 3) - 0.5) * 0.16
                if ny > farRidge && ny < 0.84 {
                    let farTex = 0.78 + 0.22 * RetroHDMath.fbm(nx * 14.0, ny * 14.0, octaves: 2)
                    let blend = RetroHDMath.smoothstep(farRidge, farRidge + 0.018, ny) * 0.42
                    R = R * (1.0 - blend) + (4.0 * farTex) * blend
                    G = G * (1.0 - blend) + (34.0 * farTex) * blend
                    B = B * (1.0 - blend) + (70.0 * farTex) * blend
                }

                let dCaveBg = hypot((nx - 0.575) * 2.45 + (ny - 0.72) * 0.42, (ny - 0.745) * 3.30)
                if dCaveBg < 0.32 {
                    let dark = RetroHDMath.smoothstep(0.32, 0.11, dCaveBg) * 0.78
                    R *= (1.0 - dark)
                    G *= (1.0 - dark * 0.84)
                    B *= (1.0 - dark * 0.66)
                }

                var causticStrength = 0.0

                // 2. Per-pixel 3D normal-mapped & self-shadowed asymmetric live-rock reef
                let rf = evalReefField(nx, ny, seed)
                if rf.field > 0.0 {
                    let eps = 0.0024
                    let rxH = evalReefField(nx + eps, ny, seed).field
                    let ryH = evalReefField(nx, ny + eps, seed).field
                    var gx = (rf.field - rxH) / eps
                    var gy = (rf.field - ryH) / eps
                    var gz = 4.2
                    let invLen = 1.0 / sqrt(gx * gx + gy * gy + gz * gz)
                    gx *= invLen; gy *= invLen; gz *= invLen

                    let ndl = max(0.0, gx * lx + gy * ly + gz * lz)
                    var shadow = 1.0
                    for st in 1...3 {
                        let sDist = Double(st) * 0.014
                        let sH = evalReefField(nx + lx * sDist * 0.7, ny + ly * sDist, seed).field
                        if sH > rf.field + Double(st) * 0.012 { shadow -= 0.22 }
                    }
                    shadow = RetroHDMath.clamp(shadow, 0.34, 1.0)

                    let microGrit = (RetroHDMath.hash2(x, y) - 0.5) * 16.0
                    let pore = RetroHDMath.smoothstep(0.18, 0.72, rf.strata * 0.55 + rf.crag * 0.45)
                    let cavity = RetroHDMath.clamp(0.36 + pore * 0.64, 0.30, 1.0)
                    let diff = (0.20 + 0.84 * ndl * shadow) * cavity

                    var rBase = 148.0 + rf.grain * 38.0 + microGrit
                    var gBase = 136.0 + rf.grain * 32.0 + microGrit * 0.9
                    var bBase = 114.0 + rf.grain * 24.0 + microGrit * 0.7

                    if rf.brain > 0.05 {
                        let ridge = RetroHDMath.clamp((rf.brain - 0.35) / 0.65, 0.0, 1.0)
                        rBase = 62.0 + ridge * 192.0
                        gBase = 104.0 + ridge * 144.0
                        bBase = 48.0 + ridge * 58.0
                    } else {
                        let sandDust = RetroHDMath.smoothstep(0.38, 0.78, -gy) * shadow * 0.62
                        if sandDust > 0.01 {
                            rBase = rBase * (1.0 - sandDust) + 216.0 * sandDust
                            gBase = gBase * (1.0 - sandDust) + 202.0 * sandDust
                            bBase = bBase * (1.0 - sandDust) + 164.0 * sandDust
                        }
                        let coralline = RetroHDMath.smoothstep(0.55, 0.76, RetroHDMath.fbm(nx * 8.5 + 3.1, ny * 8.5 + 1.4, octaves: 3)) * 0.78
                        if coralline > 0.01 {
                            rBase = rBase * (1.0 - coralline) + 184.0 * coralline
                            gBase = gBase * (1.0 - coralline) + 74.0 * coralline
                            bBase = bBase * (1.0 - coralline) + 132.0 * coralline
                        }
                        let ochre = RetroHDMath.smoothstep(0.62, 0.80, RetroHDMath.fbm(nx * 11.0 + 7.2, ny * 11.0 + 9.1, octaves: 3)) * 0.65
                        if ochre > 0.01 {
                            rBase = rBase * (1.0 - ochre) + 188.0 * ochre
                            gBase = gBase * (1.0 - ochre) + 112.0 * ochre
                            bBase = bBase * (1.0 - ochre) + 52.0 * ochre
                        }
                    }

                    let rCol = rBase * diff + 8.0 * (1.0 - diff)
                    let gCol = gBase * diff + 40.0 * (1.0 - diff)
                    let bCol = bBase * diff + 68.0 * (1.0 - diff)
                    let edge = RetroHDMath.smoothstep(0.0, 0.011, rf.field)
                    R = R * (1.0 - edge) + rCol * edge
                    G = G * (1.0 - edge) + gCol * edge
                    B = B * (1.0 - edge) + bCol * edge
                    causticStrength = max(0.0, -gy) * ndl * shadow * edge * 0.92
                }

                // 3. Sweeping diagonal sun-drenched warm ivory coral sand valley
                let sandY = 0.775 + (nx - 0.5) * 0.025 + sin(nx * 5.4 + 0.5) * 0.016 + (RetroHDMath.fbm(nx * 4.5 + seed, 8.2, octaves: 3) - 0.5) * 0.030
                if ny >= sandY {
                    let depthSand = (ny - sandY) / max(0.01, 1.0 - sandY)
                    let edgeSand = RetroHDMath.smoothstep(sandY, sandY + 0.009, ny)
                    let perspY = pow(depthSand, 0.68)
                    let warp = RetroHDMath.fbm(nx * 6.0 + seed, perspY * 7.5, octaves: 3) * 3.2
                    let rip = sin(perspY * 36.0 + nx * 7.5 + warp)
                    let ripSlope = cos(perspY * 36.0 + nx * 7.5 + warp)
                    let grain = (RetroHDMath.hash2(x, y) - 0.5) * 16.0
                    let glint = RetroHDMath.hash2(x * 3 + 5, y * 7 + 13) > 0.990 ? 40.0 : 0.0

                    let centerPool = 0.88 + 0.22 * max(0.0, 1.0 - abs(nx - 0.56) * 1.45)
                    let sLight = RetroHDMath.clamp((0.87 + ripSlope * 0.13 + rip * 0.05 - depthSand * 0.13) * centerPool, 0.54, 1.15)
                    var sR = 228.0 * sLight + grain + glint
                    var sG = 216.0 * sLight + grain * 0.92 + glint
                    var sB = 182.0 * sLight + grain * 0.78 + glint * 0.85

                    let trough = max(0.0, -ripSlope) * 0.24
                    sR = sR * (1.0 - trough) + 74.0 * trough
                    sG = sG * (1.0 - trough) + 148.0 * trough
                    sB = sB * (1.0 - trough) + 172.0 * trough

                    let dShL = hypot((nx - 0.22) * 1.45, (ny - 0.805) * 5.6)
                    let dShR = hypot((nx - 0.84) * 1.65, (ny - 0.815) * 5.8)
                    let dShC = hypot((nx - 0.57) * 2.2, (ny - 0.805) * 6.5)
                    let castSh = max(
                        RetroHDMath.smoothstep(0.42, 0.12, dShL) * 0.54,
                        max(RetroHDMath.smoothstep(0.40, 0.12, dShR) * 0.48,
                            RetroHDMath.smoothstep(0.28, 0.08, dShC) * 0.36)
                    )
                    sR *= (1.0 - castSh)
                    sG *= (1.0 - castSh * 0.82)
                    sB *= (1.0 - castSh * 0.62)

                    let haze = (1.0 - depthSand) * 0.24
                    sR = sR * (1.0 - haze) + 16.0 * haze
                    sG = sG * (1.0 - haze) + 94.0 * haze
                    sB = sB * (1.0 - haze) + 134.0 * haze

                    R = R * (1.0 - edgeSand) + sR * edgeSand
                    G = G * (1.0 - edgeSand) + sG * edgeSand
                    B = B * (1.0 - edgeSand) + sB * edgeSand

                    causticStrength = max(causticStrength, (1.0 - castSh * 0.72) * edgeSand)
                }

                words[y * rw + x] = RetroPixelBuffer.rgba(Int(R), Int(G), Int(B), 255)
                let cx = min(cw - 1, (x * cw) / rw)
                let cy = min(ch - 1, (y * ch) / rh)
                if Float(causticStrength) > cmask[cy * cw + cx] {
                    cmask[cy * cw + cx] = Float(causticStrength)
                }
            }
        }

        guard let baseImg = RetroHDMath.makeImage(width: rw, height: rh, words: words, smooth: true),
              let bctx = RetroHDMath.makeBitmapContext(width: rw, height: rh),
              let fctx = RetroHDMath.makeBitmapContext(width: rw, height: rh) else { return nil }

        bctx.translateBy(x: 0, y: CGFloat(rh))
        bctx.scaleBy(x: 1, y: -1)
        RetroHDMath.drawImageTopDown(bctx, baseImg, in: CGRect(x: 0, y: 0, width: rw, height: rh), smooth: false)

        fctx.translateBy(x: 0, y: CGFloat(rh))
        fctx.scaleBy(x: 1, y: -1)

        let frw = CGFloat(rw), frh = CGFloat(rh), u = min(frw, frh)
        var cr = RetroRNG(seed: isTropicalReef ? 0xC08A_1999 : 0xC08A_2026)

        // Asymmetric rule-of-thirds coral reef garden with encrusted holdfast bases
        drawGorgonianFan(bctx, x: frw * 0.13, y: frh * 0.45, len: u * 0.092, angle: -.pi * 0.58, width: u * 0.008, depth: 5, col: RetroHDMath.cgRGB255(182, 58, 50, 0.84), tipCol: RetroHDMath.cgRGB255(252, 156, 108, 0.76), rng: &cr)
        drawGorgonianFan(bctx, x: frw * 0.91, y: frh * 0.58, len: u * 0.078, angle: -.pi * 0.36, width: u * 0.007, depth: 5, col: RetroHDMath.cgRGB255(148, 48, 128, 0.80), tipCol: RetroHDMath.cgRGB255(234, 138, 214, 0.72), rng: &cr)

        drawCoralHoldfast(bctx, hx: frw * 0.25, hy: frh * 0.40, hr: u * 0.028, col: (188, 52, 112))
        drawStaghornColony(bctx, x: frw * 0.25, y: frh * 0.40, len: u * 0.082, angle: -.pi * 0.54, radius: u * 0.011, depth: 4, baseRGB: (188, 52, 112), tipRGB: (255, 202, 232), rng: &cr)
        drawCoralHoldfast(bctx, hx: frw * 0.32, hy: frh * 0.46, hr: u * 0.024, col: (212, 92, 58))
        drawStaghornColony(bctx, x: frw * 0.32, y: frh * 0.46, len: u * 0.062, angle: -.pi * 0.42, radius: u * 0.009, depth: 4, baseRGB: (212, 92, 58), tipRGB: (255, 212, 178), rng: &cr)
        drawCoralHoldfast(bctx, hx: frw * 0.83, hy: frh * 0.54, hr: u * 0.026, col: (42, 156, 148))
        drawStaghornColony(bctx, x: frw * 0.83, y: frh * 0.54, len: u * 0.068, angle: -.pi * 0.46, radius: u * 0.010, depth: 4, baseRGB: (42, 156, 148), tipRGB: (176, 250, 238), rng: &cr)
        if isTropicalReef {
            drawCoralHoldfast(bctx, hx: frw * 0.62, hy: frh * 0.53, hr: u * 0.022, col: (132, 74, 202))
            drawStaghornColony(bctx, x: frw * 0.62, y: frh * 0.53, len: u * 0.054, angle: -.pi * 0.52, radius: u * 0.008, depth: 3, baseRGB: (132, 74, 202), tipRGB: (228, 192, 255), rng: &cr)
        }

        // 3 staggered varied-size Montipora plate coral tiers
        drawPlateCoral(bctx, cx: frw * 0.17, cy: frh * 0.59, rx: u * 0.094, ry: u * 0.031, topCol: RetroHDMath.cgRGB255(221, 146, 92), midCol: RetroHDMath.cgRGB255(152, 77, 44), botCol: RetroHDMath.cgRGB255(58, 29, 20), rimCol: RetroHDMath.cgRGB255(250, 224, 198), seed: 2.1)
        drawPlateCoral(bctx, cx: frw * 0.35, cy: frh * 0.55, rx: u * 0.066, ry: u * 0.022, topCol: RetroHDMath.cgRGB255(216, 112, 140), midCol: RetroHDMath.cgRGB255(142, 52, 84), botCol: RetroHDMath.cgRGB255(54, 18, 36), rimCol: RetroHDMath.cgRGB255(255, 204, 224), seed: 4.7)
        drawPlateCoral(bctx, cx: frw * 0.81, cy: frh * 0.64, rx: u * 0.084, ry: u * 0.028, topCol: RetroHDMath.cgRGB255(70, 184, 158), midCol: RetroHDMath.cgRGB255(34, 110, 94), botCol: RetroHDMath.cgRGB255(16, 50, 44), rimCol: RetroHDMath.cgRGB255(200, 248, 234), seed: 6.4)

        // Glowing Zoanthid soft-coral polyp carpets & Giant Tridacna Clam
        drawZoanthidColony(bctx, cx: frw * 0.44, cy: frh * 0.63, rx: u * 0.048, ry: u * 0.024, innerRGB: (255, 224, 96), rimRGB: (240, 108, 34), rng: &cr)
        drawZoanthidColony(bctx, cx: frw * 0.72, cy: frh * 0.74, rx: u * 0.042, ry: u * 0.020, innerRGB: (176, 255, 118), rimRGB: (46, 178, 96), rng: &cr)
        drawTridacnaClam(bctx, cx: frw * 0.40, cy: frh * 0.72, scale: u * 0.066)

        // Foreground coral shelf overhangs for depth occlusion behind distant fish
        drawPlateCoral(fctx, cx: frw * 0.17, cy: frh * 0.59, rx: u * 0.094, ry: u * 0.031, topCol: RetroHDMath.cgRGB255(221, 146, 92), midCol: RetroHDMath.cgRGB255(152, 77, 44), botCol: RetroHDMath.cgRGB255(58, 29, 20), rimCol: RetroHDMath.cgRGB255(250, 224, 198), seed: 2.1)
        drawPlateCoral(fctx, cx: frw * 0.81, cy: frh * 0.64, rx: u * 0.084, ry: u * 0.028, topCol: RetroHDMath.cgRGB255(70, 184, 158), midCol: RetroHDMath.cgRGB255(34, 110, 94), botCol: RetroHDMath.cgRGB255(16, 50, 44), rimCol: RetroHDMath.cgRGB255(200, 248, 234), seed: 6.4)

        // Scattered ivory coral rubble, shells & crimson reef starfish resting on bright sand bed
        for _ in 0..<74 {
            let px = CGFloat(cr.nextUnit()) * frw
            let py = frh * 0.81 + CGFloat(cr.nextUnit()) * (frh * 0.17)
            let prx = u * CGFloat(0.0032 + cr.nextUnit() * 0.0090)
            let pry = prx * CGFloat(0.38 + cr.nextUnit() * 0.28)
            bctx.setFillColor(RetroHDMath.cgRGB255(18, 42, 58, 0.28))
            bctx.fillEllipse(in: CGRect(x: px + 1.2 - prx * 1.12, y: py + pry * 0.55 - pry * 0.85, width: prx * 2.24, height: pry * 1.70))
            let t2 = cr.nextUnit()
            let (c0, c1): (CGColor, CGColor) = t2 < 0.45
                ? (RetroHDMath.cgRGB255(248, 240, 218), RetroHDMath.cgRGB255(156, 143, 116))
                : (t2 < 0.75 ? (RetroHDMath.cgRGB255(207, 219, 224), RetroHDMath.cgRGB255(92, 112, 122))
                             : (RetroHDMath.cgRGB255(230, 184, 156), RetroHDMath.cgRGB255(124, 82, 60)))
            bctx.saveGState()
            bctx.addEllipse(in: CGRect(x: px - prx, y: py - pry, width: prx * 2, height: pry * 2))
            bctx.clip()
            if let pg = RetroHDMath.makeLinearGradient([(0.0, c0), (1.0, c1)]) {
                bctx.drawRadialGradient(pg, startCenter: CGPoint(x: px - prx * 0.3, y: py - pry * 0.35), startRadius: 0, endCenter: CGPoint(x: px, y: py), endRadius: prx * 1.2, options: [.drawsAfterEndLocation])
            }
            bctx.restoreGState()
        }
        drawReefStarfish(bctx, cx: frw * 0.69, cy: frh * 0.90, scale: u * 0.044)

        guard let bgFinal = bctx.makeImage(), let fgFinal = fctx.makeImage() else { return nil }
        let created = ReefLayerCache(bgImage: bgFinal, fgImage: fgFinal, causticW: cw, causticH: ch, causticMask: cmask)
        cacheLock.lock()
        caches[isTropicalReef] = created
        cacheLock.unlock()
        return created
    }

    // MARK: - Live Caustics & Refracted Underwater Ceiling

    private static func renderCausticsImage(_ cache: ReefLayerCache, t: Double) -> CGImage? {
        let cw = cache.causticW, ch = cache.causticH
        let t1 = t * 1.42, t2 = t * 1.08
        for y in 0..<ch {
            let row = y * cw
            let ny = Double(y) / Double(ch)
            let py = pow(max(0.05, ny), 0.72) * 28.0
            let xScale = 0.21 - ny * 0.06
            for x in 0..<cw {
                let m = Double(cache.causticMask[row + x])
                if m < 0.04 {
                    cache.causticWords[row + x] = 0
                    continue
                }
                let px = Double(x) * xScale
                let w1 = sin(px + t1 + sin(py * 1.15 - t2))
                let w2 = cos(py * 1.28 - t1 * 0.78 + cos(px * 0.95 + t2 * 1.12))
                let w3 = sin((px - py) * 0.68 + t2 * 0.9)
                let ridge = 1.0 - min(1.0, abs(w1 + w2 + w3 * 0.45) * 0.62)
                let fil = ridge * ridge * ridge * ridge
                let intensity = fil * m
                let a = min(255, Int(196.0 * intensity))
                // Premultiplied RGBA for CoreGraphics .premultipliedLast
                let af = Double(a) / 255.0
                cache.causticWords[row + x] = RetroPixelBuffer.rgba(
                    Int(min(255.0, 155.0 * intensity) * af),
                    Int(min(255.0, 244.0 * intensity) * af),
                    Int(min(255.0, 255.0 * intensity) * af),
                    a
                )
            }
        }
        return RetroHDMath.makeImage(width: cw, height: ch, words: cache.causticWords, smooth: true)
    }

    private static func renderWaterSurfaceImage(_ cache: ReefLayerCache, t: Double) -> CGImage? {
        let sw = 180, sh = 22
        for y in 0..<sh {
            let ny = Double(y) / Double(sh)
            let fade = (1.0 - ny) * (1.0 - ny)
            for x in 0..<sw {
                let nx = Double(x) / Double(sw)
                let w1 = sin(nx * 26.0 + t * 2.4 + ny * 4.5)
                let w2 = sin(nx * 44.0 - t * 3.1 + cos(nx * 12.0 + t) * 1.8)
                let crest = max(0.0, w1 * 0.55 + w2 * 0.45)
                let spec = crest * crest * crest
                let edgeBand = exp(-pow((ny - 0.35 - w1 * 0.08) * 6.5, 2.0))
                let alpha = RetroHDMath.clamp(fade * 0.42 + spec * fade * 0.55 + edgeBand * 0.38, 0.0, 0.92)
                cache.surfWords[y * sw + x] = RetroPixelBuffer.rgba(
                    Int((145.0 + spec * 110.0) * alpha),
                    Int((226.0 + spec * 29.0) * alpha),
                    Int(255.0 * alpha),
                    Int(alpha * 255.0)
                )
            }
        }
        return RetroHDMath.makeImage(width: sw, height: sh, words: cache.surfWords, smooth: true)
    }

    // MARK: - 10-Species 3D Wet-Shaded Tropical Reef Fish

    private enum FishSpecies {
        case emperor, moorish, bluetang, yellowtang, clownfish, copperband, flame, powderblue, gramma, chromis
    }

    private struct FishSpec {
        let species: FishSpecies
        let z: Double
        let size: CGFloat
        let yBase: Double
        let yAmp: Double
        let speed: Double
        let phase: Double
        let dir: CGFloat
    }

    private static let aquariumFish: [FishSpec] = [
        FishSpec(species: .emperor,    z: 0.96, size: 0.108, yBase: 0.34, yAmp: 0.08, speed: 0.044, phase: 0.12, dir: 1),
        FishSpec(species: .moorish,    z: 0.91, size: 0.102, yBase: 0.47, yAmp: 0.09, speed: 0.050, phase: 0.64, dir: -1),
        FishSpec(species: .bluetang,   z: 0.86, size: 0.094, yBase: 0.27, yAmp: 0.07, speed: 0.062, phase: 0.38, dir: 1),
        FishSpec(species: .yellowtang, z: 0.80, size: 0.086, yBase: 0.58, yAmp: 0.08, speed: 0.056, phase: 0.85, dir: -1),
        FishSpec(species: .clownfish,  z: 0.75, size: 0.066, yBase: 0.67, yAmp: 0.05, speed: 0.046, phase: 0.22, dir: 1),
        FishSpec(species: .copperband, z: 0.71, size: 0.088, yBase: 0.41, yAmp: 0.07, speed: 0.048, phase: 0.51, dir: 1),
        FishSpec(species: .flame,      z: 0.65, size: 0.072, yBase: 0.62, yAmp: 0.06, speed: 0.054, phase: 0.92, dir: -1),
        FishSpec(species: .powderblue, z: 0.60, size: 0.084, yBase: 0.31, yAmp: 0.06, speed: 0.058, phase: 0.08, dir: -1),
        FishSpec(species: .gramma,     z: 0.54, size: 0.062, yBase: 0.71, yAmp: 0.04, speed: 0.052, phase: 0.73, dir: 1),
        FishSpec(species: .clownfish,  z: 0.48, size: 0.058, yBase: 0.56, yAmp: 0.05, speed: 0.042, phase: 0.45, dir: -1),
        FishSpec(species: .yellowtang, z: 0.44, size: 0.072, yBase: 0.38, yAmp: 0.06, speed: 0.046, phase: 0.19, dir: 1),
        FishSpec(species: .bluetang,   z: 0.40, size: 0.070, yBase: 0.51, yAmp: 0.05, speed: 0.052, phase: 0.81, dir: -1),
        FishSpec(species: .chromis,    z: 0.35, size: 0.044, yBase: 0.19, yAmp: 0.035, speed: 0.070, phase: 0.30, dir: 1),
        FishSpec(species: .chromis,    z: 0.33, size: 0.042, yBase: 0.22, yAmp: 0.035, speed: 0.070, phase: 0.33, dir: 1),
        FishSpec(species: .chromis,    z: 0.31, size: 0.040, yBase: 0.17, yAmp: 0.035, speed: 0.070, phase: 0.36, dir: 1),
        FishSpec(species: .chromis,    z: 0.29, size: 0.039, yBase: 0.24, yAmp: 0.035, speed: 0.070, phase: 0.39, dir: 1),
        FishSpec(species: .chromis,    z: 0.27, size: 0.037, yBase: 0.20, yAmp: 0.035, speed: 0.070, phase: 0.42, dir: 1)
    ]

    private static func drawDetailedFish(
        _ cg: CGContext,
        species: FishSpecies,
        L: CGFloat,
        tailWag: CGFloat,
        finWag: CGFloat,
        depthFade: Double,
        causticPulse: Double
    ) {
        let H: CGFloat = switch species {
        case .moorish, .emperor, .copperband: L * 0.72
        case .yellowtang, .powderblue: L * 0.62
        case .clownfish, .gramma, .chromis: L * 0.48
        case .bluetang, .flame: L * 0.56
        }
        let tw = tailWag * L * 0.13
        let fw = finWag * L * 0.05

        cg.saveGState()

        // 1. Tail fin with translucent gradient & radial fin rays
        let (tCol1, tCol2): (CGColor, CGColor) = switch species {
        case .bluetang, .powderblue: (RetroHDMath.cgRGB255(255, 228, 42, 0.94), RetroHDMath.cgRGB255(255, 204, 18, 0.74))
        case .clownfish: (RetroHDMath.cgRGB255(255, 120, 20, 0.94), RetroHDMath.cgRGB255(22, 16, 12, 0.88))
        case .emperor: (RetroHDMath.cgRGB255(250, 184, 34, 0.94), RetroHDMath.cgRGB255(220, 128, 18, 0.68))
        case .moorish: (RetroHDMath.cgRGB255(24, 24, 30, 0.94), RetroHDMath.cgRGB255(18, 18, 24, 0.74))
        case .flame: (RetroHDMath.cgRGB255(248, 72, 24, 0.94), RetroHDMath.cgRGB255(46, 108, 245, 0.78))
        case .copperband: (RetroHDMath.cgRGB255(235, 244, 250, 0.58), RetroHDMath.cgRGB255(190, 215, 232, 0.24))
        case .gramma: (RetroHDMath.cgRGB255(255, 214, 38, 0.94), RetroHDMath.cgRGB255(255, 184, 18, 0.58))
        case .chromis: (RetroHDMath.cgRGB255(92, 238, 224, 0.68), RetroHDMath.cgRGB255(48, 188, 210, 0.24))
        case .yellowtang: (RetroHDMath.cgRGB255(255, 224, 96, 0.86), RetroHDMath.cgRGB255(255, 160, 32, 0.38))
        }

        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: -L * 0.40, y: -H * 0.14))
        if species == .clownfish || species == .flame || species == .emperor {
            tailPath.addCurve(to: CGPoint(x: -L * 0.82, y: tw), control1: CGPoint(x: -L * 0.68, y: -H * 0.44 + tw), control2: CGPoint(x: -L * 0.86, y: -H * 0.30 + tw))
            tailPath.addCurve(to: CGPoint(x: -L * 0.40, y: H * 0.14), control1: CGPoint(x: -L * 0.86, y: H * 0.30 + tw), control2: CGPoint(x: -L * 0.68, y: H * 0.44 + tw))
        } else {
            tailPath.addQuadCurve(to: CGPoint(x: -L * 0.86, y: -H * 0.44 + tw), control: CGPoint(x: -L * 0.64, y: -H * 0.32 + tw * 0.6))
            tailPath.addQuadCurve(to: CGPoint(x: -L * 0.86, y: H * 0.44 + tw), control: CGPoint(x: -L * 0.68, y: tw * 0.7))
            tailPath.addQuadCurve(to: CGPoint(x: -L * 0.40, y: H * 0.14), control: CGPoint(x: -L * 0.64, y: H * 0.32 + tw * 0.6))
        }
        tailPath.closeSubpath()

        cg.saveGState()
        cg.addPath(tailPath)
        cg.clip()
        if let tg = RetroHDMath.makeLinearGradient([(0.0, tCol1), (1.0, tCol2)]) {
            cg.drawLinearGradient(tg, start: CGPoint(x: -L * 0.42, y: 0), end: CGPoint(x: -L * 0.86, y: tw), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.24))
        cg.setLineWidth(max(0.6, L * 0.012))
        for r in -2...2 {
            cg.move(to: CGPoint(x: -L * 0.42, y: CGFloat(r) * H * 0.04))
            cg.addLine(to: CGPoint(x: -L * 0.78, y: CGFloat(r) * H * 0.16 + tw * 0.85))
        }
        cg.strokePath()
        cg.restoreGState()

        // 2. Dorsal & Anal fins (gossamer Moorish Idol filament or clipped rayed translucent fins)
        if species == .moorish {
            let sail = CGMutablePath()
            sail.move(to: CGPoint(x: L * 0.08, y: -H * 0.44))
            sail.addCurve(to: CGPoint(x: -L * 1.42, y: -H * 0.74 + tw * 1.75), control1: CGPoint(x: L * 0.02, y: -H * 0.98), control2: CGPoint(x: -L * 0.50, y: -H * 1.14 + tw * 0.55))
            sail.addCurve(to: CGPoint(x: -L * 0.09, y: -H * 0.38), control1: CGPoint(x: -L * 0.54, y: -H * 1.07 + tw * 0.48), control2: CGPoint(x: -L * 0.06, y: -H * 0.88))
            sail.closeSubpath()
            cg.saveGState()
            cg.addPath(sail)
            cg.clip()
            if let sg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(250, 252, 255, 0.94)), (0.60, RetroHDMath.cgRGB255(242, 248, 255, 0.76)), (1.0, RetroHDMath.cgRGB255(232, 246, 255, 0.20))]) {
                cg.drawLinearGradient(sg, start: CGPoint(x: L * 0.06, y: -H * 0.44), end: CGPoint(x: -L * 1.44, y: -H * 0.68 + tw * 1.7), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()

            cg.setFillColor(RetroHDMath.cgRGB255(18, 22, 32, 0.88))
            cg.beginPath()
            cg.move(to: CGPoint(x: -L * 0.02, y: H * 0.38))
            cg.addQuadCurve(to: CGPoint(x: -L * 0.44, y: H * 0.26 + tw * 0.2), control: CGPoint(x: -L * 0.24, y: H * 0.76 - fw))
            cg.addLine(to: CGPoint(x: -L * 0.32, y: H * 0.14))
            cg.closePath()
            cg.fillPath()
        } else {
            let (df0, df1): (CGColor, CGColor) = switch species {
            case .yellowtang: (RetroHDMath.cgRGB255(255, 228, 42, 0.82), RetroHDMath.cgRGB255(255, 244, 136, 0.32))
            case .bluetang: (RetroHDMath.cgRGB255(24, 96, 226, 0.86), RetroHDMath.cgRGB255(86, 178, 255, 0.38))
            case .powderblue: (RetroHDMath.cgRGB255(255, 224, 48, 0.90), RetroHDMath.cgRGB255(255, 246, 152, 0.42))
            case .emperor: (RetroHDMath.cgRGB255(38, 128, 242, 0.84), RetroHDMath.cgRGB255(128, 224, 255, 0.40))
            case .flame: (RetroHDMath.cgRGB255(42, 102, 244, 0.86), RetroHDMath.cgRGB255(96, 168, 255, 0.38))
            case .clownfish: (RetroHDMath.cgRGB255(244, 114, 20, 0.90), RetroHDMath.cgRGB255(18, 14, 14, 0.82))
            case .gramma: (RetroHDMath.cgRGB255(176, 40, 220, 0.82), RetroHDMath.cgRGB255(232, 148, 255, 0.34))
            default: (RetroHDMath.cgRGB255(154, 232, 242, 0.56), RetroHDMath.cgRGB255(210, 248, 255, 0.18))
            }

            // Dorsal fin (rays strictly clipped inside!)
            let dp = CGMutablePath()
            dp.move(to: CGPoint(x: L * 0.20, y: -H * 0.36))
            dp.addQuadCurve(to: CGPoint(x: -L * 0.42, y: -H * 0.30 + tw * 0.25), control: CGPoint(x: -L * 0.10, y: -H * 0.78 + fw))
            dp.addLine(to: CGPoint(x: -L * 0.34, y: -H * 0.18))
            dp.closeSubpath()
            cg.saveGState()
            cg.addPath(dp)
            cg.clip()
            if let dg = RetroHDMath.makeLinearGradient([(0.0, df0), (1.0, df1)]) {
                cg.drawLinearGradient(dg, start: CGPoint(x: 0, y: -H * 0.34), end: CGPoint(x: 0, y: -H * 0.78), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.24))
            cg.setLineWidth(max(0.5, L * 0.009))
            for r in 0..<6 {
                let fx = L * (0.14 - CGFloat(r) * 0.10)
                cg.move(to: CGPoint(x: fx, y: -H * 0.26))
                cg.addLine(to: CGPoint(x: fx - L * 0.08, y: -H * 0.74 + fw * 0.7))
            }
            cg.strokePath()
            cg.restoreGState()

            // Anal fin
            let ap = CGMutablePath()
            ap.move(to: CGPoint(x: L * 0.04, y: H * 0.34))
            ap.addQuadCurve(to: CGPoint(x: -L * 0.42, y: H * 0.28 + tw * 0.25), control: CGPoint(x: -L * 0.16, y: H * 0.72 - fw))
            ap.addLine(to: CGPoint(x: -L * 0.34, y: H * 0.16))
            ap.closeSubpath()
            cg.saveGState()
            cg.addPath(ap)
            cg.clip()
            if let ag = RetroHDMath.makeLinearGradient([(0.0, df0), (1.0, df1)]) {
                cg.drawLinearGradient(ag, start: CGPoint(x: 0, y: H * 0.34), end: CGPoint(x: 0, y: H * 0.74), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.22))
            cg.setLineWidth(max(0.5, L * 0.009))
            for r in 0..<5 {
                let fx = L * (0.04 - CGFloat(r) * 0.10)
                cg.move(to: CGPoint(x: fx, y: H * 0.24))
                cg.addLine(to: CGPoint(x: fx - L * 0.08, y: H * 0.68 - fw * 0.7))
            }
            cg.strokePath()
            cg.restoreGState()
        }

        // 3. Anatomical fish body silhouette & species markings
        let body = CGMutablePath()
        if species == .copperband || species == .moorish {
            body.move(to: CGPoint(x: L * 0.56, y: 0))
            body.addCurve(to: CGPoint(x: -L * 0.12, y: -H * 0.50), control1: CGPoint(x: L * 0.34, y: -H * 0.14), control2: CGPoint(x: L * 0.14, y: -H * 0.56))
            body.addCurve(to: CGPoint(x: -L * 0.44, y: 0), control1: CGPoint(x: -L * 0.34, y: -H * 0.44), control2: CGPoint(x: -L * 0.42, y: -H * 0.20))
            body.addCurve(to: CGPoint(x: -L * 0.12, y: H * 0.50), control1: CGPoint(x: -L * 0.42, y: H * 0.20), control2: CGPoint(x: -L * 0.34, y: H * 0.44))
            body.addCurve(to: CGPoint(x: L * 0.56, y: 0), control1: CGPoint(x: L * 0.14, y: H * 0.56), control2: CGPoint(x: L * 0.34, y: H * 0.14))
        } else {
            body.move(to: CGPoint(x: L * 0.50, y: 0))
            body.addCurve(to: CGPoint(x: -L * 0.44, y: -H * 0.14), control1: CGPoint(x: L * 0.34, y: -H * 0.48), control2: CGPoint(x: -L * 0.18, y: -H * 0.54))
            body.addQuadCurve(to: CGPoint(x: -L * 0.44, y: H * 0.14), control: CGPoint(x: -L * 0.48, y: 0))
            body.addCurve(to: CGPoint(x: L * 0.50, y: 0), control1: CGPoint(x: -L * 0.18, y: H * 0.54), control2: CGPoint(x: L * 0.34, y: H * 0.48))
        }
        body.closeSubpath()

        cg.saveGState()
        cg.addPath(body)
        cg.clip()

        let bodyRect = CGRect(x: -L, y: -H, width: L * 2, height: H * 2)
        func fillVertGrad(_ stops: [(CGFloat, CGColor)]) {
            if let g = RetroHDMath.makeLinearGradient(stops) {
                cg.drawLinearGradient(g, start: CGPoint(x: 0, y: -H * 0.5), end: CGPoint(x: 0, y: H * 0.5), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
        }

        switch species {
        case .clownfish:
            fillVertGrad([(0.0, RetroHDMath.cgRGB255(255, 164, 50)), (0.52, RetroHDMath.cgRGB255(242, 91, 20)), (1.0, RetroHDMath.cgRGB255(156, 40, 4))])
            for (bx, bw, rot) in [(L * 0.24, L * 0.075, CGFloat(0.16)), (-L * 0.03, L * 0.095, -0.08), (-L * 0.34, L * 0.062, 0.04)] {
                cg.saveGState()
                cg.translateBy(x: bx, y: 0)
                cg.rotate(by: rot)
                cg.setFillColor(RetroHDMath.cgRGB255(22, 18, 16))
                cg.fillEllipse(in: CGRect(x: -bw * 1.24, y: -H * 0.65, width: bw * 2.48, height: H * 1.30))
                cg.setFillColor(RetroHDMath.cgRGB255(244, 248, 252))
                cg.fillEllipse(in: CGRect(x: -bw * 0.90, y: -H * 0.64, width: bw * 1.80, height: H * 1.28))
                cg.restoreGState()
            }

        case .bluetang:
            fillVertGrad([(0.0, RetroHDMath.cgRGB255(56, 152, 255)), (0.5, RetroHDMath.cgRGB255(17, 86, 214)), (1.0, RetroHDMath.cgRGB255(7, 40, 114))])
            cg.setFillColor(RetroHDMath.cgRGB255(11, 17, 28))
            cg.beginPath()
            cg.move(to: CGPoint(x: L * 0.30, y: -H * 0.28))
            cg.addCurve(to: CGPoint(x: -L * 0.44, y: -H * 0.12), control1: CGPoint(x: L * 0.08, y: -H * 0.44), control2: CGPoint(x: -L * 0.22, y: -H * 0.42))
            cg.addLine(to: CGPoint(x: -L * 0.44, y: H * 0.08))
            cg.addCurve(to: CGPoint(x: L * 0.26, y: -H * 0.10), control1: CGPoint(x: -L * 0.20, y: H * 0.06), control2: CGPoint(x: -L * 0.04, y: -H * 0.14))
            cg.closePath()
            cg.fillPath()
            cg.setFillColor(RetroHDMath.cgRGB255(27, 110, 243))
            cg.fillEllipse(in: CGRect(x: -L * 0.19, y: -H * 0.28, width: L * 0.26, height: H * 0.24))
            cg.setFillColor(RetroHDMath.cgRGB255(255, 224, 38))
            cg.beginPath()
            cg.move(to: CGPoint(x: -L * 0.22, y: 0))
            cg.addLine(to: CGPoint(x: -L * 0.46, y: -H * 0.16))
            cg.addLine(to: CGPoint(x: -L * 0.46, y: H * 0.16))
            cg.closePath()
            cg.fillPath()

        case .yellowtang:
            fillVertGrad([(0.0, RetroHDMath.cgRGB255(255, 244, 104)), (0.52, RetroHDMath.cgRGB255(255, 208, 20)), (1.0, RetroHDMath.cgRGB255(196, 136, 4))])
            cg.setFillColor(RetroHDMath.cgRGB255(255, 255, 255))
            cg.fill(CGRect(x: -L * 0.42, y: -H * 0.025, width: L * 0.09, height: H * 0.05))

        case .moorish:
            cg.setFillColor(RetroHDMath.cgRGB255(244, 246, 250))
            cg.fill(bodyRect)
            if let gg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(245, 246, 248)), (0.5, RetroHDMath.cgRGB255(255, 216, 66)), (1.0, RetroHDMath.cgRGB255(232, 168, 24))]) {
                cg.saveGState()
                cg.clip(to: CGRect(x: -L * 0.45, y: -H, width: L * 0.42, height: H * 2))
                cg.drawLinearGradient(gg, start: CGPoint(x: -L * 0.08, y: 0), end: CGPoint(x: -L * 0.44, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                cg.restoreGState()
            }
            cg.setFillColor(RetroHDMath.cgRGB255(20, 22, 30))
            cg.fill(CGRect(x: L * 0.08, y: -H, width: L * 0.24, height: H * 2))
            cg.fill(CGRect(x: -L * 0.30, y: -H, width: L * 0.17, height: H * 2))
            cg.setFillColor(RetroHDMath.cgRGB255(255, 138, 24))
            cg.fillEllipse(in: CGRect(x: L * 0.32, y: -H * 0.11, width: L * 0.20, height: H * 0.18))

        case .emperor:
            fillVertGrad([(0.0, RetroHDMath.cgRGB255(36, 102, 224)), (0.5, RetroHDMath.cgRGB255(16, 61, 166)), (1.0, RetroHDMath.cgRGB255(9, 33, 94))])
            cg.setStrokeColor(RetroHDMath.cgRGB255(255, 216, 59))
            cg.setLineWidth(max(1.2, H * 0.048))
            for s in -4...4 {
                let sy = CGFloat(s) * H * 0.11
                cg.move(to: CGPoint(x: L * 0.14, y: sy))
                cg.addQuadCurve(to: CGPoint(x: -L * 0.46, y: CGFloat(s) * H * 0.08 - H * 0.09), control: CGPoint(x: -L * 0.12, y: CGFloat(s) * H * 0.095 - H * 0.06))
            }
            cg.strokePath()
            cg.setFillColor(RetroHDMath.cgRGB255(10, 18, 40))
            cg.fill(CGRect(x: L * 0.18, y: -H * 0.5, width: L * 0.16, height: H))
            cg.setStrokeColor(RetroHDMath.cgRGB255(72, 224, 255))
            cg.setLineWidth(max(1, L * 0.02))
            cg.move(to: CGPoint(x: L * 0.18, y: -H * 0.5))
            cg.addLine(to: CGPoint(x: L * 0.18, y: H * 0.5))
            cg.strokePath()

        case .copperband:
            fillVertGrad([(0.0, RetroHDMath.cgRGB255(255, 255, 255)), (0.6, RetroHDMath.cgRGB255(220, 232, 242)), (1.0, RetroHDMath.cgRGB255(155, 178, 196))])
            for bx in [CGFloat(0.24), 0.05, -0.14, -0.34] {
                cg.setFillColor(RetroHDMath.cgRGB255(58, 34, 16))
                cg.fill(CGRect(x: L * (bx - 0.055), y: -H, width: L * 0.11, height: H * 2))
                cg.setFillColor(RetroHDMath.cgRGB255(230, 136, 40))
                cg.fill(CGRect(x: L * (bx - 0.042), y: -H, width: L * 0.084, height: H * 2))
            }
            let ox = -L * 0.18, oy = -H * 0.18
            cg.setFillColor(RetroHDMath.cgRGB255(255, 255, 255))
            cg.fillEllipse(in: CGRect(x: ox - L * 0.072, y: oy - L * 0.072, width: L * 0.144, height: L * 0.144))
            cg.setFillColor(RetroHDMath.cgRGB255(16, 18, 24))
            cg.fillEllipse(in: CGRect(x: ox - L * 0.052, y: oy - L * 0.052, width: L * 0.104, height: L * 0.104))

        case .flame:
            fillVertGrad([(0.0, RetroHDMath.cgRGB255(255, 120, 28)), (0.45, RetroHDMath.cgRGB255(240, 54, 20)), (1.0, RetroHDMath.cgRGB255(166, 18, 12))])
            cg.setFillColor(RetroHDMath.cgRGB255(18, 12, 16, 0.78))
            for b in 0..<5 {
                let bx = L * (0.16 - CGFloat(b) * 0.11)
                cg.fillEllipse(in: CGRect(x: bx - L * 0.028, y: -H * 0.46, width: L * 0.056, height: H * 0.84))
            }

        case .powderblue:
            fillVertGrad([(0.0, RetroHDMath.cgRGB255(142, 226, 255)), (0.5, RetroHDMath.cgRGB255(62, 184, 240)), (1.0, RetroHDMath.cgRGB255(30, 116, 173))])
            cg.setFillColor(RetroHDMath.cgRGB255(16, 20, 28))
            cg.fillEllipse(in: CGRect(x: L * 0.12, y: -H * 0.46, width: L * 0.44, height: H * 0.76))
            cg.setFillColor(RetroHDMath.cgRGB255(255, 255, 255))
            cg.fill(CGRect(x: L * 0.14, y: H * 0.14, width: L * 0.24, height: H * 0.14))

        case .gramma:
            if let g = RetroHDMath.makeLinearGradient([
                (0.0, RetroHDMath.cgRGB255(184, 36, 230)), (0.46, RetroHDMath.cgRGB255(154, 24, 214)),
                (0.58, RetroHDMath.cgRGB255(255, 158, 24)), (1.0, RetroHDMath.cgRGB255(255, 224, 38))
            ]) {
                cg.drawLinearGradient(g, start: CGPoint(x: L * 0.5, y: 0), end: CGPoint(x: -L * 0.45, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }

        case .chromis:
            fillVertGrad([(0.0, RetroHDMath.cgRGB255(122, 255, 236)), (0.45, RetroHDMath.cgRGB255(40, 212, 200)), (1.0, RetroHDMath.cgRGB255(28, 120, 154))])
        }

        // 3D cylindrical volume shading + wet overhead caustic shimmer + warm coral-sand belly bounce light!
        if let vol = RetroHDMath.makeLinearGradient([
            (0.0, RetroHDMath.cgRGBA(1, 1, 1, 0.36 + causticPulse * 0.28)),
            (0.24, RetroHDMath.cgRGB255(220, 248, 255, 0.12 + causticPulse * 0.10)),
            (0.55, RetroHDMath.cgRGB255(0, 14, 34, 0.04)),
            (0.84, RetroHDMath.cgRGB255(2, 16, 36, 0.44)),
            (1.0, RetroHDMath.cgRGB255(210, 204, 168, 0.22))
        ]) {
            cg.drawLinearGradient(vol, start: CGPoint(x: 0, y: -H * 0.56), end: CGPoint(x: 0, y: H * 0.56), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }

        // Wet specular flank sheen
        if let sp = RetroHDMath.makeLinearGradient([
            (0.0, RetroHDMath.cgRGBA(1, 1, 1, 0.22 + causticPulse * 0.16)),
            (1.0, RetroHDMath.cgRGBA(1, 1, 1, 0.0))
        ]) {
            cg.saveGState()
            cg.translateBy(x: L * 0.02, y: -H * 0.20)
            cg.scaleBy(x: 1.0, y: (H * 0.14) / max(1, L * 0.34))
            cg.drawRadialGradient(sp, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: L * 0.34, options: [])
            cg.restoreGState()
        }

        // Subtle iridescent scale shimmer arcs + gill operculum
        cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.09))
        cg.setLineWidth(max(0.5, L * 0.008))
        for sx in -3...2 {
            cg.addArc(center: CGPoint(x: CGFloat(sx) * L * 0.11, y: 0), radius: H * 0.25, startAngle: -0.68, endAngle: 0.68, clockwise: false)
            cg.strokePath()
        }
        cg.setStrokeColor(RetroHDMath.cgRGB255(0, 14, 32, 0.34))
        cg.setLineWidth(max(0.7, L * 0.014))
        cg.addArc(center: CGPoint(x: L * 0.16, y: 0), radius: H * 0.25, startAngle: .pi * 0.68, endAngle: .pi * 1.32, clockwise: false)
        cg.strokePath()

        if depthFade > 0.02 {
            cg.setFillColor(RetroHDMath.cgRGB255(6, 62, 108, depthFade))
            cg.fill(bodyRect)
        }
        cg.restoreGState()

        // Fluttering translucent pectoral fin
        cg.saveGState()
        cg.translateBy(x: L * 0.09, y: H * 0.09)
        cg.rotate(by: 0.24 + finWag * 0.42)
        cg.setFillColor(RetroHDMath.cgRGB255(225, 248, 255, 0.34))
        cg.beginPath()
        cg.move(to: .zero)
        cg.addQuadCurve(to: CGPoint(x: -L * 0.21, y: H * 0.14), control: CGPoint(x: -L * 0.16, y: -H * 0.10))
        cg.addQuadCurve(to: .zero, control: CGPoint(x: -L * 0.08, y: H * 0.18))
        cg.closePath()
        cg.fillPath()
        cg.restoreGState()

        // Smaller realistic anatomical metallic iridescent fish eye
        let ex: CGFloat = (species == .copperband || species == .moorish) ? L * 0.25 : L * 0.28
        let ey = -H * 0.10
        let er = max(1.5, L * 0.044)
        cg.setFillColor(RetroHDMath.cgRGB255(4, 10, 18, 0.55))
        cg.fillEllipse(in: CGRect(x: ex - er * 1.18, y: ey - er * 1.18, width: er * 2.36, height: er * 2.36))
        cg.saveGState()
        cg.addEllipse(in: CGRect(x: ex - er, y: ey - er, width: er * 2, height: er * 2))
        cg.clip()
        if let iris = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(242, 228, 170)), (0.68, RetroHDMath.cgRGB255(184, 156, 76)), (1.0, RetroHDMath.cgRGB255(58, 50, 28))]) {
            cg.drawRadialGradient(iris, startCenter: CGPoint(x: ex - er * 0.2, y: ey - er * 0.2), startRadius: 0, endCenter: CGPoint(x: ex, y: ey), endRadius: er, options: [.drawsAfterEndLocation])
        }
        cg.restoreGState()
        cg.setFillColor(RetroHDMath.cgRGB255(6, 8, 13))
        cg.fillEllipse(in: CGRect(x: ex + er * 0.10 - er * 0.58, y: ey - er * 0.58, width: er * 1.16, height: er * 1.16))
        let gl = max(0.7, er * 0.24)
        cg.setFillColor(RetroHDMath.cgRGBA(1, 1, 1, 0.92))
        cg.fillEllipse(in: CGRect(x: ex - er * 0.26 - gl, y: ey - er * 0.28 - gl, width: gl * 2, height: gl * 2))

        cg.restoreGState()
    }

    // MARK: - Swaying Sea-Grass, Plush Anemones & Glass Bubbles

    private static func drawTaperedKelpBlade(
        _ cg: CGContext,
        bx: CGFloat, by: CGFloat, bh: CGFloat, baseW: CGFloat,
        sway1: CGFloat, sway2: CGFloat, alpha: Double
    ) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: bx - baseW * 0.5, y: by))
        p.addCurve(to: CGPoint(x: bx + sway2, y: by - bh),
                   control1: CGPoint(x: bx - baseW * 0.42 + sway1, y: by - bh * 0.36),
                   control2: CGPoint(x: bx - baseW * 0.18 - sway1 * 0.3, y: by - bh * 0.74))
        p.addCurve(to: CGPoint(x: bx + baseW * 0.5, y: by),
                   control1: CGPoint(x: bx + baseW * 0.18 - sway1 * 0.3, y: by - bh * 0.74),
                   control2: CGPoint(x: bx + baseW * 0.42 + sway1, y: by - bh * 0.36))
        p.closeSubpath()

        cg.saveGState()
        cg.addPath(p)
        cg.clip()
        if let g = RetroHDMath.makeLinearGradient([
            (0.0, RetroHDMath.cgRGB255(14, 72, 38, alpha * 0.95)),
            (0.55, RetroHDMath.cgRGB255(38, 146, 68, alpha * 0.85)),
            (1.0, RetroHDMath.cgRGB255(132, 224, 118, alpha * 0.72))
        ]) {
            cg.drawLinearGradient(g, start: CGPoint(x: bx, y: by), end: CGPoint(x: bx + sway2, y: by - bh), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()

        cg.setStrokeColor(RetroHDMath.cgRGB255(182, 248, 162, alpha * 0.28))
        cg.setLineWidth(max(0.6, baseW * 0.14))
        cg.move(to: CGPoint(x: bx, y: by))
        cg.addCurve(to: CGPoint(x: bx + sway2, y: by - bh),
                    control1: CGPoint(x: bx + sway1, y: by - bh * 0.36),
                    control2: CGPoint(x: bx - sway1 * 0.3, y: by - bh * 0.74))
        cg.strokePath()
    }

    private static func drawSwayingAnemone(
        _ cg: CGContext,
        cx: CGFloat, cy: CGFloat, scale: CGFloat,
        t: Double, phase: Double,
        baseRGB: (Int, Int, Int), tipRGB: (Int, Int, Int)
    ) {
        let baseCol = RetroHDMath.cgRGB255(baseRGB.0, baseRGB.1, baseRGB.2)
        let tipCol = RetroHDMath.cgRGB255(tipRGB.0, tipRGB.1, tipRGB.2)

        cg.setFillColor(RetroHDMath.cgRGB255(2, 10, 22, 0.52))
        cg.fillEllipse(in: CGRect(x: cx - scale * 0.64, y: cy + scale * 0.0, width: scale * 1.28, height: scale * 0.48))

        if let halo = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(tipRGB.0, tipRGB.1, tipRGB.2, 0.22)), (1.0, RetroHDMath.cgRGBA(0, 0, 0, 0))]) {
            cg.drawRadialGradient(halo, startCenter: CGPoint(x: cx, y: cy - scale * 0.26), startRadius: 0, endCenter: CGPoint(x: cx, y: cy - scale * 0.26), endRadius: scale * 1.45, options: [])
        }

        func drawLayer(_ count: Int, _ depthMul: CGFloat, _ alpha: CGFloat) {
            cg.saveGState()
            cg.setAlpha(alpha)
            cg.setLineCap(.round)
            for i in 0..<count {
                let f = (Double(i) / Double(count - 1)) - 0.5
                let baseAngle = -.pi * 0.5 + f * 2.35
                let len = scale * depthMul * CGFloat(0.68 + 0.34 * sin(Double(i) * 2.9 + phase))
                let sway = sin(t * 1.7 + Double(i) * 0.58 + phase) * 0.32
                let sx = cx + CGFloat(f) * scale * 0.70
                let sy = cy + CGFloat(abs(f)) * scale * 0.14
                let mx = sx + CGFloat(cos(baseAngle + sway * 0.55)) * len * 0.56
                let my = sy + CGFloat(sin(baseAngle + sway * 0.55)) * len * 0.56
                let ex = sx + CGFloat(cos(baseAngle + sway)) * len
                let ey = sy + CGFloat(sin(baseAngle + sway)) * len

                cg.setStrokeColor(i % 2 == 0 ? tipCol : baseCol)
                cg.setLineWidth(max(1.5, scale * 0.085 * depthMul))
                cg.move(to: CGPoint(x: sx, y: sy))
                cg.addQuadCurve(to: CGPoint(x: ex, y: ey), control: CGPoint(x: mx, y: my))
                cg.strokePath()

                let br = max(1.4, scale * 0.068 * depthMul)
                cg.setFillColor(tipCol)
                cg.fillEllipse(in: CGRect(x: ex - br, y: ey - br, width: br * 2, height: br * 2))
            }
            cg.restoreGState()
        }

        drawLayer(16, 1.08, 0.58)
        cg.setFillColor(RetroHDMath.cgRGB255(baseRGB.0 / 2, baseRGB.1 / 2, baseRGB.2 / 2, 0.88))
        cg.fillEllipse(in: CGRect(x: cx - scale * 0.46, y: cy - scale * 0.10, width: scale * 0.92, height: scale * 0.44))
        drawLayer(22, 0.90, 0.96)
    }

    private static func drawGlassBubble(_ cg: CGContext, x: CGFloat, y: CGFloat, r: CGFloat) {
        cg.saveGState()
        cg.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        cg.clip()
        if let g = RetroHDMath.makeLinearGradient([
            (0.0, RetroHDMath.cgRGBA(1, 1, 1, 0.56)),
            (0.38, RetroHDMath.cgRGB255(180, 240, 255, 0.16)),
            (0.84, RetroHDMath.cgRGB255(92, 204, 240, 0.26)),
            (1.0, RetroHDMath.cgRGB255(218, 250, 255, 0.68))
        ]) {
            cg.drawRadialGradient(g, startCenter: CGPoint(x: x - r * 0.35, y: y - r * 0.35), startRadius: r * 0.08, endCenter: CGPoint(x: x, y: y), endRadius: r, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()

        let sr = max(0.8, r * 0.26)
        cg.setFillColor(RetroHDMath.cgRGBA(1, 1, 1, 0.92))
        cg.fillEllipse(in: CGRect(x: x - r * 0.34 - sr, y: y - r * 0.34 - sr * 0.7, width: sr * 2, height: sr * 1.4))
    }

    // MARK: - Main Frame Render (60 FPS Locked)

    static func draw(
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        isTropicalReef: Bool
    ) {
        guard let cache = getOrBuildCache(isTropicalReef: isTropicalReef) else { return }
        let t = elapsed * 11.5 // StarfieldClock runs at 0.10/sec -> ~1.15 rad/sec
        let w = size.width, h = size.height
        let u = min(w, h)
        let dMul = density.scaleFactor

        let causticImg = renderCausticsImage(cache, t: t)
        let surfImg = renderWaterSurfaceImage(cache, t: t)

        context.withCGContext { cg in
            cg.setShouldAntialias(true)
            let fullRect = CGRect(origin: .zero, size: size)

            // 1. Blit cached photorealistic 3D coral reef backdrop
            RetroHDMath.drawImageTopDown(cg, cache.bgImage, in: fullRect, smooth: true)

            // 2. Live shimmering sunlight caustic filaments projected onto coral sand & rock ledges
            if let causticImg {
                cg.saveGState()
                cg.setBlendMode(.plusLighter)
                cg.setAlpha(0.54)
                RetroHDMath.drawImageTopDown(cg, causticImg, in: fullRect, smooth: true)
                cg.restoreGState()
            }

            // 3. Soft feathered volumetric god-rays (smooth horizontal bell curve — zero hard edges)
            cg.saveGState()
            cg.setBlendMode(.screen)
            for i in 0..<6 {
                let bx = w * (0.14 + CGFloat(i) * 0.145) + CGFloat(sin(t * (0.38 + Double(i % 3) * 0.12) + Double(i) * 1.6)) * w * 0.05
                let beamW = w * CGFloat(0.14 + Double(i % 2) * 0.06)
                let intensity = 0.075 + 0.055 * (0.5 + 0.5 * sin(t * 0.95 + Double(i) * 1.9))
                cg.saveGState()
                cg.translateBy(x: bx, y: 0)
                cg.concatenate(CGAffineTransform(a: 1, b: 0, c: 0.14, d: 1, tx: 0, ty: 0))
                let beamRect = CGRect(x: -beamW * 0.5, y: 0, width: beamW, height: h * 0.86)
                cg.clip(to: beamRect)
                if let hg = RetroHDMath.makeLinearGradient([
                    (0.0, RetroHDMath.cgRGB255(110, 238, 255, 0.0)),
                    (0.28, RetroHDMath.cgRGB255(110, 238, 255, intensity * 0.48)),
                    (0.50, RetroHDMath.cgRGB255(176, 248, 255, intensity)),
                    (0.72, RetroHDMath.cgRGB255(110, 238, 255, intensity * 0.48)),
                    (1.0, RetroHDMath.cgRGB255(110, 238, 255, 0.0))
                ]) {
                    cg.drawLinearGradient(hg, start: CGPoint(x: -beamW * 0.5, y: 0), end: CGPoint(x: beamW * 0.5, y: 0), options: [])
                }
                cg.restoreGState()
            }
            cg.restoreGState()

            // 4. Asymmetric swaying sea-grass / kelp stands & staggered luminous Sea Anemones
            let kelpStands: [(x: CGFloat, h: CGFloat, y: CGFloat)] = [
                (0.04, 0.29, 0.85), (0.08, 0.24, 0.84), (0.115, 0.18, 0.83),
                (0.92, 0.22, 0.85), (0.955, 0.17, 0.86)
            ]
            for (k, ks) in kelpStands.enumerated() {
                let kx = ks.x * w
                let kh = h * ks.h
                let baseY = h * ks.y
                cg.setFillColor(RetroHDMath.cgRGB255(8, 28, 32, 0.36))
                cg.fillEllipse(in: CGRect(x: kx - u * 0.026, y: baseY - u * 0.003, width: u * 0.052, height: u * 0.014))
                for b in -2...2 {
                    let bx = kx + CGFloat(b) * u * 0.008
                    let bh = kh * CGFloat(1.0 - Double(abs(b)) * 0.16)
                    let sw1 = CGFloat(sin(t * 1.35 + Double(k) * 1.4 + Double(b) * 0.6)) * u * 0.020
                    let sw2 = CGFloat(sin(t * 1.35 + Double(k) * 1.4 + Double(b) * 0.6 + 1.3)) * u * 0.042
                    drawTaperedKelpBlade(cg, bx: bx, by: baseY, bh: bh, baseW: u * (b == 0 ? 0.013 : 0.009), sway1: sw1, sway2: sw2, alpha: b == 0 ? 0.82 : 0.64)
                }
            }
            drawSwayingAnemone(cg, cx: w * 0.145, cy: h * 0.725, scale: u * 0.058, t: t, phase: 0.4, baseRGB: (156, 36, 104), tipRGB: (255, 146, 224))
            drawSwayingAnemone(cg, cx: w * 0.882, cy: h * 0.692, scale: u * 0.048, t: t, phase: 2.1, baseRGB: (28, 126, 102), tipRGB: (126, 255, 218))

            // 5. Depth-sorted 10-species 3D tropical fish with 3D patrol turning & Montipora occlusion
            let activeCount = max(8, min(aquariumFish.count, Int(round(Double(aquariumFish.count) * dMul))))
            let activeFish = aquariumFish.prefix(activeCount).sorted { $0.z < $1.z }
            var drewFg = false

            for f in activeFish {
                if !drewFg && f.z >= 0.68 {
                    RetroHDMath.drawImageTopDown(cg, cache.fgImage, in: fullRect, smooth: true)
                    drewFg = true
                }
                let fx: CGFloat
                let fy: CGFloat
                let headingScale: CGFloat
                let pitch: CGFloat
                let tailRate: Double

                if f.z >= 0.70 && f.species != .chromis {
                    // Hero foreground fish patrol inside the tank and execute 3D cosine-foreshortened turns
                    let omega = f.speed * 4.4
                    let theta = t * omega + f.phase * .pi * 2.0
                    let nx = 0.50 + sin(theta) * 0.41
                    let dxDt = cos(theta) * 0.41 * omega
                    fx = CGFloat(nx) * w
                    let yWave = sin(theta * 1.65 + f.phase * 5.0) * f.yAmp + cos(t * 0.55 + f.phase * 9.0) * (f.yAmp * 0.35)
                    fy = CGFloat(f.yBase + yWave) * h
                    let dyDt = cos(theta * 1.65 + f.phase * 5.0) * f.yAmp * omega * 1.65
                    let turnCos = cos(theta)
                    let sign: CGFloat = turnCos >= 0 ? 1.0 : -1.0
                    let yawForeshorten = CGFloat(0.28 + 0.72 * abs(turnCos))
                    headingScale = sign * yawForeshorten
                    pitch = CGFloat(RetroHDMath.clamp(dyDt / max(0.08, abs(dxDt) + 0.14) * 0.24, -0.22, 0.22))
                    tailRate = 5.4 + (1.0 - abs(turnCos)) * 3.8 + f.speed * 22.0
                } else {
                    let rawProg = (t * f.speed + f.phase).truncatingRemainder(dividingBy: 1.36)
                    let prog = (rawProg < 0 ? rawProg + 1.36 : rawProg) - 0.18
                    fx = CGFloat(f.dir > 0 ? prog : 1.0 - prog) * w
                    let yWave = sin(t * (0.72 + f.speed * 4.5) + f.phase * 12.0) * f.yAmp
                        + cos(t * 0.42 + f.phase * 7.0) * (f.yAmp * 0.35)
                    fy = CGFloat(f.yBase + yWave) * h
                    let dyDt = cos(t * (0.72 + f.speed * 4.5) + f.phase * 12.0) * f.yAmp * (0.72 + f.speed * 4.5)
                    headingScale = f.dir
                    pitch = CGFloat(RetroHDMath.clamp(dyDt * 0.68, -0.22, 0.22))
                    tailRate = 5.0 + f.speed * 26.0
                }

                let scaleZ = CGFloat(0.56 + f.z * 0.56)
                let fishLen = u * f.size * scaleZ
                let tailWag = CGFloat(sin(t * tailRate + f.phase * 15.0))
                let finWag = CGFloat(sin(t * (6.6 + f.speed * 22.0) + f.phase * 11.0 + 1.1))
                let causticPulse = 0.5 + 0.5 * sin(Double(fx) * 0.018 + t * 2.4 + Double(fy) * 0.01)

                // Soft underwater cast shadow onto sunlit coral sand floor
                if fy > h * 0.44 {
                    let heightAbove = max(0.05, 0.88 - Double(fy / h))
                    let sAlpha = RetroHDMath.clamp(0.28 * (1.0 - heightAbove * 1.8) * f.z, 0.0, 0.26)
                    if sAlpha > 0.02 {
                        cg.setFillColor(RetroHDMath.cgRGB255(4, 16, 30, sAlpha))
                        let sy = h * 0.87 + CGFloat(1.0 - f.z) * h * 0.03
                        let sw = fishLen * 0.84 * max(0.35, abs(headingScale))
                        cg.fillEllipse(in: CGRect(x: fx + u * 0.014 - sw * 0.5, y: sy - fishLen * 0.085, width: sw, height: fishLen * 0.17))
                    }
                }

                cg.saveGState()
                cg.translateBy(x: fx, y: fy)
                cg.scaleBy(x: headingScale, y: 1.0)
                cg.rotate(by: pitch)
                drawDetailedFish(cg, species: f.species, L: fishLen, tailWag: tailWag, finWag: finWag, depthFade: (1.0 - f.z) * 0.34, causticPulse: causticPulse)
                cg.restoreGState()
            }
            if !drewFg {
                RetroHDMath.drawImageTopDown(cg, cache.fgImage, in: fullRect, smooth: true)
            }

            // 6. Glass-refraction rising airstone bubbles + floating sunlit plankton motes
            let bubbleCount = Int(round(32.0 * dMul))
            let airstoneCut = Int(round(Double(bubbleCount) * 0.68))
            for i in 0..<bubbleCount {
                let isAirstone = i < airstoneCut
                let spd = isAirstone ? (0.16 + Double(i % 7) * 0.024) : (0.10 + Double(i % 5) * 0.018)
                let rawLife = (t * spd + Double(i) * 0.073).truncatingRemainder(dividingBy: 1.0)
                let life = rawLife < 0 ? rawLife + 1.0 : rawLife
                let by = h * CGFloat(0.87 - life * 0.83)
                let wobble = CGFloat(sin(t * 3.6 + Double(i) * 1.4 + life * 9.0)) * u * CGFloat(0.008 + life * 0.016)
                let bx = (isAirstone ? w * 0.80 : w * CGFloat(0.08 + Double((i * 37) % 84) * 0.01)) + wobble
                let br = u * CGFloat(isAirstone ? (0.0035 + Double(i % 4) * 0.0022 + life * 0.003) : (0.003 + Double(i % 3) * 0.002))
                drawGlassBubble(cg, x: bx, y: by, r: max(1.8, br))
            }

            cg.setFillColor(RetroHDMath.cgRGB255(210, 250, 255, 0.34))
            for m in 0..<28 {
                let rawMx = (Double(m) * 0.193 + t * 0.007 * (m % 2 == 1 ? 1.0 : -1.0)).truncatingRemainder(dividingBy: 1.0)
                let mx = CGFloat(rawMx < 0 ? rawMx + 1.0 : rawMx) * w
                let rawMy = (Double(m) * 0.317 + sin(t * 0.6 + Double(m)) * 0.02).truncatingRemainder(dividingBy: 0.82)
                let my = CGFloat(rawMy < 0 ? rawMy + 0.82 : rawMy) * h
                let mr = CGFloat(0.8 + Double(m % 3) * 0.5)
                cg.fillEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2))
            }

            // 7. Shimmering refracted underwater water ceiling
            if let surfImg {
                cg.saveGState()
                cg.setBlendMode(.screen)
                RetroHDMath.drawImageTopDown(cg, surfImg, in: CGRect(x: 0, y: 0, width: w, height: h * 0.085), smooth: true)
                cg.restoreGState()
            }

            // 8. Subtle curved glass edge vignette + optional CRT palette tint
            if let vig = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGBA(0, 0, 0, 0)), (1.0, RetroHDMath.cgRGB255(1, 8, 18, 0.44))]) {
                cg.drawRadialGradient(vig, startCenter: CGPoint(x: w * 0.5, y: h * 0.48), startRadius: u * 0.36, endCenter: CGPoint(x: w * 0.5, y: h * 0.5), endRadius: max(w, h) * 0.78, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }
}
