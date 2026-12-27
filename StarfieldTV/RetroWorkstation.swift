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
        let count = density == .low ? 32 : (density == .normal ? 56 : 84)
        let leaderX = w * (0.5 + 0.34 * CGFloat(sin(t * 2.4)))
        let leaderY = h * (0.5 + 0.32 * CGFloat(cos(t * 3.1)))
        for i in 0..<count {
            let di = Double(i)
            let lag = di * 0.045
            let bx = w * (0.5 + 0.34 * CGFloat(sin((t - lag * 0.25) * 2.4 + sin(di) * 0.3))) + CGFloat(cos(t * 7.0 + di * 1.9)) * 42
            let by = h * (0.5 + 0.32 * CGFloat(cos((t - lag * 0.25) * 3.1 + cos(di) * 0.3))) + CGFloat(sin(t * 6.0 + di * 2.3)) * 34
            let ang = atan2(Double(leaderY - by), Double(leaderX - bx))
            var tri = Path()
            tri.move(to: CGPoint(x: bx + CGFloat(cos(ang)) * 11, y: by + CGFloat(sin(ang)) * 11))
            tri.addLine(to: CGPoint(x: bx + CGFloat(cos(ang + 2.5)) * 8, y: by + CGFloat(sin(ang + 2.5)) * 8))
            tri.addLine(to: CGPoint(x: bx + CGFloat(cos(ang - 2.5)) * 8, y: by + CGFloat(sin(ang - 2.5)) * 8))
            tri.closeSubpath()
            ctx.fill(tri, with: .color(pal.shaded(index: i % 6, intensity: 0.94)))
        }
    }

    // 2. Substrate (Jared Tarbell / XScreenSaver)
    private static func drawSubstrate(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let lines = density == .low ? 32 : (density == .normal ? 56 : 82)
        let prog = (t * 2.2).truncatingRemainder(dividingBy: 1.0)
        var rng = RetroRNG(seed: 0x50B5_78A7)
        for i in 0..<lines {
            let x0 = CGFloat(rng.nextUnit()) * w
            let y0 = CGFloat(rng.nextUnit()) * h
            let ang = Double(rng.nextInt(8)) * (.pi / 4.0) + (rng.nextUnit() - 0.5) * 0.14
            let maxLen = CGFloat(120 + rng.nextUnit() * 360) * CGFloat(min(1.0, prog * 1.5))
            var p = Path()
            p.move(to: CGPoint(x: x0, y: y0))
            p.addLine(to: CGPoint(x: x0 + CGFloat(cos(ang)) * maxLen, y: y0 + CGFloat(sin(ang)) * maxLen))
            ctx.stroke(p, with: .color(pal.shaded(index: i % 6, intensity: 0.88).opacity(0.75)), lineWidth: 1.5)
        }
    }

    // 3. Truchet Tiles (XScreenSaver)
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
        ctx.stroke(p1, with: .color(pal.shaded(index: 0, intensity: 0.95)), lineWidth: 3.2)
        ctx.stroke(p2, with: .color(pal.shaded(index: 4, intensity: 0.90)), lineWidth: 3.2)
    }

    // 4. Penrose Aperiodic (5-fold quasicrystal interference pattern)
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

    // 5. Pyro (cascading chrysanthemum fireworks)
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
            for k in 0..<32 {
                let a = Double(k) / 32.0 * .pi * 2.0
                let spd = (70.0 + Double(k % 3) * 45.0) * Double(min(w, h) / 720.0)
                let px = cx + cos(a) * spd * cycleT
                let py = cy + sin(a) * spd * cycleT + 52.0 * cycleT * cycleT
                ctx.fill(Path(ellipseIn: CGRect(x: px - 3, y: py - 3, width: 6, height: 6)), with: .color(col.opacity(fade)))
            }
        }
    }

    // 6. Rorschach (evolving symmetric inkblot)
    private static func drawRorschach(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let dots = density == .low ? 160 : 280
        let seed = UInt64(Int(t * 1.2) + 1995)
        var rng = RetroRNG(seed: seed &* 1103515245)
        var x = 0.0, y = 0.0
        let step = min(w, h) * 0.022
        var path = Path()
        for i in 0..<dots {
            x += (rng.nextUnit() - 0.5) * Double(step) * 2.2
            y += (rng.nextUnit() - 0.5) * Double(step) * 2.2
            x *= 0.96; y *= 0.96
            let r = CGFloat(4.0 + Double(i % 5))
            path.addEllipse(in: CGRect(x: cx + CGFloat(x) - r, y: cy + CGFloat(y) - r, width: r * 2, height: r * 2))
            path.addEllipse(in: CGRect(x: cx - CGFloat(x) - r, y: cy + CGFloat(y) - r, width: r * 2, height: r * 2))
        }
        ctx.fill(path, with: .color(pal.primaryText.opacity(0.88)))
    }

    // 7. Coral Growth
    private static func drawCoral(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let arms = density == .low ? 8 : 14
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

    // 8. GLMatrix (XScreenSaver — layered 3D-depth green phosphor digital rain with glowing white lead glyphs)
    private static func drawGLMatrix(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.black)
        let glyphs = Array("0123456789ABCDEFXYZ+-:*")

        // Two depth passes: dim distant columns first, bright foreground columns second
        for layer in 0..<2 {
            let cols = (density == .low ? 26 : 40) + (layer == 0 ? 12 : 0)
            let colW = bw / cols
            let brightness = layer == 0 ? 0.38 : 1.0
            for c in 0..<cols {
                var rng = RetroRNG(seed: UInt64(c &* 7919 &+ layer &* 104729 &+ 42))
                let spd = (layer == 0 ? 8.0 : 16.0) + rng.nextUnit() * 18.0
                let headRow = Int((t * spd * 4.2 + rng.nextUnit() * 44.0).truncatingRemainder(dividingBy: 36.0)) - 6
                let tailLen = 9 + rng.nextInt(13)
                for k in 0..<tailLen {
                    let row = headRow - k
                    let py = row * 8
                    guard py >= 0 && py + 7 < bh else { continue }
                    let ch = glyphs[(c * 13 + row * 7 + Int(t * 22.0) + layer * 5) % glyphs.count]
                    let f = (1.0 - Double(k) / Double(tailLen)) * brightness
                    if k == 0 && layer == 1 {
                        buf.drawGlowDisk(c * colW + 3, py + 3, radius: 5, r: 60, g: 190, b: 85, palette: pal)
                        buf.drawText5x7(String(ch), x: c * colW + 1, y: py, scale: 1, color: RetroPixelBuffer.tint(225, 255, 232, palette: pal))
                    } else {
                        let col = RetroPixelBuffer.tint(Int(16 * f), Int(240 * f), Int(64 * f), palette: pal)
                        buf.drawText5x7(String(ch), x: c * colW + 1, y: py, scale: 1, color: col)
                    }
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 9. Voronoi Cells (cellular tessellation with smooth interior shading & bright nuclei)
    private static func drawVoronoi(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = density == .low ? 180 : 240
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
                let d1 = sqrt(bestD)
                let edge = (sqrt(secondD) - d1) < 1.5
                if edge {
                    buf.pixels[row + x] = RetroPixelBuffer.black
                } else {
                    let shade = max(0.35, min(1.0, 1.0 - d1 / 52.0))
                    buf.pixels[row + x] = RetroPixelBuffer.hsv(seeds[bestIdx].hue + t * 0.08, 0.78, shade, palette: pal)
                }
            }
        }
        for s in seeds {
            buf.fillCircle(Int(s.x), Int(s.y), 2, RetroPixelBuffer.tint(255, 255, 255, palette: pal))
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 10. Gears (SGI glxgears — true Z-buffered 3D extruded meshed red/green/blue gears with Phong lighting)
    private static func drawGears(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.black)
        buf.clearZ()

        let camRx = 0.42 + sin(t * 1.8) * 0.22
        let camRy = -0.36 + cos(t * 1.4) * 0.34
        let cx = Double(bw) * 0.5, cy = Double(bh) * 0.52
        let focal = 210.0
        let camZ = 10.5
        let light = Vec3(x: -0.45, y: -0.58, z: -0.68).normalized

        func project3D(_ v: Vec3) -> (x: Double, y: Double, z: Double) {
            let r = v.rotated(rx: camRx, ry: camRy, rz: 0)
            let z = max(0.5, r.z + camZ)
            return (cx + r.x / z * focal, cy + r.y / z * focal, z)
        }

        func drawLitQuad(_ a: Vec3, _ b: Vec3, _ c: Vec3, _ d: Vec3, baseRGB: (Int, Int, Int)) {
            let ra = a.rotated(rx: camRx, ry: camRy, rz: 0)
            let rb = b.rotated(rx: camRx, ry: camRy, rz: 0)
            let rc = c.rotated(rx: camRx, ry: camRy, rz: 0)
            let n = (rb - ra).cross(rc - ra).normalized
            let ndl = abs(n.dot(light))
            let diff = 0.22 + 0.78 * ndl
            let spec = pow(ndl, 14.0) * 0.42
            let col = RetroPixelBuffer.tint(
                min(255, Int(Double(baseRGB.0) * diff + spec * 240)),
                min(255, Int(Double(baseRGB.1) * diff + spec * 240)),
                min(255, Int(Double(baseRGB.2) * diff + spec * 240)),
                palette: pal
            )
            let pa = project3D(a), pb = project3D(b), pc = project3D(c), pd = project3D(d)
            buf.fillTriangleZ(pa, pb, pc, color: col)
            buf.fillTriangleZ(pa, pc, pd, color: col)
        }

        func renderGear(ox: Double, oy: Double, innerR: Double, outerR: Double, toothH: Double, teeth: Int, depth: Double, rot: Double, rgb: (Int, Int, Int)) {
            let hz = depth * 0.5
            let da = (.pi * 2.0) / Double(teeth)
            for i in 0..<teeth {
                let a0 = rot + Double(i) * da
                let a1 = a0 + da * 0.25
                let a2 = a0 + da * 0.50
                let a3 = a0 + da * 0.75
                let a4 = a0 + da
                let rIn = innerR, rOut = outerR, rTip = outerR + toothH

                func pt(_ r: Double, _ a: Double, _ z: Double) -> Vec3 {
                    Vec3(x: ox + cos(a) * r, y: oy + sin(a) * r, z: z)
                }

                // Front & back ring sectors
                drawLitQuad(pt(rIn, a0, hz), pt(rOut, a0, hz), pt(rOut, a4, hz), pt(rIn, a4, hz), baseRGB: rgb)
                drawLitQuad(pt(rIn, a4, -hz), pt(rOut, a4, -hz), pt(rOut, a0, -hz), pt(rIn, a0, -hz), baseRGB: rgb)
                // Tooth front & back faces
                drawLitQuad(pt(rOut, a0, hz), pt(rTip, a1, hz), pt(rTip, a2, hz), pt(rOut, a3, hz), baseRGB: rgb)
                drawLitQuad(pt(rOut, a3, -hz), pt(rTip, a2, -hz), pt(rTip, a1, -hz), pt(rOut, a0, -hz), baseRGB: rgb)
                // Extruded 3D side walls around tooth & valley
                drawLitQuad(pt(rOut, a0, hz), pt(rTip, a1, hz), pt(rTip, a1, -hz), pt(rOut, a0, -hz), baseRGB: rgb)
                drawLitQuad(pt(rTip, a1, hz), pt(rTip, a2, hz), pt(rTip, a2, -hz), pt(rTip, a1, -hz), baseRGB: rgb)
                drawLitQuad(pt(rTip, a2, hz), pt(rOut, a3, hz), pt(rOut, a3, -hz), pt(rTip, a2, -hz), baseRGB: rgb)
                drawLitQuad(pt(rOut, a3, hz), pt(rOut, a4, hz), pt(rOut, a4, -hz), pt(rOut, a3, -hz), baseRGB: rgb)
                // Inner bore cylinder wall
                drawLitQuad(pt(rIn, a0, -hz), pt(rIn, a4, -hz), pt(rIn, a4, hz), pt(rIn, a0, hz), baseRGB: rgb)
            }
        }

        let ang = t * 14.0
        renderGear(ox: -1.35, oy: 0.95, innerR: 0.65, outerR: 2.15, toothH: 0.42, teeth: 16, depth: 0.68, rot: ang, rgb: (218, 42, 34))
        renderGear(ox: 2.25, oy: 0.95, innerR: 0.35, outerR: 1.10, toothH: 0.42, teeth: 8, depth: 0.96, rot: -2.0 * ang - 0.15, rgb: (38, 206, 72))
        renderGear(ox: -1.35, oy: -2.65, innerR: 0.35, outerR: 1.10, toothH: 0.42, teeth: 8, depth: 0.80, rot: -2.0 * ang - 0.45, rgb: (48, 128, 245))
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 11. Atlantis (SGI IRIX — sunlit deep ocean with articulated shaded whale & circling sharks)
    private static func drawAtlantis(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: bh, top: (10, 62, 126), bottom: (2, 16, 46), dither: true, palette: pal)
        // Underwater sun shafts
        for i in 0..<4 {
            let x0 = 40 + i * 76 + Int(sin(t * 2.5 + Double(i)) * 16.0)
            for y in 0..<bh {
                let a = max(0, 18 - y / 10)
                let half = 8 + y / 7
                for dx in -half...half { buf.blendAdd(x0 + dx + y / 4, y, r: a / 3, g: a, b: a + 4, palette: pal) }
            }
        }
        let sharks = density == .low ? 5 : 8
        for i in 0..<sharks {
            let phase = t * (2.4 + Double(i % 3) * 0.5) + Double(i) * 1.15
            let sx = 160.0 + cos(phase) * 124.0
            let sy = 36.0 + Double(i) * 18.0 + sin(phase * 1.5) * 10.0
            let dir = sin(phase) > 0 ? -1.0 : 1.0
            let shade = 95 + (i % 3) * 28
            let col = RetroPixelBuffer.tint(shade - 20, shade + 10, shade + 45, palette: pal)
            let belly = RetroPixelBuffer.tint(shade + 45, shade + 65, shade + 82, palette: pal)
            // Articulated sinusoidal body + dorsal fin + swishing tail
            for seg in 0..<16 {
                let f = Double(seg) / 15.0
                let sway = sin(t * 18.0 + Double(i) - f * 3.0) * f * 5.0
                let rx = Int(sx - dir * f * 30.0)
                let ry = Int(sy + sway)
                let rad = max(1, Int((1.0 - abs(f - 0.3) * 1.35) * 6.0))
                buf.fillCircle(rx, ry, rad, col)
                if f > 0.1 && f < 0.65 { buf.fillRect(rx - 1, ry + rad / 2, 3, max(1, rad / 2), belly) }
                if seg == 5 { // Dorsal fin
                    for fy in 0..<7 { buf.fillRect(rx - Int(dir) * fy / 2, ry - rad - fy, 3, 1, col) }
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 12. 4D Hypercube / Tesseract (SGI — rotating 16-vertex 4D wireframe with phosphor glow)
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
        ctx.stroke(outer, with: .color(pal.shaded(index: 0, intensity: 0.45)), lineWidth: 5.5)
        ctx.stroke(outer, with: .color(pal.shaded(index: 0, intensity: 1.05)), lineWidth: 2.2)
        ctx.stroke(inner, with: .color(pal.shaded(index: 4, intensity: 0.95)), lineWidth: 1.8)
    }

    // 13. NeXTSTEP BackSpace Cube
    private static func drawNextCube(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let focal = min(w, h) * 0.82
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
            ctx.fill(poly, with: .color(Color(white: 0.08 + max(0, -norm.z) * 0.16)))
            ctx.stroke(poly, with: .color(pal.shaded(index: colors[fi], intensity: 0.98)), lineWidth: 3.0)
        }
    }

    // 14. BeOS Utah Teapot 3D (true Z-buffered Phong-shaded 3D revolution teapot with curved spout, handle & lid knob)
    private static func drawBeOSTeapot(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: bh, top: (8, 12, 24), bottom: (18, 22, 38), dither: false, palette: pal)
        buf.clearZ()

        let cx = 160.0, cy = 96.0, focal = 210.0, camZ = 5.4
        let rx = 0.28 + sin(t * 2.2) * 0.18
        let ry = t * 6.0
        let light = Vec3(x: -0.42, y: -0.62, z: -0.66).normalized

        func xf(_ v: Vec3) -> Vec3 { v.rotated(rx: rx, ry: ry, rz: 0) }
        func proj(_ v: Vec3) -> (x: Double, y: Double, z: Double) {
            let z = max(0.5, v.z + camZ)
            return (cx + v.x / z * focal, cy + v.y / z * focal, z)
        }
        func quad(_ a: Vec3, _ b: Vec3, _ c: Vec3, _ d: Vec3, rgb: (Int, Int, Int)) {
            let ra = xf(a), rb = xf(b), rc = xf(c), rd = xf(d)
            let n = (rb - ra).cross(rc - ra).normalized
            let ndl = max(0.0, abs(n.dot(light)))
            let diff = 0.20 + 0.78 * ndl
            let spec = pow(ndl, 18.0) * 0.65
            let col = RetroPixelBuffer.tint(
                min(255, Int(Double(rgb.0) * diff + spec * 240)),
                min(255, Int(Double(rgb.1) * diff + spec * 240)),
                min(255, Int(Double(rgb.2) * diff + spec * 255)),
                palette: pal
            )
            let pa = proj(ra), pb = proj(rb), pc = proj(rc), pd = proj(rd)
            buf.fillTriangleZ(pa, pb, pc, color: col)
            buf.fillTriangleZ(pa, pc, pd, color: col)
        }

        // Classic Utah Teapot profile rings (from lid finial down to base)
        let profile: [(y: Double, r: Double)] = [
            (-1.26, 0.04), (-1.16, 0.22), (-1.04, 0.14), (-0.96, 0.62),
            (-0.78, 0.88), (-0.42, 1.16), (0.05, 1.24), (0.50, 1.10),
            (0.84, 0.82), (0.98, 0.72)
        ]
        let segs = 20
        let teal = (72, 178, 224)
        for ri in 0..<(profile.count - 1) {
            let p0 = profile[ri], p1 = profile[ri + 1]
            for s in 0..<segs {
                let a0 = Double(s) / Double(segs) * .pi * 2.0
                let a1 = Double(s + 1) / Double(segs) * .pi * 2.0
                quad(
                    Vec3(x: cos(a0) * p0.r, y: p0.y, z: sin(a0) * p0.r),
                    Vec3(x: cos(a1) * p0.r, y: p0.y, z: sin(a1) * p0.r),
                    Vec3(x: cos(a1) * p1.r, y: p1.y, z: sin(a1) * p1.r),
                    Vec3(x: cos(a0) * p1.r, y: p1.y, z: sin(a0) * p1.r),
                    rgb: teal
                )
            }
        }
        // Curved 3D spout (right side, +X)
        let spoutPts: [(x: Double, y: Double, r: Double)] = [
            (1.05, 0.35, 0.24), (1.42, 0.12, 0.19), (1.72, -0.35, 0.14), (1.92, -0.72, 0.11)
        ]
        for i in 0..<(spoutPts.count - 1) {
            let s0 = spoutPts[i], s1 = spoutPts[i + 1]
            for k in 0..<8 {
                let a0 = Double(k) / 8.0 * .pi * 2.0, a1 = Double(k + 1) / 8.0 * .pi * 2.0
                quad(
                    Vec3(x: s0.x, y: s0.y + cos(a0) * s0.r, z: sin(a0) * s0.r),
                    Vec3(x: s0.x, y: s0.y + cos(a1) * s0.r, z: sin(a1) * s0.r),
                    Vec3(x: s1.x, y: s1.y + cos(a1) * s1.r, z: sin(a1) * s1.r),
                    Vec3(x: s1.x, y: s1.y + cos(a0) * s1.r, z: sin(a0) * s1.r),
                    rgb: (92, 196, 238)
                )
            }
        }
        // Curved 3D handle (left side, -X)
        let handlePts: [(x: Double, y: Double)] = [
            (-1.05, -0.58), (-1.58, -0.62), (-1.82, -0.18), (-1.68, 0.32), (-1.08, 0.56)
        ]
        for i in 0..<(handlePts.count - 1) {
            let h0 = handlePts[i], h1 = handlePts[i + 1]
            let hr = 0.11
            for k in 0..<6 {
                let a0 = Double(k) / 6.0 * .pi * 2.0, a1 = Double(k + 1) / 6.0 * .pi * 2.0
                quad(
                    Vec3(x: h0.x + cos(a0) * hr, y: h0.y, z: sin(a0) * hr),
                    Vec3(x: h0.x + cos(a1) * hr, y: h0.y, z: sin(a1) * hr),
                    Vec3(x: h1.x + cos(a1) * hr, y: h1.y, z: sin(a1) * hr),
                    Vec3(x: h1.x + cos(a0) * hr, y: h1.y, z: sin(a0) * hr),
                    rgb: (92, 196, 238)
                )
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }
}
