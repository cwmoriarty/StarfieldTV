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
}
