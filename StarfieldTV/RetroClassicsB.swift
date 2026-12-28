import SwiftUI

/// 1991–1998 Classic Screensavers — Group B (25 modes)
enum RetroClassicsB {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        switch mode {
        case .metaballs: drawMetaballs(&context, size, elapsed, density, palette)
        case .julia: drawJulia(&context, size, elapsed, density, palette)
        case .mandelbrot: drawMandelbrot(&context, size, elapsed, density, palette)
        case .sierpinski: drawSierpinski(&context, size, elapsed, density, palette)
        case .dragonCurve: drawDragonCurve(&context, size, elapsed, density, palette)
        case .fractalTree: drawFractalTree(&context, size, elapsed, density, palette)
        case .kochSnowflake: drawKochSnowflake(&context, size, elapsed, density, palette)
        case .hopalong: drawHopalong(&context, size, elapsed, density, palette)
        case .lorenz: drawLorenz(&context, size, elapsed, density, palette)
        case .rossler: drawRossler(&context, size, elapsed, density, palette)
        case .harmonograph: drawHarmonograph(&context, size, elapsed, density, palette)
        case .pendulumWave: drawPendulumWave(&context, size, elapsed, density, palette)
        case .orbits: drawOrbits(&context, size, elapsed, density, palette)
        case .helix: drawHelix(&context, size, elapsed, density, palette)
        case .cubeField: drawCubeField(&context, size, elapsed, density, palette)
        case .citySkyline: drawCitySkyline(&context, size, elapsed, density, palette)
        case .raindropsGlass: drawRaindropsGlass(&context, size, elapsed, density, palette)
        case .bounceBall: drawBounceBall(&context, size, elapsed, density, palette)
        case .breakout: drawBreakout(&context, size, elapsed, density, palette)
        case .pong: drawPong(&context, size, elapsed, palette)
        case .snake: drawSnake(&context, size, elapsed, density, palette)
        case .langtonsAnt: drawLangtonsAnt(&context, size, elapsed, density, palette)
        case .circuit: drawCircuit(&context, size, elapsed, density, palette)
        case .sonar: drawSonar(&context, size, elapsed, density, palette)
        case .tvStatic: drawTVStatic(&context, size, elapsed, density, palette)
        default: break
        }
    }

    // 26. Metaballs (per-pixel liquid chrome isosurface)
    private static func drawMetaballs(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let baseW = density == .low ? 200 : (density == .normal ? 280 : 320)
        let bw = RetroRenderStyle.hiDef ? (baseW * 3 / 2) : baseW
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let balls: [(x: Double, y: Double, r: Double)] = (0..<6).map { i in
            let di = Double(i)
            return (
                x: 0.5 + 0.35 * cos(t * (3.0 + di * 0.62) + di * 1.35),
                y: 0.5 + 0.35 * sin(t * (2.5 + di * 0.55) + di * 2.10),
                r: 0.015 + Double(i % 3) * 0.006
            )
        }
        let aspect = Double(bw) / Double(bh)
        let invW = 1.0 / Double(bw), invH = 1.0 / Double(bh)
        for y in 0..<bh {
            let ny = Double(y) * invH
            let row = y * bw
            for x in 0..<bw {
                let nx = Double(x) * invW
                var sum = 0.0
                for b in balls {
                    let dx = (nx - b.x) * aspect
                    let dy = ny - b.y
                    sum += b.r / max(0.0025, dx * dx + dy * dy)
                }
                if sum < 0.75 {
                    let bg = Int(min(28.0, sum * 34.0))
                    buf.pixels[row + x] = RetroPixelBuffer.tint(bg >> 1, bg >> 1, bg + 6, palette: pal)
                } else {
                    let v = min(1.0, (sum - 0.75) * 0.55)
                    let spec = v > 0.72 ? (v - 0.72) * 3.2 : 0.0
                    let r = min(255, Int(45 + v * 175 + spec * 220))
                    let g = min(255, Int(130 + v * 115 + spec * 220))
                    let b = min(255, Int(220 + v * 35 + spec * 180))
                    buf.pixels[row + x] = RetroPixelBuffer.tint(r, g, b, palette: pal)
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 27. Julia Set (per-pixel smooth escape-time fractal)
    private static func drawJulia(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let baseW = density == .low ? 200 : (density == .normal ? 280 : 320)
        let bw = RetroRenderStyle.hiDef ? (baseW * 3 / 2) : baseW
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let cr = 0.7885 * cos(t * 2.4)
        let ci = 0.7885 * sin(t * 2.4)
        let maxIt = 36
        let invW = 3.2 / Double(bw), invH = 1.9 / Double(bh)
        for y in 0..<bh {
            let y0 = Double(y) * invH - 0.95
            let row = y * bw
            for x in 0..<bw {
                var zx = Double(x) * invW - 1.6
                var zy = y0
                var it = 0
                while zx * zx + zy * zy < 4.0 && it < maxIt {
                    let tmp = zx * zx - zy * zy + cr
                    zy = 2.0 * zx * zy + ci
                    zx = tmp
                    it += 1
                }
                if it == maxIt {
                    buf.pixels[row + x] = RetroPixelBuffer.black
                } else {
                    let hue = Double(it) / Double(maxIt) * 1.4 + t * 0.15
                    buf.pixels[row + x] = RetroPixelBuffer.hsv(hue, 0.88, 0.96, palette: pal)
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 28. Mandelbrot zoom (per-pixel deep Seahorse Valley zoom)
    private static func drawMandelbrot(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let baseW = density == .low ? 200 : (density == .normal ? 280 : 320)
        let bw = RetroRenderStyle.hiDef ? (baseW * 3 / 2) : baseW
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let zoomCycle = (t * 2.6).truncatingRemainder(dividingBy: 6.5)
        let scale = 2.6 / pow(2.15, zoomCycle)
        let cx = -0.743643887037151
        let cy = 0.131825904205330
        let maxIt = 44
        let invW = scale * 1.45 / Double(bw)
        let invH = scale * 0.82 / Double(bh)
        for y in 0..<bh {
            let ci = cy + (Double(y) - Double(bh) * 0.5) * invH
            let row = y * bw
            for x in 0..<bw {
                let cr = cx + (Double(x) - Double(bw) * 0.5) * invW
                var zx = 0.0, zy = 0.0, it = 0
                while zx * zx + zy * zy < 4.0 && it < maxIt {
                    let tmp = zx * zx - zy * zy + cr
                    zy = 2.0 * zx * zy + ci
                    zx = tmp
                    it += 1
                }
                if it == maxIt {
                    buf.pixels[row + x] = RetroPixelBuffer.black
                } else {
                    let hue = Double(it) / Double(maxIt) * 1.6 + t * 0.12
                    buf.pixels[row + x] = RetroPixelBuffer.hsv(hue, 0.85, 0.96, palette: pal)
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 29. Sierpinski Triangle
    private static func drawSierpinski(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.52
        let R = min(size.width, size.height) * 0.44
        let rot = sin(t * 2.2) * 0.25
        let pts = (0..<3).map { i -> CGPoint in
            let a = -.pi / 2 + Double(i) * (.pi * 2 / 3) + rot
            return CGPoint(x: cx + CGFloat(cos(a)) * R, y: cy + CGFloat(sin(a)) * R)
        }
        let maxDepth = density == .low ? 4 : (density == .normal ? 5 : 6)
        var tris = [(pts[0], pts[1], pts[2])]
        for _ in 0..<maxDepth {
            var next: [(CGPoint, CGPoint, CGPoint)] = []
            next.reserveCapacity(tris.count * 3)
            for (a, b, c) in tris {
                let ab = CGPoint(x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5)
                let bc = CGPoint(x: (b.x + c.x) * 0.5, y: (b.y + c.y) * 0.5)
                let ca = CGPoint(x: (c.x + a.x) * 0.5, y: (c.y + a.y) * 0.5)
                next.append((a, ab, ca)); next.append((ab, b, bc)); next.append((ca, bc, c))
            }
            tris = next
        }
        var path = Path()
        for (a, b, c) in tris {
            path.move(to: a); path.addLine(to: b); path.addLine(to: c); path.closeSubpath()
        }
        ctx.stroke(path, with: .color(pal.primaryText), lineWidth: 1.1)
    }

    // 30. Dragon Curve
    private static func drawDragonCurve(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let maxOrd = density == .low ? 9 : (density == .normal ? 10 : 11)
        let ord = 4 + Int(t * 5.0) % (maxOrd - 3)
        var turns: [Bool] = []
        for _ in 0..<ord {
            let flipped = turns.reversed().map { !$0 }
            turns.append(true)
            turns.append(contentsOf: flipped)
        }
        let segLen = min(size.width, size.height) * 0.58 / CGFloat(pow(1.42, Double(ord)))
        var x = size.width * 0.34, y = size.height * 0.54
        var dir = 0
        let dx = [segLen, 0, -segLen, 0], dy = [0, segLen, 0, -segLen]
        var p = Path()
        p.move(to: CGPoint(x: x, y: y))
        for right in turns {
            x += dx[dir]; y += dy[dir]
            p.addLine(to: CGPoint(x: x, y: y))
            dir = (dir + (right ? 1 : 3)) & 3
        }
        ctx.stroke(p, with: .color(pal.primaryText), lineWidth: 1.6)
    }

    // 31. Fractal Tree
    private static func drawFractalTree(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let maxDepth = density == .low ? 7 : (density == .normal ? 8 : 9)
        let sway = sin(t * 5.0) * 0.14
        func branch(_ x: CGFloat, _ y: CGFloat, _ len: CGFloat, _ ang: Double, _ d: Int) {
            let nx = x + CGFloat(cos(ang)) * len
            let ny = y + CGFloat(sin(ang)) * len
            var p = Path()
            p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: nx, y: ny))
            let col = d <= 2 ? pal.accent : pal.shaded(index: d % 6, intensity: 0.9)
            ctx.stroke(p, with: .color(col), lineWidth: CGFloat(max(1.0, Double(d) * 0.9)))
            if d > 0 {
                branch(nx, ny, len * 0.72, ang - 0.44 + sway, d - 1)
                branch(nx, ny, len * 0.72, ang + 0.44 + sway, d - 1)
            }
        }
        branch(size.width * 0.5, size.height * 0.92, min(size.width, size.height) * 0.24, -.pi / 2, maxDepth)
    }

    // 32. Koch Snowflake
    private static func drawKochSnowflake(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let R = min(size.width, size.height) * 0.38
        let rot = t * 2.4
        var pts = (0..<3).map { i -> CGPoint in
            let a = rot - .pi / 2 + Double(i) * (.pi * 2 / 3)
            return CGPoint(x: cx + CGFloat(cos(a)) * R, y: cy + CGFloat(sin(a)) * R)
        }
        let iters = density == .low ? 2 : 3
        for _ in 0..<iters {
            var next: [CGPoint] = []
            for i in 0..<pts.count {
                let a = pts[i], b = pts[(i + 1) % pts.count]
                let p1 = CGPoint(x: a.x + (b.x - a.x) / 3, y: a.y + (b.y - a.y) / 3)
                let p3 = CGPoint(x: a.x + (b.x - a.x) * 2 / 3, y: a.y + (b.y - a.y) * 2 / 3)
                let dx = p3.x - p1.x, dy = p3.y - p1.y
                let peak = CGPoint(x: p1.x + dx * 0.5 + dy * 0.866, y: p1.y + dy * 0.5 - dx * 0.866)
                next.append(contentsOf: [a, p1, peak, p3])
            }
            pts = next
        }
        var p = Path()
        p.addLines(pts)
        p.closeSubpath()
        ctx.stroke(p, with: .color(pal.primaryText), lineWidth: 2.0)
    }

    // 33. Hopalong (Barry Martin strange attractor)
    private static func drawHopalong(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let scale = min(size.width, size.height) * 0.032
        let a = 0.8 + 0.6 * sin(t * 1.4)
        let b = 0.99
        let c = 0.25 + 0.5 * cos(t * 1.1)
        var x = 0.0, y = 0.0
        let count = density == .low ? 500 : (density == .normal ? 900 : 1400)
        var p = Path()
        for _ in 0..<count {
            let nx = y - (x < 0 ? -1.0 : 1.0) * sqrt(abs(b * x - c))
            let ny = a - x
            x = nx; y = ny
            let sx = cx + CGFloat(x) * scale
            let sy = cy + CGFloat(y) * scale
            if sx >= 0 && sx <= size.width && sy >= 0 && sy <= size.height {
                p.addRect(CGRect(x: sx, y: sy, width: 2.5, height: 2.5))
            }
        }
        ctx.fill(p, with: .color(pal.primaryText))
    }

    // 34. Lorenz Attractor (rotating 3D butterfly)
    private static func drawLorenz(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let scale = min(size.width, size.height) * 0.015
        let steps = density == .low ? 420 : (density == .normal ? 700 : 1000)
        var x = 0.1, y = 0.0, z = 0.0
        let dt = 0.008
        let rot = t * 4.0
        var p = Path()
        for i in 0..<steps {
            let dx = 10.0 * (y - x)
            let dy = x * (28.0 - z) - y
            let dz = x * y - (8.0 / 3.0) * z
            x += dx * dt; y += dy * dt; z += dz * dt
            let rx = x * cos(rot) + (z - 25.0) * sin(rot)
            let pt = CGPoint(x: cx + CGFloat(rx) * scale, y: cy + CGFloat(y) * scale)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        ctx.stroke(p, with: .color(pal.primaryText), lineWidth: 1.5)
    }

    // 35. Rössler Attractor
    private static func drawRossler(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.54
        let scale = min(size.width, size.height) * 0.025
        let steps = density == .low ? 420 : (density == .normal ? 700 : 1000)
        var x = 0.1, y = 0.0, z = 0.0
        let dt = 0.035
        let rot = t * 3.8
        var p = Path()
        for i in 0..<steps {
            let dx = -y - z
            let dy = x + 0.2 * y
            let dz = 0.2 + z * (x - 5.7)
            x += dx * dt; y += dy * dt; z += dz * dt
            let rx = x * cos(rot) - y * sin(rot)
            let ry = x * sin(rot) + y * cos(rot) - z * 0.45
            let pt = CGPoint(x: cx + CGFloat(rx) * scale, y: cy + CGFloat(ry) * scale * 0.72)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        ctx.stroke(p, with: .color(pal.accent), lineWidth: 1.5)
    }

    // 36. Harmonograph
    private static func drawHarmonograph(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let amp = min(size.width, size.height) * 0.36
        let steps = density == .low ? 320 : (density == .normal ? 520 : 720)
        let p1 = t * 4.5, p2 = t * 3.1
        var p = Path()
        for i in 0...steps {
            let u = Double(i) * 0.045
            let d = exp(-u * 0.045)
            let x = (sin(u * 2.01 + p1) + sin(u * 3.0 + p2)) * 0.5 * d
            let y = (sin(u * 3.02 + p2 * 0.7) + cos(u * 2.0 - p1 * 0.4)) * 0.5 * d
            let pt = CGPoint(x: cx + CGFloat(x) * amp, y: cy + CGFloat(y) * amp)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        ctx.stroke(p, with: .color(pal.primaryText.opacity(0.9)), lineWidth: 1.4)
    }

    // 37. Pendulum Wave
    private static func drawPendulumWave(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let count = density == .low ? 10 : (density == .normal ? 15 : 21)
        let anchorY = h * 0.12
        for i in 0..<count {
            let f = Double(i) / Double(max(1, count - 1))
            let len = h * CGFloat(0.24 + f * 0.56)
            let freq = 10.0 + Double(i) * 0.65
            let ang = sin(t * freq) * 0.42
            let bx = w * 0.5 + CGFloat(sin(ang)) * len
            let by = anchorY + CGFloat(cos(ang)) * len
            var wire = Path()
            wire.move(to: CGPoint(x: w * 0.5, y: anchorY))
            wire.addLine(to: CGPoint(x: bx, y: by))
            ctx.stroke(wire, with: .color(pal.borderInner.opacity(0.55)), lineWidth: 1.2)
            let r: CGFloat = 10
            ctx.fill(Path(ellipseIn: CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2)), with: .color(pal.shaded(index: i % 6, intensity: 1.0)))
        }
    }

    // 38. Orbits (Solar System)
    private static func drawOrbits(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let maxR = min(size.width, size.height) * 0.42
        let sunR = maxR * 0.11
        ctx.fill(Path(ellipseIn: CGRect(x: cx - sunR, y: cy - sunR, width: sunR * 2, height: sunR * 2)), with: .color(pal.accent))
        let planets = density == .low ? 4 : (density == .normal ? 6 : 8)
        for i in 1...planets {
            let r = maxR * CGFloat(Double(i) / Double(planets)) * 0.94 + sunR * 0.5
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r * 0.62, width: r * 2, height: r * 1.24)), with: .color(pal.borderInner.opacity(0.5)), lineWidth: 1.2)
            let ang = t * (16.0 / (Double(i) + 1.2)) + Double(i) * 1.3
            let px = cx + CGFloat(cos(ang)) * r
            let py = cy + CGFloat(sin(ang)) * r * 0.62
            let pr = CGFloat(5 + (i % 3) * 4)
            ctx.fill(Path(ellipseIn: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2)), with: .color(pal.shaded(index: i % 6, intensity: 1.0)))
        }
    }

    // 39. Helix (3D DNA double helix)
    private static func drawHelix(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let rungs = density == .low ? 16 : (density == .normal ? 24 : 32)
        let amp = min(w, h) * 0.22
        for i in 0..<rungs {
            let f = Double(i) / Double(rungs - 1)
            let x = w * (0.10 + CGFloat(f) * 0.80)
            let ang = f * .pi * 4.0 + t * 12.0
            let y1 = h * 0.5 + CGFloat(sin(ang)) * amp
            let y2 = h * 0.5 + CGFloat(sin(ang + .pi)) * amp
            let z = cos(ang)
            var rung = Path()
            rung.move(to: CGPoint(x: x, y: y1)); rung.addLine(to: CGPoint(x: x, y: y2))
            ctx.stroke(rung, with: .color(pal.borderInner.opacity(0.45 + 0.5 * abs(z))), lineWidth: 2)
            let r1 = CGFloat(6 + z * 3), r2 = CGFloat(6 - z * 3)
            ctx.fill(Path(ellipseIn: CGRect(x: x - r1, y: y1 - r1, width: r1 * 2, height: r1 * 2)), with: .color(pal.shaded(index: 0, intensity: 0.5 + 0.5 * max(0, z))))
            ctx.fill(Path(ellipseIn: CGRect(x: x - r2, y: y2 - r2, width: r2 * 2, height: r2 * 2)), with: .color(pal.shaded(index: 4, intensity: 0.5 + 0.5 * max(0, -z))))
        }
    }

    // 40. Cube Field
    private static func drawCubeField(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let count = density == .low ? 10 : (density == .normal ? 16 : 22)
        let focal = min(size.width, size.height) * 0.85
        let unitCube = [
            Vec3(x: -1, y: -1, z: -1), Vec3(x: 1, y: -1, z: -1), Vec3(x: 1, y: 1, z: -1), Vec3(x: -1, y: 1, z: -1),
            Vec3(x: -1, y: -1, z: 1), Vec3(x: 1, y: -1, z: 1), Vec3(x: 1, y: 1, z: 1), Vec3(x: -1, y: 1, z: 1)
        ]
        let edges = [(0,1),(1,2),(2,3),(3,0),(4,5),(5,6),(6,7),(7,4),(0,4),(1,5),(2,6),(3,7)]
        var rng = RetroRNG(seed: 0xC0BE_1996)
        for i in 0..<count {
            let bx = (rng.nextUnit() - 0.5) * 8.0
            let by = (rng.nextUnit() - 0.5) * 4.5
            let z = 1.0 + (1.0 - (t * 2.2 + rng.nextUnit()).truncatingRemainder(dividingBy: 1.0)) * 10.0
            let rx = t * 6.0 + Double(i), ry = t * 8.0 + Double(i) * 0.7
            let pts = unitCube.map { v -> CGPoint in
                let r = v * 0.45
                let rot = r.rotated(rx: rx, ry: ry, rz: 0)
                let s = Double(focal) / max(0.3, rot.z + z)
                return CGPoint(x: cx + CGFloat((rot.x + bx) * s), y: cy + CGFloat((rot.y + by) * s))
            }
            var wire = Path()
            for (a, b) in edges {
                wire.move(to: pts[a]); wire.addLine(to: pts[b])
            }
            ctx.stroke(wire, with: .color(pal.shaded(index: i % 6, intensity: max(0.2, 1.0 - z / 11.0))), lineWidth: 1.6)
        }
    }

    // 41. City Skyline
    private static func drawCitySkyline(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        // Stars
        var starP = Path()
        var srng = RetroRNG(seed: 0xC171_1995)
        for _ in 0..<60 {
            let sx = srng.nextUnit() * Double(w), sy = srng.nextUnit() * Double(h * 0.52)
            starP.addRect(CGRect(x: sx, y: sy, width: 2, height: 2))
        }
        ctx.fill(starP, with: .color(pal.starMid))
        // Moon
        let mr = min(w, h) * 0.06
        ctx.fill(Path(ellipseIn: CGRect(x: w * 0.78 - mr, y: h * 0.18 - mr, width: mr * 2, height: mr * 2)), with: .color(pal.accent))
        // Two parallax skyline layers
        for layer in 0..<2 {
            let count = density == .low ? 10 : 16
            let scroll = CGFloat((t * (layer == 0 ? 4.0 : 10.0)).truncatingRemainder(dividingBy: 1.0))
            let bw = w / CGFloat(count - 2)
            var rng = RetroRNG(seed: UInt64(0x9900 + layer * 77))
            let heights = (0..<count).map { _ in h * CGFloat((layer == 0 ? 0.25 : 0.16) + rng.nextUnit() * 0.34) }
            for i in 0..<count {
                let x = (CGFloat(i) - scroll) * bw
                let bh = heights[i % heights.count]
                let y = h - bh
                ctx.fill(Path(CGRect(x: x, y: y, width: bw + 1, height: bh)), with: .color(layer == 0 ? pal.shaded(index: 5, intensity: 0.22) : Color(white: 0.06)))
                ctx.stroke(Path(CGRect(x: x, y: y, width: bw + 1, height: bh)), with: .color(pal.borderInner.opacity(0.45)), lineWidth: 1)
                if layer == 1 {
                    var wins = Path()
                    var wr = 0
                    var wy = y + 12
                    while wy < h - 18 {
                        var wx = x + 10
                        while wx < x + bw - 14 {
                            if ((wr + i + Int(t * 2.0)) % 5 != 0) {
                                wins.addRect(CGRect(x: wx, y: wy, width: 6, height: 8))
                            }
                            wx += 14; wr += 1
                        }
                        wy += 16
                    }
                    ctx.fill(wins, with: .color(pal.accent.opacity(0.75)))
                }
            }
        }
    }

    // 42. Window Rain
    private static func drawRaindropsGlass(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let drops = density == .low ? 18 : (density == .normal ? 30 : 44)
        var rng = RetroRNG(seed: 0xD209_1997)
        for i in 0..<drops {
            let x = CGFloat(rng.nextUnit()) * w
            let spd = 0.25 + rng.nextUnit() * 0.55
            let y = CGFloat((t * spd * 3.0 + rng.nextUnit() * 5.0).truncatingRemainder(dividingBy: 1.0)) * h
            let r = CGFloat(4 + rng.nextUnit() * 7)
            let trail = r * 5.5
            ctx.stroke(Path { p in p.move(to: CGPoint(x: x, y: max(0, y - trail))); p.addLine(to: CGPoint(x: x, y: y)) }, with: .color(pal.primaryText.opacity(0.28)), lineWidth: r * 0.6)
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r * 1.2, width: r * 2, height: r * 2.4)), with: .color(pal.shaded(index: i % 6, intensity: 0.68)))
            ctx.fill(Path(ellipseIn: CGRect(x: x - r * 0.35, y: y - r * 0.55, width: r * 0.5, height: r * 0.5)), with: .color(pal.starNear))
        }
    }

    // 43. Bounce Ball (Amiga Boing style checkered sphere)
    private static func drawBounceBall(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let r = min(w, h) * 0.16
        let cx = r + StarSimulation.triangleBounce(t * 2.6) * max(1, w - r * 2)
        let gravity = abs(sin(t * 8.0))
        let cy = h - r - 12 - CGFloat(gravity) * (h * 0.58)
        let rot = t * 14.0
        let grid = density == .low ? 6 : 8

        // Shadow
        ctx.fill(Path(ellipseIn: CGRect(x: cx - r * 0.9, y: h - 18, width: r * 1.8, height: 14)), with: .color(pal.borderInner.opacity(0.45)))

        for lat in 0..<grid {
            let p0 = -(.pi / 2) + Double(lat) / Double(grid) * .pi
            let p1 = -(.pi / 2) + Double(lat + 1) / Double(grid) * .pi
            for lon in 0..<(grid * 2) {
                let l0 = Double(lon) / Double(grid) * .pi + rot
                let l1 = Double(lon + 1) / Double(grid) * .pi + rot
                let xm = cos((p0 + p1) * 0.5) * cos((l0 + l1) * 0.5)
                let zm = cos((p0 + p1) * 0.5) * sin((l0 + l1) * 0.5)
                if zm < -0.15 { continue }
                func sp(_ ph: Double, _ lo: Double) -> CGPoint {
                    CGPoint(x: cx + CGFloat(cos(ph) * cos(lo)) * r, y: cy + CGFloat(sin(ph)) * r)
                }
                var q = Path()
                q.addLines([sp(p0, l0), sp(p0, l1), sp(p1, l1), sp(p1, l0)])
                q.closeSubpath()
                let check = ((lat + lon) & 1) == 0
                let shade = max(0.28, zm * 0.95 + xm * 0.15)
                ctx.fill(q, with: .color(check ? pal.shaded(index: 1, intensity: shade) : pal.shaded(index: 5, intensity: shade * 0.85)))
            }
        }
    }

    // 44. Breakout (self-playing demo)
    private static func drawBreakout(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cols = 10, rows = density == .low ? 4 : 5
        let bw = w / CGFloat(cols), bh = h * 0.055
        let topPad = h * 0.10
        let bx = StarSimulation.triangleBounce(t * 4.4) * (w - 20) + 10
        let by = h * 0.34 + StarSimulation.triangleBounce(t * 5.8 + 0.3) * (h * 0.50)

        for r in 0..<rows {
            for c in 0..<cols {
                if ((r * 3 + c + Int(t * 2.0)) % 7 == 0) { continue }
                let rect = CGRect(x: CGFloat(c) * bw + 4, y: topPad + CGFloat(r) * bh + 4, width: bw - 8, height: bh - 8)
                ctx.fill(Path(rect), with: .color(pal.shaded(index: r % 6, intensity: 0.92)))
            }
        }
        let pw = w * 0.16
        let px = max(0, min(w - pw, bx - pw * 0.5))
        ctx.fill(Path(CGRect(x: px, y: h * 0.90, width: pw, height: 14)), with: .color(pal.primaryText))
        ctx.fill(Path(ellipseIn: CGRect(x: bx - 9, y: by - 9, width: 18, height: 18)), with: .color(pal.accent))
    }

    // 45. Pong (self-playing retro match)
    private static func drawPong(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let bx = StarSimulation.triangleBounce(t * 5.2) * (w - 84) + 42
        let by = StarSimulation.triangleBounce(t * 3.7 + 0.25) * (h - 32) + 16
        let ph = h * 0.18
        let p1y = max(12, min(h - ph - 12, by - ph * 0.5 + sin(CGFloat(t) * 8.0) * 18))
        let p2y = max(12, min(h - ph - 12, by - ph * 0.5 - cos(CGFloat(t) * 7.0) * 18))

        // Center dashed line
        var net = Path()
        var y: CGFloat = 12
        while y < h - 12 {
            net.addRect(CGRect(x: w * 0.5 - 3, y: y, width: 6, height: 18))
            y += 32
        }
        ctx.fill(net, with: .color(pal.borderInner.opacity(0.65)))
        ctx.fill(Path(CGRect(x: 24, y: p1y, width: 14, height: ph)), with: .color(pal.primaryText))
        ctx.fill(Path(CGRect(x: w - 38, y: p2y, width: 14, height: ph)), with: .color(pal.primaryText))
        ctx.fill(Path(CGRect(x: bx - 8, y: by - 8, width: 16, height: 16)), with: .color(pal.accent))
    }

    // 46. Snake (autonomous grid trail)
    private static func drawSnake(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cols = 28, rows = 16
        let cw = size.width / CGFloat(cols), ch = size.height / CGFloat(rows)
        let len = density == .low ? 14 : (density == .normal ? 22 : 30)
        let step = Int(t * 48.0)
        for i in 0..<len {
            let k = step - i
            let gx = ((k + (k / cols) % 2 * (cols - 1 - 2 * (k % cols))) % cols + cols) % cols
            let gy = ((k / cols) % rows + rows) % rows
            let f = 1.0 - Double(i) / Double(len)
            ctx.fill(Path(CGRect(x: CGFloat(gx) * cw + 2, y: CGFloat(gy) * ch + 2, width: cw - 4, height: ch - 4)), with: .color(pal.shaded(index: i == 0 ? 3 : 2, intensity: 0.35 + f * 0.68)))
        }
        let fx = (step / 4 + 7) % cols
        let fy = (step / 6 + 5) % rows
        ctx.fill(Path(ellipseIn: CGRect(x: CGFloat(fx) * cw + 4, y: CGFloat(fy) * ch + 4, width: cw - 8, height: ch - 8)), with: .color(pal.shaded(index: 1, intensity: 1.0)))
    }

    // 47. Langton's Ant
    private static func drawLangtonsAnt(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cols = 38, rows = 24
        var grid = [Bool](repeating: false, count: cols * rows)
        var x = cols / 2, y = rows / 2, dir = 0
        let maxSteps = density == .low ? 320 : (density == .normal ? 620 : 950)
        let steps = 40 + Int(t * 140.0) % maxSteps
        let dx = [0, 1, 0, -1], dy = [-1, 0, 1, 0]
        for _ in 0..<steps {
            let idx = y * cols + x
            let on = grid[idx]
            dir = (dir + (on ? 3 : 1)) & 3
            grid[idx] = !on
            x = (x + dx[dir] + cols) % cols
            y = (y + dy[dir] + rows) % rows
        }
        let cw = size.width / CGFloat(cols), ch = size.height / CGFloat(rows)
        var onPath = Path()
        for r in 0..<rows {
            for c in 0..<cols where grid[r * cols + c] {
                onPath.addRect(CGRect(x: CGFloat(c) * cw + 1, y: CGFloat(r) * ch + 1, width: max(1, cw - 2), height: max(1, ch - 2)))
            }
        }
        ctx.fill(onPath, with: .color(pal.primaryText))
        ctx.fill(Path(CGRect(x: CGFloat(x) * cw, y: CGFloat(y) * ch, width: cw, height: ch)), with: .color(pal.accent))
    }

    // 48. Circuit (growing PCB traces)
    private static func drawCircuit(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let traces = density == .low ? 16 : (density == .normal ? 26 : 38)
        let progress = (t * 4.0).truncatingRemainder(dividingBy: 1.0)
        var rng = RetroRNG(seed: 0x1998_FCB1)
        var traceP = Path(), viaP = Path()
        for i in 0..<traces {
            var x = (0.05 + rng.nextUnit() * 0.90) * w
            var y = (0.05 + rng.nextUnit() * 0.90) * h
            traceP.move(to: CGPoint(x: x, y: y))
            viaP.addEllipse(in: CGRect(x: x - 4, y: y - 4, width: 8, height: 8))
            let segs = 3 + rng.nextInt(4)
            let visible = max(1, Int(Double(segs) * min(1.0, progress * 1.4)))
            for s in 0..<visible {
                let len = CGFloat(30 + rng.nextUnit() * 110) * (min(w, h) / 720.0)
                if (s + i) % 2 == 0 { x += (rng.nextUnit() < 0.5 ? -1 : 1) * len }
                else { y += (rng.nextUnit() < 0.5 ? -1 : 1) * len }
                traceP.addLine(to: CGPoint(x: x, y: y))
            }
            viaP.addEllipse(in: CGRect(x: x - 4, y: y - 4, width: 8, height: 8))
        }
        ctx.stroke(traceP, with: .color(pal.primaryText.opacity(0.75)), lineWidth: 2.0)
        ctx.fill(viaP, with: .color(pal.accent))
    }

    // 49. Sonar (expanding concentric pulse pings)
    private static func drawSonar(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let maxR = hypot(size.width, size.height) * 0.54
        let rings = density == .low ? 3 : (density == .normal ? 5 : 7)
        for i in 0..<rings {
            let f = (t * 4.5 + Double(i) / Double(rings)).truncatingRemainder(dividingBy: 1.0)
            let r = maxR * CGFloat(f)
            let alpha = (1.0 - f) * (1.0 - f)
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(pal.primaryText.opacity(alpha)), lineWidth: CGFloat(1.5 + (1.0 - f) * 4.5))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: cx - 6, y: cy - 6, width: 12, height: 12)), with: .color(pal.accent))
    }

    // 50. TV Static (per-pixel VHS/RF snow + rolling sync bar + CH 03 OSD)
    private static func drawTVStatic(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        var s = UInt64(Int(t * 600.0) &* 2654435761) ^ 0x5A17_9C3D
        let barY = Int((t * 3.5).truncatingRemainder(dividingBy: 1.0) * Double(bh))
        for y in 0..<bh {
            let inBar = abs(y - barY) < 9
            let row = y * bw
            for x in 0..<bw {
                s = s &* 6364136223846793005 &+ 1442695040888963407
                let v = Int((s >> 56) & 0xFF)
                let lum = inBar ? (v >> 2) : v
                buf.pixels[row + x] = RetroPixelBuffer.tint(lum, lum, lum, palette: pal)
            }
        }
        buf.drawText5x7("CH 03", x: bw - 48, y: 12, scale: 1, color: RetroPixelBuffer.tint(80, 255, 96, palette: pal))
        buf.drawText5x7("VIDEO", x: 12, y: 12, scale: 1, color: RetroPixelBuffer.tint(80, 255, 96, palette: pal))
        buf.blit(into: &ctx, size: size, smooth: false)
    }
}
