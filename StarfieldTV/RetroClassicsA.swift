import SwiftUI

/// 1991–1998 Classic Screensavers — Group A (25 modes)
enum RetroClassicsA {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        clockText: String
    ) {
        switch mode {
        case .bezier: drawBezier(&context, size, elapsed, density, palette)
        case .marquee: drawMarquee(&context, size, elapsed, palette, clockText.isEmpty ? "STARFIELD.EXE" : clockText)
        case .fishTank: drawFishTank(&context, size, elapsed, density, palette)
        case .moire: drawMoire(&context, size, elapsed, density, palette)
        case .kaleidoscope: drawKaleidoscope(&context, size, elapsed, density, palette)
        case .gameOfLife: drawGameOfLife(&context, size, elapsed, density, palette)
        case .plasma: drawPlasma(&context, size, elapsed, density, palette)
        case .fireworks: drawFireworks(&context, size, elapsed, density, palette)
        case .tunnel3D: drawTunnel3D(&context, size, elapsed, density, palette)
        case .lissajous: drawLissajous(&context, size, elapsed, density, palette)
        case .fire: drawFire(&context, size, elapsed, density, palette)
        case .rain: drawRain(&context, size, elapsed, density, palette)
        case .snowfall: drawSnowfall(&context, size, elapsed, density, palette)
        case .lightning: drawLightning(&context, size, elapsed, density, palette)
        case .spirograph: drawSpirograph(&context, size, elapsed, density, palette)
        case .radar: drawRadar(&context, size, elapsed, density, palette)
        case .bouncingClock: drawBouncingClock(&context, size, elapsed, palette, clockText.isEmpty ? "STARFIELD" : clockText)
        case .rasterBars: drawRasterBars(&context, size, elapsed, density, palette)
        case .ribbons: drawRibbons(&context, size, elapsed, density, palette)
        case .spiral: drawSpiral(&context, size, elapsed, density, palette)
        case .swirl: drawSwirl(&context, size, elapsed, density, palette)
        case .waves: drawWaves(&context, size, elapsed, density, palette)
        case .checkerboard: drawCheckerboard(&context, size, elapsed, density, palette)
        case .gridFlight: drawGridFlight(&context, size, elapsed, density, palette)
        case .starburst: drawStarburst(&context, size, elapsed, density, palette)
        default: break
        }
    }

    // 1. Bézier (Windows 98)
    // 1. Beziers (Authentic Win95 bezier.scr: 4 bouncing control points forming a crisp discrete ring-buffer cubic Bezier ribbon)
    private static func drawBezier(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let trails = pal.mystifyTrails
        let curves = density == .low ? 12 : (density == .normal ? 18 : 26)
        let inset: CGFloat = 14
        let uw = max(1, w - inset * 2), uh = max(1, h - inset * 2)
        // 4 deterministic linear bouncing control points (exact Win95 bezier.scr elastic wall reflection)
        let vels: [(Double, Double, Double, Double)] = [
            (0.18, 0.42, 0.62, 0.51),
            (1.12, 0.85, -0.54, 0.68),
            (0.64, 1.44, 0.71, -0.47),
            (1.68, 0.28, -0.49, -0.63)
        ]
        var ring = Path()
        for i in 0..<curves {
            let st = t * 2.2 - Double(i) * 0.026
            func cp(_ k: Int) -> CGPoint {
                let v = vels[k]
                return CGPoint(
                    x: inset + StarSimulation.triangleBounce(v.0 + st * v.2) * uw,
                    y: inset + StarSimulation.triangleBounce(v.1 + st * v.3) * uh
                )
            }
            ring.move(to: cp(0))
            ring.addCurve(to: cp(3), control1: cp(1), control2: cp(2))
        }
        let strokeCol: Color = pal == .ega
            ? Color(hue: (t * 0.14).truncatingRemainder(dividingBy: 1.0), saturation: 0.94, brightness: 0.98)
            : trails[0].lead
        ctx.stroke(ring, with: .color(strokeCol), lineWidth: RetroRenderStyle.hiDef ? 1.5 : 1.0)
    }

    // 2. Marquee (Windows 3.1/95)
    private static func drawMarquee(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette, _ text: String) {
        let w = size.width, h = size.height
        let banner = "  \(text)  ·  1995 CRT  ·  \(text)  "
        let charUnit = max(10, min(w, h) * 0.022)
        let glyphW = charUnit * 6
        let totalW = CGFloat(banner.count) * glyphW
        let scroll = CGFloat((t * 140.0 * Double(charUnit) * 0.06).truncatingRemainder(dividingBy: Double(totalW + w)))
        let startX = w - scroll
        let baseY = h * 0.5 - charUnit * 3.5 + sin(CGFloat(t) * 6.0) * (h * 0.08)

        var bright = Path()
        var dim = Path()
        for (idx, ch) in banner.uppercased().enumerated() {
            let x0 = startX + CGFloat(idx) * glyphW
            if x0 + glyphW < 0 || x0 > w { continue }
            guard let rows = RetroFont5x7.glyphs[ch] else { continue }
            for (r, bits) in rows.enumerated() {
                for b in 0..<5 where ((bits >> (4 - b)) & 1) == 1 {
                    let rx = x0 + CGFloat(b) * charUnit
                    let ry = baseY + CGFloat(r) * charUnit
                    bright.addRect(CGRect(x: rx, y: ry, width: charUnit * 0.84, height: charUnit * 0.84))
                    dim.addRect(CGRect(x: rx + 2, y: ry + 2, width: charUnit * 0.84, height: charUnit * 0.84))
                }
            }
        }
        ctx.fill(dim, with: .color(pal.wordmarkShadow))
        ctx.fill(bright, with: .color(pal.primaryText))
    }

    // 3. Fish Tank — Original 1991 After Dark "Fish!" (pitch-black pixel-accurate 320x200 sprites)
    private static let pixelFishSprites: [[String]] = [
        // Clownfish
        [
            ".....OOOOO......",
            "...OOWOOOWOO....",
            "OO.OOWOOOWOOO...",
            "OOOOOWOOOWOKOO..",
            "OOOOOWOOOWOOOO..",
            "OO.OOWOOOWOOO...",
            "...OOWOOOWOO....",
            ".....OOOOO......"
        ],
        // Regal Blue Tang
        [
            "....BBBBBBB.....",
            "..BBKKKKKKBBB...",
            "YY.BKKBBKKBBKB..",
            "YYYBKKKKKKBBBB..",
            "YY.BBBBBBBBBB...",
            "....BBBBBBB....."
        ],
        // Yellow Tang
        [
            ".....YYYY.......",
            "...YYYYYYYY.....",
            ".Y.YYYYYYKY.....",
            "YYYYYYYYYYYY....",
            ".Y.YYYYYYYY.....",
            "...YYYYYYYY.....",
            ".....YYYY......."
        ],
        // Moorish / Striped Angelfish
        [
            "......W.........",
            "....WWKWW.......",
            "..WWKWWKWW......",
            "K.WKWWKWWKW.....",
            "KKWKWWKWWKKW....",
            "K.WKWWKWWKW.....",
            "..WWKWWKWW......",
            "....WWKWW......."
        ]
    ]

    private static func drawFishTank(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 200
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.black)

        // Authentic 1991 pixel gravel floor
        let gravelY = bh - 18
        let gBase = RetroPixelBuffer.tint(112, 84, 52, palette: pal)
        let gLight = RetroPixelBuffer.tint(176, 146, 98, palette: pal)
        let gDark = RetroPixelBuffer.tint(68, 48, 28, palette: pal)
        let gBlue = RetroPixelBuffer.tint(86, 124, 148, palette: pal)
        buf.fillRect(0, gravelY, bw, 18, gBase)
        var rng = RetroRNG(seed: 0xF154_1991)
        for _ in 0..<110 {
            let px = rng.nextInt(bw)
            let py = gravelY + rng.nextInt(17)
            let pick = rng.nextInt(3)
            buf.fillRect(px, py, 2, 2, pick == 0 ? gLight : (pick == 1 ? gDark : gBlue))
        }

        // Authentic wavy 1px/2px pixel-art kelp stalks
        let kelpCount = density == .low ? 8 : (density == .normal ? 14 : 20)
        let kelpCol = RetroPixelBuffer.tint(42, 168, 56, palette: pal)
        let kelpHi = RetroPixelBuffer.tint(88, 214, 78, palette: pal)
        for i in 0..<kelpCount {
            let kx = 12 + (i * (bw - 24)) / max(1, kelpCount - 1)
            let kh = 32 + (i * 19) % 44
            for dy in 0..<kh {
                let sway = Int(round(sin(t * 7.5 + Double(i) * 1.1 + Double(dy) * 0.14) * 2.5))
                let py = gravelY - dy
                buf.setPixel(kx + sway, py, (dy & 3) == 0 ? kelpHi : kelpCol)
                buf.setPixel(kx + sway + 1, py, kelpCol)
            }
        }

        // Authentic 1px pixel-art rising bubbles
        let bubbleCol = RetroPixelBuffer.tint(138, 224, 255, palette: pal)
        let bubbleCount = density == .low ? 14 : 26
        for i in 0..<bubbleCount {
            let bx = 18 + (i * 47) % (bw - 36) + Int(round(sin(t * 9.0 + Double(i)) * 2.0))
            let rawY = (t * (1.2 + Double(i % 4) * 0.35) + Double(i) * 0.19).truncatingRemainder(dividingBy: 1.0)
            let by = gravelY - 4 - Int(rawY * Double(gravelY - 12))
            buf.setPixel(bx, by - 1, bubbleCol); buf.setPixel(bx, by + 1, bubbleCol)
            buf.setPixel(bx - 1, by, bubbleCol); buf.setPixel(bx + 1, by, bubbleCol)
        }

        // Authentic crisp pixel-art sprites swimming across pure black water
        let fishPal: [Character: UInt32] = [
            "O": RetroPixelBuffer.tint(255, 118, 24, palette: pal),
            "W": RetroPixelBuffer.tint(248, 250, 255, palette: pal),
            "K": RetroPixelBuffer.tint(16, 18, 24, palette: pal),
            "B": RetroPixelBuffer.tint(38, 114, 248, palette: pal),
            "Y": RetroPixelBuffer.tint(255, 226, 44, palette: pal)
        ]
        let fishCount = density == .low ? 6 : (density == .normal ? 10 : 15)
        for i in 0..<fishCount {
            let dir = i % 2 == 0 ? 1 : -1
            let spd = 0.55 + Double(i % 5) * 0.18
            let rawX = (t * spd + Double(i) * 0.23).truncatingRemainder(dividingBy: 1.24) - 0.12
            let fx = Int((dir > 0 ? rawX : 1.0 - rawX) * Double(bw))
            let fy = 22 + (i * 29) % (gravelY - 44) + Int(round(sin(t * 8.0 + Double(i) * 2.1) * 4.0))
            let spr = pixelFishSprites[i % pixelFishSprites.count]
            let scale = (i % 3 == 0) ? 2 : 1
            for (ry, row) in spr.enumerated() {
                let chars = Array(row)
                for (rx, ch) in chars.enumerated() {
                    guard let col = fishPal[ch] else { continue }
                    let dx = dir > 0 ? rx : (chars.count - 1 - rx)
                    buf.fillRect(fx + dx * scale, fy + ry * scale, scale, scale, col)
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 4. Moiré (After Dark, 1991)
    private static func drawMoire(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let maxR = hypot(w, h) * 0.68
        let rings = density == .low ? 18 : (density == .normal ? 28 : 40)
        let centers = [
            CGPoint(x: w * (0.5 + 0.28 * cos(t * 3.2)), y: h * (0.5 + 0.24 * sin(t * 4.1))),
            CGPoint(x: w * (0.5 + 0.28 * cos(t * 2.7 + 2.4)), y: h * (0.5 + 0.24 * sin(t * 3.5 + 1.5))),
            CGPoint(x: w * (0.5 + 0.20 * sin(t * 4.6)), y: h * (0.5 + 0.22 * cos(t * 2.9)))
        ]
        for (cIdx, c) in centers.enumerated() {
            var p = Path()
            let spacing = maxR / CGFloat(rings)
            let phase = CGFloat((t * 16.0).truncatingRemainder(dividingBy: 1.0)) * spacing
            for i in 0..<rings {
                let r = CGFloat(i) * spacing + phase
                p.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            }
            ctx.stroke(p, with: .color(pal.shaded(index: cIdx * 2, intensity: 0.78)), lineWidth: 1.8)
        }
    }

    // 5. Kaleidoscope (After Dark / Win95)
    private static func drawKaleidoscope(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let rad = min(w, h) * 0.44
        let folds = density == .low ? 6 : (density == .normal ? 8 : 12)
        let shapes = 7

        for k in 0..<shapes {
            let dk = Double(k)
            let r1 = rad * CGFloat(0.18 + 0.72 * (0.5 + 0.5 * sin(t * 3.1 + dk * 1.3)))
            let r2 = rad * CGFloat(0.15 + 0.65 * (0.5 + 0.5 * cos(t * 2.7 + dk * 2.1)))
            let a1 = t * (2.4 + dk * 0.4) + dk
            let a2 = -t * (1.8 + dk * 0.3) + dk * 0.7
            let col = pal.shaded(index: k % 6, intensity: 0.9)

            var p = Path()
            for f in 0..<folds {
                let base = Double(f) * (.pi * 2.0 / Double(folds))
                for mirror in [-1.0, 1.0] {
                    let pt1 = CGPoint(x: cx + CGFloat(cos(base + a1 * mirror)) * r1, y: cy + CGFloat(sin(base + a1 * mirror)) * r1)
                    let pt2 = CGPoint(x: cx + CGFloat(cos(base + a2 * mirror)) * r2, y: cy + CGFloat(sin(base + a2 * mirror)) * r2)
                    p.move(to: pt1)
                    p.addLine(to: pt2)
                }
            }
            ctx.stroke(p, with: .color(col), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        }
    }

    // 6. Conway's Game of Life (auto-stepped deterministically by epoch)
    private static let lifeSeedState: [UInt8] = {
        var rng = RetroRNG(seed: 0x1992_11FE)
        return (0..<(40 * 24)).map { _ in rng.nextUnit() < 0.34 ? 1 : 0 }
    }()

    private static func drawGameOfLife(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cols = 40, rows = 24
        let gen = Int(t * 22.0) % 90
        var grid = lifeSeedState
        var next = grid
        for _ in 0..<gen {
            for y in 0..<rows {
                for x in 0..<cols {
                    var n = 0
                    for dy in -1...1 {
                        for dx in -1...1 where !(dx == 0 && dy == 0) {
                            let nx = (x + dx + cols) % cols
                            let ny = (y + dy + rows) % rows
                            if grid[ny * cols + nx] > 0 { n += 1 }
                        }
                    }
                    let alive = grid[y * cols + x] > 0
                    next[y * cols + x] = (n == 3 || (alive && n == 2)) ? 1 : 0
                }
            }
            swap(&grid, &next)
        }
        let cw = size.width / CGFloat(cols)
        let ch = size.height / CGFloat(rows)
        let gap: CGFloat = density == .high ? 1 : 2
        var livePath = Path()
        var gridPath = Path()
        for y in 0..<rows {
            for x in 0..<cols {
                let rect = CGRect(x: CGFloat(x) * cw + gap * 0.5, y: CGFloat(y) * ch + gap * 0.5, width: max(1, cw - gap), height: max(1, ch - gap))
                if grid[y * cols + x] > 0 {
                    livePath.addRect(rect)
                } else {
                    gridPath.addRect(rect)
                }
            }
        }
        ctx.fill(gridPath, with: .color(pal.borderInner.opacity(0.14)))
        ctx.fill(livePath, with: .color(pal.primaryText))
    }

    // 7. Plasma (1992–1995 demoscene — per-pixel 320×180 VGA plasma)
    private static func drawPlasma(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let baseW = density == .low ? 200 : (density == .normal ? 280 : 320)
        let bw = RetroRenderStyle.hiDef ? (baseW * 3 / 2) : baseW
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let time = t * 14.0
        let invW = 8.0 / Double(bw)
        let invH = 6.0 / Double(bh)
        for y in 0..<bh {
            let ny = Double(y) * invH
            let sy = sin(ny * 1.15 - time * 0.52)
            let dy = ny - 3.0
            let row = y * bw
            for x in 0..<bw {
                let nx = Double(x) * invW
                let v = sin(nx * 1.05 + time * 0.64) + sy
                    + sin((nx + ny) * 0.72 + time * 0.48)
                    + sin(hypot(nx - 4.0 + sin(time * 0.3) * 1.2, dy + cos(time * 0.25) * 0.9) * 1.65 - time * 0.85)
                let h = (v * 0.14 + time * 0.06)
                buf.pixels[row + x] = RetroPixelBuffer.hsv(h, 0.92, 0.95, palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 8. Fireworks (After Dark / Win95)
    private static func drawFireworks(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let bursts = density == .low ? 3 : (density == .normal ? 5 : 7)
        let sparks = density == .low ? 20 : 32
        for b in 0..<bursts {
            let period = 2.6 + Double(b % 3) * 0.7
            let local = (t * 8.0 + Double(b) * 1.37).truncatingRemainder(dividingBy: period)
            let cycle = Int((t * 8.0 + Double(b) * 1.37) / period)
            var rng = RetroRNG(seed: UInt64(cycle &* 7919 &+ b &* 131 &+ 1994))
            let tx = (0.14 + rng.nextUnit() * 0.72) * w
            let ty = (0.18 + rng.nextUnit() * 0.42) * h
            let colorIdx = rng.nextInt(6)

            if local < 0.65 {
                let f = local / 0.65
                let ry = h * (1.0 - f) + ty * f
                var rocket = Path()
                rocket.move(to: CGPoint(x: tx, y: ry + 18))
                rocket.addLine(to: CGPoint(x: tx, y: ry))
                ctx.stroke(rocket, with: .color(pal.accent), lineWidth: 2.5)
            } else {
                let age = local - 0.65
                let fade = max(0.0, 1.0 - age / (period - 0.65))
                let col = pal.shaded(index: colorIdx, intensity: 0.4 + fade * 0.75)
                var p = Path()
                for s in 0..<sparks {
                    let ang = Double(s) / Double(sparks) * .pi * 2.0 + rng.nextUnit() * 0.25
                    let spd = (60.0 + rng.nextUnit() * 140.0) * Double(min(w, h) / 600.0)
                    let sx = tx + cos(ang) * spd * age
                    let sy = ty + sin(ang) * spd * age + 68.0 * age * age
                    let px = tx + cos(ang) * spd * max(0, age - 0.09)
                    let py = ty + sin(ang) * spd * max(0, age - 0.09) + 68.0 * max(0, age - 0.09) * max(0, age - 0.09)
                    p.move(to: CGPoint(x: px, y: py))
                    p.addLine(to: CGPoint(x: sx, y: sy))
                }
                ctx.stroke(p, with: .color(col.opacity(fade)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }
        }
    }

    // 9. 3D Tunnel (1994–1997 demos — per-pixel textured atan2 / 1/r wormhole)
    private static func drawTunnel3D(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let baseW = density == .low ? 200 : (density == .normal ? 280 : 320)
        let bw = RetroRenderStyle.hiDef ? (baseW * 3 / 2) : baseW
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let cx = Double(bw) * 0.5 + sin(t * 5.2) * Double(bw) * 0.12
        let cy = Double(bh) * 0.5 + cos(t * 4.1) * Double(bh) * 0.12
        let shiftX = t * 92.0
        let shiftY = t * 28.0
        let ratio = 28.0 * Double(bh) / 180.0

        for y in 0..<bh {
            let dy = Double(y) - cy
            let row = y * bw
            for x in 0..<bw {
                let dx = Double(x) - cx
                let dist = sqrt(dx * dx + dy * dy)
                if dist < 2.5 {
                    buf.pixels[row + x] = RetroPixelBuffer.black
                    continue
                }
                let u = Int(ratio * 42.0 / dist + shiftX) & 255
                let v = Int((atan2(dy, dx) / .pi + 1.0) * 128.0 + shiftY) & 255
                let xorTex = u ^ v
                let shade = min(1.0, dist / (Double(bh) * 0.42))
                let r = Int(Double((xorTex & 255)) * shade)
                let g = Int(Double(((u & 63) * 4 + (xorTex >> 1)) & 255) * shade * 0.85)
                let b = Int(Double((255 - (xorTex & 127)) ) * shade)
                buf.pixels[row + x] = RetroPixelBuffer.tint(r, g, b, palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 10. Lissajous (CRT oscilloscope)
    private static func drawLissajous(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let rx = w * 0.38, ry = h * 0.38
        let curves = density == .low ? 1 : (density == .normal ? 2 : 3)
        for c in 0..<curves {
            let a = 3.0 + Double(c)
            let b = 4.0 + Double(c)
            let delta = t * (4.0 + Double(c) * 1.1) + Double(c) * 0.9
            let samples = 220
            var trail = Path()
            for i in 0...samples {
                let u = Double(i) / Double(samples) * .pi * 2.0
                let pt = CGPoint(x: cx + CGFloat(sin(a * u + delta)) * rx, y: cy + CGFloat(sin(b * u)) * ry)
                if i == 0 { trail.move(to: pt) } else { trail.addLine(to: pt) }
            }
            ctx.stroke(trail, with: .color(pal.shaded(index: c * 2, intensity: 0.45)), lineWidth: 5)
            ctx.stroke(trail, with: .color(pal.shaded(index: c * 2, intensity: 1.0)), lineWidth: 2)
        }
    }

    // 11. Fire (1993 DOOM/VGA demoscene — per-pixel multi-octave flame + embers)
    private static func drawFire(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = density == .low ? 200 : (density == .normal ? 280 : 320)
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let time = t * 26.0
        for y in 0..<bh {
            let ny = Double(bh - 1 - y) / Double(bh) // 0 at bottom, 1 at top
            let row = y * bw
            for x in 0..<bw {
                let nx = Double(x) / Double(bw)
                let turb = sin(nx * 22.0 + time * 0.9 + ny * 9.0) * 0.14
                    + sin(nx * 47.0 - time * 1.45 + ny * 17.0) * 0.09
                    + cos(nx * 11.0 + time * 0.55 - ny * 6.5) * 0.13
                    + sin((nx * 83.0 + ny * 31.0) - time * 2.2) * 0.05
                let heat = max(0.0, min(1.0, (1.06 - ny * 1.18) + turb * (0.35 + ny * 0.95)))
                let r: Int, g: Int, b: Int
                if heat < 0.08 {
                    r = 0; g = 0; b = 0
                } else if heat < 0.35 {
                    let f = (heat - 0.08) / 0.27
                    r = Int(f * 200); g = Int(f * 24); b = 0
                } else if heat < 0.65 {
                    let f = (heat - 0.35) / 0.30
                    r = 200 + Int(f * 55); g = 24 + Int(f * 176); b = Int(f * 12)
                } else if heat < 0.88 {
                    let f = (heat - 0.65) / 0.23
                    r = 255; g = 200 + Int(f * 55); b = 12 + Int(f * 165)
                } else {
                    let f = (heat - 0.88) / 0.12
                    r = 255; g = 255; b = 177 + Int(f * 78)
                }
                buf.pixels[row + x] = RetroPixelBuffer.tint(r, g, b, palette: pal)
            }
        }
        // Rising glowing embers
        var rng = RetroRNG(seed: 0xF18E_1993)
        for i in 0..<45 {
            let ex = (rng.nextUnit() + sin(t * 8.0 + Double(i)) * 0.03).truncatingRemainder(dividingBy: 1.0)
            let ey = 1.0 - (t * (1.8 + rng.nextUnit() * 1.5) + rng.nextUnit()).truncatingRemainder(dividingBy: 1.0)
            buf.fillRect(Int(abs(ex) * Double(bw)), Int(ey * Double(bh)), 2, 2, RetroPixelBuffer.tint(255, 220, 110, palette: pal))
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 12. Rain (falling drops + expanding puddle ripples)
    private static func drawRain(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let drops = density == .low ? 40 : (density == .normal ? 75 : 115)
        var rng = RetroRNG(seed: 0x2A11_1994)
        var streaks = Path()
        for i in 0..<drops {
            let x0 = rng.nextUnit() * Double(w)
            let spd = 2.2 + rng.nextUnit() * 1.8
            let prog = (t * spd * 3.0 + rng.nextUnit() * 5.0).truncatingRemainder(dividingBy: 1.0)
            let y = CGFloat(prog) * (h + 60) - 30
            let x = CGFloat(x0) - CGFloat(prog) * 28.0
            let len = CGFloat(14 + rng.nextUnit() * 20)
            streaks.move(to: CGPoint(x: x, y: y))
            streaks.addLine(to: CGPoint(x: x - 3, y: y + len))
            if i % 9 == 0 && prog > 0.80 {
                let r = CGFloat((prog - 0.80) / 0.20) * 34.0
                ctx.stroke(Path(ellipseIn: CGRect(x: x - r, y: h * 0.88 - r * 0.35, width: r * 2, height: r * 0.7)), with: .color(pal.primaryText.opacity(1.0 - Double(r / 34.0))), lineWidth: 1.4)
            }
        }
        ctx.stroke(streaks, with: .color(pal.primaryText.opacity(0.68)), lineWidth: 1.4)
    }

    // 13. Snowfall (parallax flakes)
    private static func drawSnowfall(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let flakes = density == .low ? 65 : (density == .normal ? 120 : 185)
        var rng = RetroRNG(seed: 0x5100_1993)
        var near = Path(), far = Path()
        for i in 0..<flakes {
            let depth = 0.35 + rng.nextUnit() * 0.65
            let baseX = rng.nextUnit() * Double(w)
            let prog = (t * depth * 2.4 + rng.nextUnit() * 8.0).truncatingRemainder(dividingBy: 1.0)
            let sway = sin(t * 7.0 * depth + Double(i)) * 22.0 * depth
            let px = ((baseX + sway).truncatingRemainder(dividingBy: Double(w)) + Double(w)).truncatingRemainder(dividingBy: Double(w))
            let py = prog * Double(h)
            let r = CGFloat(depth * 4.2)
            let rect = CGRect(x: CGFloat(px) - r, y: CGFloat(py) - r, width: r * 2, height: r * 2)
            if depth > 0.68 { near.addEllipse(in: rect) } else { far.addEllipse(in: rect) }
        }
        ctx.fill(far, with: .color(pal.starMid))
        ctx.fill(near, with: .color(pal.starNear))
    }

    // 14. Lightning (branching plasma bolts)
    private static func drawLightning(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cycle = Int(t * 9.0)
        let flash = (t * 9.0).truncatingRemainder(dividingBy: 1.0)
        guard flash < 0.72 else { return }
        let fade = 1.0 - flash / 0.72
        let bolts = density == .low ? 1 : 2
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .color(pal.primaryText.opacity(fade * 0.14)))

        var main = Path()
        var branch = Path()
        for b in 0..<bolts {
            var rng = RetroRNG(seed: UInt64(cycle &* 3571 &+ b &* 991 &+ 42))
            var x = (0.20 + rng.nextUnit() * 0.60) * w
            var y: CGFloat = 0
            main.move(to: CGPoint(x: x, y: y))
            let segs = 14
            for s in 1...segs {
                let nx = x + CGFloat((rng.nextUnit() - 0.5) * Double(w) * 0.09)
                let ny = h * CGFloat(s) / CGFloat(segs)
                main.addLine(to: CGPoint(x: nx, y: ny))
                if rng.nextUnit() < 0.35 {
                    branch.move(to: CGPoint(x: nx, y: ny))
                    var bx = nx, by = ny
                    for _ in 0..<4 {
                        bx += CGFloat((rng.nextUnit() - 0.5) * Double(w) * 0.08)
                        by += h * 0.055
                        branch.addLine(to: CGPoint(x: bx, y: by))
                    }
                }
                x = nx; y = ny
            }
        }
        ctx.stroke(branch, with: .color(pal.primaryText.opacity(fade * 0.65)), lineWidth: 1.5)
        ctx.stroke(main, with: .color(pal.primaryText.opacity(fade * 0.45)), lineWidth: 8)
        ctx.stroke(main, with: .color(pal.starNear.opacity(fade)), lineWidth: 2.5)
    }

    // 15. Spirograph
    private static func drawSpirograph(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let scale = min(size.width, size.height) * 0.34
        let layers = density == .low ? 1 : (density == .normal ? 2 : 3)
        for l in 0..<layers {
            let R = 1.0
            let r = 0.28 + Double(l) * 0.09 + 0.08 * sin(t * 1.4 + Double(l))
            let d = 0.45 + 0.22 * cos(t * 1.9 + Double(l) * 1.5)
            let steps = 320
            var p = Path()
            for i in 0...steps {
                let u = Double(i) / Double(steps) * .pi * 12.0 + t * 2.0
                let x = (R - r) * cos(u) + d * cos((R - r) / r * u)
                let y = (R - r) * sin(u) - d * sin((R - r) / r * u)
                let pt = CGPoint(x: cx + CGFloat(x) * scale * 0.72, y: cy + CGFloat(y) * scale * 0.72)
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            ctx.stroke(p, with: .color(pal.shaded(index: l * 2, intensity: 0.92)), lineWidth: 1.8)
        }
    }

    // 16. Radar
    private static func drawRadar(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let R = min(size.width, size.height) * 0.42
        let col = pal.primaryText
        for k in 1...4 {
            let r = R * CGFloat(k) * 0.25
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(col.opacity(0.32)), lineWidth: 1.4)
        }
        var cross = Path()
        cross.move(to: CGPoint(x: cx - R, y: cy)); cross.addLine(to: CGPoint(x: cx + R, y: cy))
        cross.move(to: CGPoint(x: cx, y: cy - R)); cross.addLine(to: CGPoint(x: cx, y: cy + R))
        ctx.stroke(cross, with: .color(col.opacity(0.28)), lineWidth: 1.2)

        let sweep = (t * 9.0).truncatingRemainder(dividingBy: .pi * 2.0)
        for s in 0..<18 {
            let a = sweep - Double(s) * 0.045
            let f = 1.0 - Double(s) / 18.0
            var ray = Path()
            ray.move(to: CGPoint(x: cx, y: cy))
            ray.addLine(to: CGPoint(x: cx + CGFloat(cos(a)) * R, y: cy + CGFloat(sin(a)) * R))
            ctx.stroke(ray, with: .color(col.opacity(f * 0.55)), lineWidth: s == 0 ? 2.5 : 4.0)
        }

        let blips = density == .low ? 5 : (density == .normal ? 9 : 14)
        var rng = RetroRNG(seed: 0x2AD4_1996)
        for _ in 0..<blips {
            let ba = rng.nextUnit() * .pi * 2.0
            let br = R * CGFloat(0.18 + rng.nextUnit() * 0.78)
            var diff = sweep - ba
            while diff < 0 { diff += .pi * 2.0 }
            let alpha = max(0.08, 1.0 - diff / (.pi * 2.0))
            let bx = cx + CGFloat(cos(ba)) * br
            let by = cy + CGFloat(sin(ba)) * br
            ctx.fill(Path(ellipseIn: CGRect(x: bx - 5, y: by - 5, width: 10, height: 10)), with: .color(pal.accent.opacity(alpha)))
        }
    }

    // 17. Bouncing Clock
    private static func drawBouncingClock(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette, _ text: String) {
        let w = size.width, h = size.height
        let unit = max(6, min(w, h) * 0.018)
        let label = text.uppercased()
        let boxW = CGFloat(label.count * 6 - 1) * unit
        let boxH = 7.0 * unit
        let x0 = StarSimulation.triangleBounce(t * 2.2) * max(1, w - boxW - 24) + 12
        let y0 = StarSimulation.triangleBounce(t * 1.65 + 0.3) * max(1, h - boxH - 24) + 12

        var path = Path()
        for (idx, ch) in label.enumerated() {
            guard let rows = RetroFont5x7.glyphs[ch] else { continue }
            for (r, bits) in rows.enumerated() {
                for b in 0..<5 where ((bits >> (4 - b)) & 1) == 1 {
                    path.addRect(CGRect(x: x0 + CGFloat(idx * 6 + b) * unit, y: y0 + CGFloat(r) * unit, width: unit * 0.85, height: unit * 0.85))
                }
            }
        }
        let colorIdx = Int(t * 2.2 + t * 1.65) % 6
        ctx.fill(path, with: .color(pal.shaded(index: colorIdx, intensity: 1.0)))
    }

    // 18. Raster Bars (Amiga/PC copper bars)
    private static func drawRasterBars(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let count = density == .low ? 6 : (density == .normal ? 9 : 12)
        let barH = max(18, h * 0.068)
        var order: [(y: CGFloat, i: Int)] = (0..<count).map { i in
            let y = h * 0.5 + CGFloat(sin(t * 9.0 + Double(i) * 0.55)) * (h * 0.34)
            return (y, i)
        }
        order.sort { $0.y < $1.y }
        for item in order {
            let slices = 7
            let sh = barH / CGFloat(slices)
            for s in 0..<slices {
                let f = 1.0 - abs(Double(s) / Double(slices - 1) - 0.5) * 2.0
                let intensity = 0.25 + f * 0.90
                ctx.fill(Path(CGRect(x: 0, y: item.y - barH * 0.5 + CGFloat(s) * sh, width: w, height: sh + 0.6)), with: .color(pal.shaded(index: item.i % 6, intensity: intensity)))
            }
        }
    }

    // 19. Ribbons
    private static func drawRibbons(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let strands = density == .low ? 5 : (density == .normal ? 8 : 12)
        for s in 0..<strands {
            var p = Path()
            let phase = Double(s) * 0.36
            let segs = 48
            for i in 0...segs {
                let u = Double(i) / Double(segs)
                let x = u * Double(w)
                let y = Double(h) * 0.5 + sin(u * 6.0 + t * 8.0 + phase) * Double(h) * 0.26 + cos(u * 3.0 - t * 5.0 + phase * 1.4) * Double(h) * 0.12
                if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(p, with: .color(pal.shaded(index: s % 6, intensity: 0.92)), lineWidth: 3.0)
        }
    }

    // 20. Spiral
    private static func drawSpiral(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let maxR = min(size.width, size.height) * 0.46
        let dots = density == .low ? 160 : (density == .normal ? 280 : 420)
        let golden = 2.399963229728653
        for i in 0..<dots {
            let f = Double(i) / Double(dots)
            let r = maxR * CGFloat(sqrt(f))
            let a = Double(i) * golden + t * 7.5
            let px = cx + CGFloat(cos(a)) * r
            let py = cy + CGFloat(sin(a)) * r
            let sz = CGFloat(2.5 + (1.0 - f) * 5.5)
            ctx.fill(Path(ellipseIn: CGRect(x: px - sz * 0.5, y: py - sz * 0.5, width: sz, height: sz)), with: .color(pal.shaded(index: i % 6, intensity: 0.35 + (1.0 - f) * 0.7)))
        }
    }

    // 21. Swirl
    private static func drawSwirl(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5 + CGFloat(sin(t * 2.8)) * size.width * 0.08
        let cy = size.height * 0.5 + CGFloat(cos(t * 2.3)) * size.height * 0.08
        let maxR = hypot(size.width, size.height) * 0.52
        let arms = density == .low ? 4 : (density == .normal ? 6 : 9)
        for a in 0..<arms {
            var p = Path()
            let base = Double(a) / Double(arms) * .pi * 2.0
            for s in 0...60 {
                let f = Double(s) / 60.0
                let ang = base + f * 5.2 - t * 9.0
                let r = maxR * CGFloat(f)
                let pt = CGPoint(x: cx + CGFloat(cos(ang)) * r, y: cy + CGFloat(sin(ang)) * r)
                if s == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            ctx.stroke(p, with: .color(pal.shaded(index: a % 6, intensity: 0.9)), lineWidth: 2.6)
        }
    }

    // 22. Waves (stacked perspective oscilloscope ridge)
    private static func drawWaves(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let rows = density == .low ? 10 : (density == .normal ? 16 : 22)
        for r in 0..<rows {
            let f = Double(r) / Double(rows)
            let baseY = h * (0.20 + CGFloat(f) * 0.72)
            var line = Path()
            let segs = 48
            for i in 0...segs {
                let u = Double(i) / Double(segs)
                let x = u * Double(w)
                let env = sin(u * .pi)
                let wave = sin(u * 12.0 + t * 12.0 + f * 4.0) * 28.0 + cos(u * 22.0 - t * 9.0 + f * 7.0) * 12.0
                let y = Double(baseY) - wave * env * (0.5 + f * 0.7)
                if i == 0 { line.move(to: CGPoint(x: x, y: y)) } else { line.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(line, with: .color(pal.ramp(0.25 + f * 0.75)), lineWidth: 2.0)
        }
    }

    // 23. Checkerboard (Mode-7 scrolling horizon plane)
    private static func drawCheckerboard(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let horizon = h * 0.44
        // Subtle sky gradient
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: horizon)), with: .color(pal.shaded(index: 5, intensity: 0.14)))
        let strips = density == .low ? 20 : (density == .normal ? 28 : 38)
        let cols = 12
        for s in 0..<strips {
            let f0 = Double(s) / Double(strips)
            let f1 = Double(s + 1) / Double(strips)
            let y0 = horizon + (h - horizon) * CGFloat(f0 * f0)
            let y1 = horizon + (h - horizon) * CGFloat(f1 * f1)
            let z = 1.0 / max(0.05, f0) + t * 18.0
            let rowIdx = Int(floor(z))
            let shade = 0.18 + f1 * 0.82
            for c in -cols...cols {
                let x00 = w * 0.5 + CGFloat(Double(c) * f0) * w * 0.18
                let x01 = w * 0.5 + CGFloat(Double(c + 1) * f0) * w * 0.18
                let x10 = w * 0.5 + CGFloat(Double(c) * f1) * w * 0.18
                let x11 = w * 0.5 + CGFloat(Double(c + 1) * f1) * w * 0.18
                var q = Path()
                q.move(to: CGPoint(x: x00, y: y0))
                q.addLine(to: CGPoint(x: x01, y: y0))
                q.addLine(to: CGPoint(x: x11, y: y1))
                q.addLine(to: CGPoint(x: x10, y: y1))
                q.closeSubpath()
                let isLight = ((rowIdx + c) & 1) == 0
                ctx.fill(q, with: .color(isLight ? pal.shaded(index: 0, intensity: shade) : pal.shaded(index: 4, intensity: shade * 0.30)))
            }
        }
    }

    // 24. Grid Flight (vector wireframe terrain flyover)
    private static func drawGridFlight(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let horizon = h * 0.38
        // Retro sunset disc
        let sr = min(w, h) * 0.16
        ctx.fill(Path(ellipseIn: CGRect(x: w * 0.5 - sr, y: horizon - sr * 0.72, width: sr * 2, height: sr * 2)), with: .color(pal.accent.opacity(0.65)))
        ctx.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)), with: .color(.black))

        let rows = density == .low ? 10 : (density == .normal ? 14 : 18)
        let cols = 18
        let scroll = (t * 14.0).truncatingRemainder(dividingBy: 1.0)
        var mesh = Path()
        for r in 0..<rows {
            let f = (Double(r) + scroll) / Double(rows)
            let z = 1.0 / max(0.08, f)
            let yBase = horizon + (h - horizon) * CGFloat(f * f)
            for c in 0...cols {
                let nx = (Double(c) / Double(cols) - 0.5) * 2.4
                let x = w * 0.5 + CGFloat(nx * f) * w * 0.85
                let ridge = abs(nx) > 0.35 ? sin(nx * 5.0 + floor(t * 14.0) * 0.4 + Double(r) * 0.6) * 24.0 * f : 0.0
                let pt = CGPoint(x: x, y: yBase - CGFloat(abs(ridge)))
                if c == 0 { mesh.move(to: pt) } else { mesh.addLine(to: pt) }
                if r == 0 && z > 0 { continue }
            }
        }
        // Perspective fan lines
        for c in 0...cols {
            let nx = (Double(c) / Double(cols) - 0.5) * 2.4
            mesh.move(to: CGPoint(x: w * 0.5 + CGFloat(nx) * w * 0.06, y: horizon))
            mesh.addLine(to: CGPoint(x: w * 0.5 + CGFloat(nx) * w * 0.88, y: h))
        }
        ctx.stroke(mesh, with: .color(pal.primaryText.opacity(0.85)), lineWidth: 1.5)
    }

    // 25. Starburst
    private static func drawStarburst(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cx = size.width * 0.5, cy = size.height * 0.5
        let maxR = hypot(size.width, size.height) * 0.56
        let rays = density == .low ? 24 : (density == .normal ? 40 : 60)
        for i in 0..<rays {
            let a = Double(i) / Double(rays) * .pi * 2.0 + t * 2.2
            let prog = (t * 8.0 + Double(i) * 0.13).truncatingRemainder(dividingBy: 1.0)
            let r0 = maxR * CGFloat(prog * prog)
            let r1 = maxR * CGFloat(min(1.0, (prog + 0.18) * (prog + 0.18)))
            var p = Path()
            p.move(to: CGPoint(x: cx + CGFloat(cos(a)) * r0, y: cy + CGFloat(sin(a)) * r0))
            p.addLine(to: CGPoint(x: cx + CGFloat(cos(a)) * r1, y: cy + CGFloat(sin(a)) * r1))
            ctx.stroke(p, with: .color(pal.shaded(index: i % 6, intensity: 0.4 + prog * 0.7)), style: StrokeStyle(lineWidth: CGFloat(1.5 + prog * 3.5), lineCap: .round))
        }
    }
}
