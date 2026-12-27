import SwiftUI

/// X11 / XScreenSaver / SGI IRIX / NeXTSTEP / BeOS Screensavers (14 modes)
enum RetroWorkstation {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        switch mode {
        case .x11Boids: drawBoids(&context, size, elapsed, density, palette)
        case .x11Substrate: drawSubstrate(&context, size, elapsed, density, palette)
        case .x11Truchet: drawTruchet(&context, size, elapsed, density, palette)
        case .x11Penrose: drawPenrose(&context, size, elapsed, density, palette)
        case .x11Pyro: drawPyro(&context, size, elapsed, density, palette)
        case .x11Rorschach: drawRorschach(&context, size, elapsed, density, palette)
        case .x11Coral: drawCoral(&context, size, elapsed, density, palette)
        case .x11GLMatrix: drawGLMatrix(&context, size, elapsed, density, palette)
        case .x11Voronoi: drawVoronoi(&context, size, elapsed, density, palette)
        case .sgiGears: drawGears(&context, size, elapsed, palette)
        case .sgiAtlantis: drawAtlantis(&context, size, elapsed, density, palette)
        case .sgiHypercube: drawHypercube(&context, size, elapsed, palette)
        case .nextSwirl: drawNextCube(&context, size, elapsed, palette)
        case .beosTeapot: drawBeOSTeapot(&context, size, elapsed, palette)
        default: break
        }
    }

    // 1. Flocking Boids (XScreenSaver)
    private static func drawBoids(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let count = density == .low ? 30 : (density == .normal ? 54 : 80)
        let leaderX = w * (0.5 + 0.34 * CGFloat(sin(t * 2.4)))
        let leaderY = h * (0.5 + 0.32 * CGFloat(cos(t * 3.1)))
        for i in 0..<count {
            let di = Double(i)
            let lag = di * 0.045
            let bx = w * (0.5 + 0.34 * CGFloat(sin((t - lag * 0.25) * 2.4 + sin(di) * 0.3))) + CGFloat(cos(t * 7.0 + di * 1.9)) * 42
            let by = h * (0.5 + 0.32 * CGFloat(cos((t - lag * 0.25) * 3.1 + cos(di) * 0.3))) + CGFloat(sin(t * 6.0 + di * 2.3)) * 34
            let ang = atan2(Double(leaderY - by), Double(leaderX - bx))
            var tri = Path()
            tri.move(to: CGPoint(x: bx + CGFloat(cos(ang)) * 10, y: by + CGFloat(sin(ang)) * 10))
            tri.addLine(to: CGPoint(x: bx + CGFloat(cos(ang + 2.5)) * 7, y: by + CGFloat(sin(ang + 2.5)) * 7))
            tri.addLine(to: CGPoint(x: bx + CGFloat(cos(ang - 2.5)) * 7, y: by + CGFloat(sin(ang - 2.5)) * 7))
            tri.closeSubpath()
            ctx.fill(tri, with: .color(pal.shaded(index: i % 6, intensity: 0.92)))
        }
    }

    // 2. Substrate (Jared Tarbell / XScreenSaver — growing crystalline urban crack lines)
    private static func drawSubstrate(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let lines = density == .low ? 28 : (density == .normal ? 48 : 72)
        let prog = (t * 2.2).truncatingRemainder(dividingBy: 1.0)
        var rng = RetroRNG(seed: 0x50B5_78A7)
        for i in 0..<lines {
            let x0 = CGFloat(rng.nextUnit()) * w
            let y0 = CGFloat(rng.nextUnit()) * h
            let ang = Double(rng.nextInt(8)) * (.pi / 4.0) + (rng.nextUnit() - 0.5) * 0.14
            let maxLen = CGFloat(120 + rng.nextUnit() * 340) * CGFloat(min(1.0, prog * 1.5))
            var p = Path()
            p.move(to: CGPoint(x: x0, y: y0))
            p.addLine(to: CGPoint(x: x0 + CGFloat(cos(ang)) * maxLen, y: y0 + CGFloat(sin(ang)) * maxLen))
            ctx.stroke(p, with: .color(pal.shaded(index: i % 6, intensity: 0.85).opacity(0.72)), lineWidth: 1.4)
        }
    }

    // 3. Truchet Tiles (XScreenSaver — animated interlocking quarter-circle mosaic)
    private static func drawTruchet(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cell: CGFloat = density == .low ? 64 : (density == .normal ? 48 : 36)
        let cols = Int(ceil(size.width / cell))
        let rows = Int(ceil(size.height / cell))
        let flipPhase = Int(t * 2.0)
        var p1 = Path(), p2 = Path()
        for r in 0..<rows {
            for c in 0..<cols {
                let x = CGFloat(c) * cell, y = CGFloat(r) * cell
                let orient = ((r * 17 ^ c * 31 ^ (flipPhase &+ (r + c) / 3)) & 1) == 0
                let target = ((r + c) & 1) == 0 ? 0 : 1
                var arc = Path()
                if orient {
                    arc.addArc(center: CGPoint(x: x, y: y), radius: cell * 0.5, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
                    arc.move(to: CGPoint(x: x + cell, y: y + cell * 0.5))
                    arc.addArc(center: CGPoint(x: x + cell, y: y + cell), radius: cell * 0.5, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
                } else {
                    arc.addArc(center: CGPoint(x: x + cell, y: y), radius: cell * 0.5, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
                    arc.move(to: CGPoint(x: x + cell * 0.5, y: y + cell))
                    arc.addArc(center: CGPoint(x: x, y: y + cell), radius: cell * 0.5, startAngle: .degrees(270), endAngle: .degrees(360), clockwise: false)
                }
                if target == 0 { p1.addPath(arc) } else { p2.addPath(arc) }
            }
        }
        ctx.stroke(p1, with: .color(pal.shaded(index: 0, intensity: 0.95)), lineWidth: 3.0)
        ctx.stroke(p2, with: .color(pal.shaded(index: 4, intensity: 0.90)), lineWidth: 3.0)
    }

    // 4. Penrose Aperiodic (XScreenSaver — 5-fold quasicrystal interference pattern)
    private static func drawPenrose(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = density == .low ? 180 : 240
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let phase = t * 5.0
        for y in 0..<bh {
            let ny = (Double(y) - Double(bh) * 0.5) * 0.14
            let row = y * bw
            for x in 0..<bw {
                let nx = (Double(x) - Double(bw) * 0.5) * 0.14
                var sum = 0.0
                for k in 0..<5 {
                    let a = Double(k) * (.pi * 2.0 / 5.0) + phase * 0.08
                    sum += cos(nx * cos(a) + ny * sin(a) + phase * 0.4)
                }
                let v = (sum + 5.0) * 0.10
                buf.pixels[row + x] = RetroPixelBuffer.hsv(v * 0.8 + t * 0.1, 0.82, v > 0.48 ? 0.95 : 0.22, palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 5. Pyro (XScreenSaver — cascading multi-stage chrysanthemum fireworks)
    private static func drawPyro(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let shells = density == .low ? 4 : 7
        for s in 0..<shells {
            let cycleT = (t * 7.0 + Double(s) * 1.13).truncatingRemainder(dividingBy: 2.2)
            let gen = Int((t * 7.0 + Double(s) * 1.13) / 2.2)
            var rng = RetroRNG(seed: UInt64(gen &* 4999 &+ s &* 313 &+ 77))
            let cx = (0.15 + rng.nextUnit() * 0.70) * Double(w)
            let cy = (0.15 + rng.nextUnit() * 0.45) * Double(h)
            let fade = max(0.0, 1.0 - cycleT / 2.2)
            let col = pal.shaded(index: rng.nextInt(6), intensity: 0.4 + fade * 0.75)
            for k in 0..<28 {
                let a = Double(k) / 28.0 * .pi * 2.0
                let spd = (70.0 + Double(k % 3) * 45.0) * Double(min(w, h) / 720.0)
                let px = cx + cos(a) * spd * cycleT
                let py = cy + sin(a) * spd * cycleT + 52.0 * cycleT * cycleT
                ctx.fill(Path(ellipseIn: CGRect(x: px - 2.5, y: py - 2.5, width: 5, height: 5)), with: .color(col.opacity(fade)))
            }
        }
    }

    // 6. Rorschach (XScreenSaver — evolving symmetric inkblot)
    private static func drawRorschach(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let dots = density == .low ? 140 : 260
        let seed = UInt64(Int(t * 1.2) + 1995)
        var rng = RetroRNG(seed: seed &* 1103515245)
        var x = 0.0, y = 0.0
        let step = min(w, h) * 0.022
        var path = Path()
        for i in 0..<dots {
            x += (rng.nextUnit() - 0.5) * Double(step) * 2.2
            y += (rng.nextUnit() - 0.5) * Double(step) * 2.2
            x *= 0.96; y *= 0.96
            let r = CGFloat(4.0 + (Double(i % 5)))
            path.addEllipse(in: CGRect(x: cx + CGFloat(x) - r, y: cy + CGFloat(y) - r, width: r * 2, height: r * 2))
            path.addEllipse(in: CGRect(x: cx - CGFloat(x) - r, y: cy + CGFloat(y) - r, width: r * 2, height: r * 2))
        }
        ctx.fill(path, with: .color(pal.primaryText.opacity(0.85)))
    }

    // 7. Coral Growth (XScreenSaver — branching radial reef tendrils)
    private static func drawCoral(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let arms = density == .low ? 8 : 12
        let prog = (t * 2.4).truncatingRemainder(dividingBy: 1.0)
        for a in 0..<arms {
            let baseAngle = Double(a) / Double(arms) * .pi * 2.0 + t * 0.4
            var px = cx, py = cy
            var p = Path()
            p.move(to: CGPoint(x: px, y: py))
            let segs = max(2, Int(14.0 * prog))
            for s in 1...segs {
                let ang = baseAngle + sin(Double(s) * 0.9 + Double(a)) * 0.42
                let len = min(w, h) * 0.028
                px += CGFloat(cos(ang)) * len
                py += CGFloat(sin(ang)) * len
                p.addLine(to: CGPoint(x: px, y: py))
            }
            ctx.stroke(p, with: .color(pal.shaded(index: a % 6, intensity: 0.92)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
        }
    }

    // 8. GLMatrix (XScreenSaver — iconic falling phosphor digital rain columns)
    private static func drawGLMatrix(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(0x000000FF)
        let cols = density == .low ? 28 : 40
        let colW = bw / cols
        let glyphs = Array("0123456789ABCDEFXYZ+-:*")
        for c in 0..<cols {
            var rng = RetroRNG(seed: UInt64(c &* 7919 &+ 42))
            let spd = 14.0 + rng.nextUnit() * 24.0
            let headRow = Int((t * spd * 4.5 + rng.nextUnit() * 40.0).truncatingRemainder(dividingBy: 34.0)) - 6
            let tailLen = 10 + rng.nextInt(12)
            for k in 0..<tailLen {
                let row = headRow - k
                let py = row * 8
                guard py >= 0 && py + 7 < bh else { continue }
                let ch = glyphs[(c * 13 + row * 7 + Int(t * 24.0)) % glyphs.count]
                let f = 1.0 - Double(k) / Double(tailLen)
                let col: UInt32 = k == 0
                    ? RetroPixelBuffer.tint(220, 255, 225, palette: pal)
                    : RetroPixelBuffer.tint(Int(20 * f), Int(245 * f), Int(70 * f), palette: pal)
                buf.drawText5x7(String(ch), x: c * colW + 1, y: py, scale: 1, color: col)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 9. Voronoi Cells (XScreenSaver — animated colored cellular tessellation)
    private static func drawVoronoi(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = density == .low ? 160 : 220
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let seeds: [(x: Double, y: Double, hue: Double)] = (0..<12).map { i in
            let di = Double(i)
            return (
                x: (0.5 + 0.42 * cos(t * (2.0 + di * 0.25) + di * 1.4)) * Double(bw),
                y: (0.5 + 0.42 * sin(t * (1.7 + di * 0.22) + di * 2.1)) * Double(bh),
                hue: di / 12.0
            )
        }
        for y in 0..<bh {
            let row = y * bw
            for x in 0..<bw {
                var bestD = 1e9, secondD = 1e9, bestIdx = 0
                for (i, s) in seeds.enumerated() {
                    let dx = Double(x) - s.x, dy = Double(y) - s.y
                    let d = dx * dx + dy * dy
                    if d < bestD { secondD = bestD; bestD = d; bestIdx = i }
                    else if d < secondD { secondD = d }
                }
                let edge = (sqrt(secondD) - sqrt(bestD)) < 1.6
                buf.pixels[row + x] = edge
                    ? 0x000000FF
                    : RetroPixelBuffer.hsv(seeds[bestIdx].hue + t * 0.08, 0.78, 0.88, palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 10. Gears (SGI glxgears — interlocking red, green & blue meshed toothed gears)
    private static func drawGears(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let scale = min(w, h) / 720.0
        let ang = t * 14.0
        func drawGear(cx: CGFloat, cy: CGFloat, r: CGFloat, teeth: Int, rot: Double, colorIdx: Int) {
            var p = Path()
            let outer = r * 1.16, inner = r * 0.92
            for i in 0..<(teeth * 4) {
                let a = rot + Double(i) / Double(teeth * 4) * .pi * 2.0
                let rad = (i % 4 == 1 || i % 4 == 2) ? outer : inner
                let pt = CGPoint(x: cx + CGFloat(cos(a)) * rad, y: cy + CGFloat(sin(a)) * rad)
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            p.closeSubpath()
            ctx.fill(p, with: .color(pal.shaded(index: colorIdx, intensity: 0.92)))
            ctx.stroke(p, with: .color(pal.shaded(index: colorIdx, intensity: 1.15)), lineWidth: 2)
            let hole = r * 0.32
            ctx.fill(Path(ellipseIn: CGRect(x: cx - hole, y: cy - hole, width: hole * 2, height: hole * 2)), with: .color(.black))
        }
        let cx = w * 0.44, cy = h * 0.56
        drawGear(cx: cx, cy: cy, r: 120 * scale, teeth: 20, rot: ang, colorIdx: 1) // Red
        drawGear(cx: cx + 195 * scale, cy: cy, r: 62 * scale, teeth: 10, rot: -2.0 * ang - 0.18, colorIdx: 2) // Green
        drawGear(cx: cx, cy: cy - 195 * scale, r: 62 * scale, teeth: 10, rot: -2.0 * ang - 0.42, colorIdx: 5) // Blue
    }

    // 11. Atlantis (SGI IRIX — deep ocean pod of gliding sharks & whale silhouettes)
    private static func drawAtlantis(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pal == .ega ? Color(red: 0.02, green: 0.14, blue: 0.34) : pal.shaded(index: 5, intensity: 0.14)))
        let sharks = density == .low ? 5 : 9
        for i in 0..<sharks {
            let phase = t * (2.6 + Double(i % 3) * 0.6) + Double(i) * 1.1
            let sx = w * (0.5 + 0.38 * CGFloat(cos(phase)))
            let sy = h * (0.20 + CGFloat(i) / CGFloat(sharks) * 0.62) + CGFloat(sin(phase * 1.5)) * 18
            let dir: CGFloat = sin(phase) > 0 ? -1 : 1
            let len: CGFloat = CGFloat(54 + (i % 3) * 20) * (min(w, h) / 720.0)
            var body = Path()
            body.move(to: CGPoint(x: sx + dir * len * 0.6, y: sy))
            body.addQuadCurve(to: CGPoint(x: sx - dir * len * 0.6, y: sy), control: CGPoint(x: sx, y: sy - len * 0.28))
            body.addQuadCurve(to: CGPoint(x: sx + dir * len * 0.6, y: sy), control: CGPoint(x: sx, y: sy + len * 0.18))
            ctx.fill(body, with: .color(pal.shaded(index: 0, intensity: 0.55 + Double(i % 3) * 0.16)))
        }
    }

    // 12. 4D Hypercube / Tesseract (SGI — rotating 16-vertex 4D wireframe projected to 2D)
    private static func drawHypercube(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let scale = min(w, h) * 0.28
        let a = t * 4.5, b = t * 3.1
        var pts: [CGPoint] = []
        pts.reserveCapacity(16)
        for i in 0..<16 {
            var x = (i & 1) == 0 ? -1.0 : 1.0
            var y = (i & 2) == 0 ? -1.0 : 1.0
            var z = (i & 4) == 0 ? -1.0 : 1.0
            var u = (i & 8) == 0 ? -1.0 : 1.0
            // XW and YZ 4D rotations
            let x1 = x * cos(a) - u * sin(a); let u1 = x * sin(a) + u * cos(a); x = x1; u = u1
            let y1 = y * cos(b) - z * sin(b); let z1 = y * sin(b) + z * cos(b); y = y1; z = z1
            let p4 = 1.0 / (3.0 - u)
            let p3 = 1.0 / (3.2 - z * p4)
            pts.append(CGPoint(x: cx + CGFloat(x * p4 * p3 * 3.2) * scale, y: cy + CGFloat(y * p4 * p3 * 3.2) * scale))
        }
        var outer = Path(), inner = Path()
        for i in 0..<16 {
            for bit in 0..<4 {
                let j = i ^ (1 << bit)
                if j > i {
                    if bit == 3 { inner.move(to: pts[i]); inner.addLine(to: pts[j]) }
                    else { outer.move(to: pts[i]); outer.addLine(to: pts[j]) }
                }
            }
        }
        ctx.stroke(outer, with: .color(pal.shaded(index: 0, intensity: 1.0)), lineWidth: 2.2)
        ctx.stroke(inner, with: .color(pal.shaded(index: 4, intensity: 0.92)), lineWidth: 1.8)
    }

    // 13. NeXTSTEP BackSpace Cube (floating tumbling black NeXT cube with 4-color logo face)
    private static func drawNextCube(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let focal = min(w, h) * 0.78
        let rx = t * 4.2, ry = t * 5.6
        let verts: [Vec3] = [
            Vec3(x: -1, y: -1, z: -1), Vec3(x: 1, y: -1, z: -1), Vec3(x: 1, y: 1, z: -1), Vec3(x: -1, y: 1, z: -1),
            Vec3(x: -1, y: -1, z:  1), Vec3(x: 1, y: -1, z:  1), Vec3(x: 1, y: 1, z:  1), Vec3(x: -1, y: 1, z:  1)
        ].map { $0.rotated(rx: rx, ry: ry, rz: 0.3) }
        let faces = [[0,1,2,3],[4,7,6,5],[0,4,5,1],[2,6,7,3],[0,3,7,4],[1,5,6,2]]
        let colors = [2, 3, 1, 4, 0, 5]
        for (fi, f) in faces.enumerated() {
            let v0 = verts[f[0]], v1 = verts[f[1]], v2 = verts[f[2]]
            let norm = (v1 - v0).cross(v2 - v0).normalized
            guard norm.z < 0 else { continue }
            var poly = Path()
            for (k, idx) in f.enumerated() {
                let v = verts[idx]
                let z = v.z + 4.4
                let pt = CGPoint(x: cx + CGFloat(v.x / z) * focal, y: cy + CGFloat(v.y / z) * focal)
                if k == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
            }
            poly.closeSubpath()
            ctx.fill(poly, with: .color(Color(white: 0.10 + max(0, -norm.z) * 0.14)))
            ctx.stroke(poly, with: .color(pal.shaded(index: colors[fi], intensity: 0.95)), lineWidth: 2.8)
        }
    }

    // 14. BeOS Utah Teapot 3D (spinning faceted metallic teapot)
    private static func drawBeOSTeapot(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.52
        let r = min(w, h) * 0.24
        let spin = t * 6.5
        // Layered lathe rings forming the classic teapot silhouette
        let rings: [(y: Double, rad: Double)] = [
            (-0.75, 0.20), (-0.60, 0.52), (-0.30, 0.88), (0.05, 1.00), (0.40, 0.90), (0.72, 0.62), (0.85, 0.45)
        ]
        let segs = 18
        for ri in 0..<(rings.count - 1) {
            let r0 = rings[ri], r1 = rings[ri + 1]
            for s in 0..<segs {
                let a0 = spin + Double(s) / Double(segs) * .pi * 2.0
                let a1 = spin + Double(s + 1) / Double(segs) * .pi * 2.0
                let zMid = (sin(a0) + sin(a1)) * 0.5
                guard zMid > -0.15 else { continue }
                let shade = max(0.22, min(1.0, 0.35 + zMid * 0.65))
                var quad = Path()
                quad.move(to: CGPoint(x: cx + CGFloat(cos(a0) * r0.rad) * r, y: cy + CGFloat(r0.y) * r))
                quad.addLine(to: CGPoint(x: cx + CGFloat(cos(a1) * r0.rad) * r, y: cy + CGFloat(r0.y) * r))
                quad.addLine(to: CGPoint(x: cx + CGFloat(cos(a1) * r1.rad) * r, y: cy + CGFloat(r1.y) * r))
                quad.addLine(to: CGPoint(x: cx + CGFloat(cos(a0) * r1.rad) * r, y: cy + CGFloat(r1.y) * r))
                quad.closeSubpath()
                ctx.fill(quad, with: .color(pal.shaded(index: 5, intensity: shade)))
            }
        }
        // Rotating spout & handle
        let spX = CGFloat(cos(spin)) * r
        var spout = Path()
        spout.move(to: CGPoint(x: cx + spX * 0.85, y: cy + r * 0.1))
        spout.addLine(to: CGPoint(x: cx + spX * 1.52, y: cy - r * 0.42))
        ctx.stroke(spout, with: .color(pal.shaded(index: 3, intensity: 0.95)), style: StrokeStyle(lineWidth: max(6, r * 0.14), lineCap: .round))
    }
}
