import SwiftUI

/// 8/16-Bit Vintage Computer Screensavers (C64, Amiga, Atari ST, ZX Spectrum, BBC, Acorn, X68000, PC-98, MSX, Apple II — 28 modes)
enum RetroComputers {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        switch mode {
        case .c64TenPrint: drawC64TenPrint(&context, size, elapsed, palette)
        case .c64Basic: drawC64Basic(&context, size, elapsed, palette)
        case .c64Rasters: drawC64Rasters(&context, size, elapsed, palette)
        case .c64Dycp: drawC64Dycp(&context, size, elapsed, palette)
        case .c64Sprites: drawC64Sprites(&context, size, elapsed, density, palette)
        case .amigaGuru: drawAmigaGuru(&context, size, elapsed, palette)
        case .amigaVectorBalls: drawAmigaVectorBalls(&context, size, elapsed, palette)
        case .amigaGlenz: drawAmigaGlenz(&context, size, elapsed, palette)
        case .amigaTwister: drawAmigaTwister(&context, size, elapsed, palette)
        case .amigaBobs: drawAmigaBobs(&context, size, elapsed, density, palette)
        case .stTunnel: drawSTTunnel(&context, size, elapsed, density, palette)
        case .stPalette: drawSTPalette(&context, size, elapsed, palette)
        case .stCubes: drawSTCubes(&context, size, elapsed, palette)
        case .stWave: drawSTWave(&context, size, elapsed, palette)
        case .zxTapeLoader: drawZXTapeLoader(&context, size, elapsed, palette)
        case .zxAttrClash: drawZXAttrClash(&context, size, elapsed, palette)
        case .zxElite: drawZXElite(&context, size, elapsed, palette)
        case .bbcTeletext: drawBBCTeletext(&context, size, elapsed, palette)
        case .acornSolid: drawAcornSolid(&context, size, elapsed, palette)
        case .acornMandel: drawAcornPlasma(&context, size, elapsed, palette)
        case .x68kCybergrid: drawX68kGrid(&context, size, elapsed, palette)
        case .x68kStarlanes: drawX68kStarlanes(&context, size, elapsed, density, palette)
        case .pc98Sunset: drawPC98Sunset(&context, size, elapsed, palette)
        case .pc98Kanji: drawPC98Terminal(&context, size, elapsed, density, palette)
        case .msxSprites: drawMSXWaves(&context, size, elapsed, palette)
        case .msxCity: drawMSXCity(&context, size, elapsed, palette)
        case .a2Hgr: drawApple2HGR(&context, size, elapsed, palette)
        case .a2Lores: drawApple2Lores(&context, size, elapsed, palette)
        default: break
        }
    }

    // 1. C64: 10 PRINT CHR$(205.5+RND(1)); : GOTO 10
    private static func drawC64TenPrint(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let bg = RetroPixelBuffer.tint(64, 49, 141, palette: pal)
        let fg = RetroPixelBuffer.tint(120, 105, 196, palette: pal)
        buf.clear(bg)
        let cell = 10
        let cols = bw / cell, rows = bh / cell
        let scroll = Int(t * 28.0)
        for r in 0..<rows {
            for c in 0..<cols {
                let h = ((c &* 73856093) ^ ((r + scroll) &* 19349663)) & 1
                let x0 = c * cell, y0 = r * cell
                if h == 0 {
                    buf.drawLine(x0, y0, x0 + cell - 1, y0 + cell - 1, fg)
                    buf.drawLine(x0 + 1, y0, x0 + cell - 1, y0 + cell - 2, fg)
                } else {
                    buf.drawLine(x0 + cell - 1, y0, x0, y0 + cell - 1, fg)
                    buf.drawLine(x0 + cell - 2, y0, x0, y0 + cell - 2, fg)
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 2. C64: READY Cursor (Commodore 64 BASIC V2 boot screen)
    private static func drawC64Basic(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let border = RetroPixelBuffer.tint(120, 105, 196, palette: pal)
        let bg = RetroPixelBuffer.tint(64, 49, 141, palette: pal)
        buf.clear(border)
        buf.fillRect(16, 14, bw - 32, bh - 28, bg)
        buf.drawText5x7("**** COMMODORE 64 BASIC V2 ****", x: 64, y: 24, color: border)
        buf.drawText5x7("64K RAM SYSTEM  38911 BASIC BYTES FREE", x: 42, y: 40, color: border)
        buf.drawText5x7("READY.", x: 24, y: 60, color: border)
        let cmd = "LOAD \"STARFIELD\",8,1"
        let typed = min(cmd.count, Int((t * 32.0).truncatingRemainder(dividingBy: 36.0)))
        buf.drawText5x7(String(cmd.prefix(typed)), x: 24, y: 74, color: border)
        if Int(t * 20.0) % 2 == 0 {
            buf.fillRect(24 + typed * 6, 74, 6, 7, border)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 3. C64: VIC-II Rasters (classic 16-color horizontal copper bars)
    private static func drawC64Rasters(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(0x000000FF)
        let colors: [(Int, Int, Int)] = [(200, 60, 60), (60, 210, 90), (80, 140, 240), (240, 220, 70), (220, 90, 220), (80, 230, 230)]
        for i in 0..<6 {
            let cy = Int((0.5 + 0.36 * sin(t * 9.0 + Double(i) * 0.72)) * Double(bh))
            let (cr, cg, cb) = colors[i]
            for dy in -12...12 {
                let f = 1.0 - abs(Double(dy)) / 13.0
                buf.fillRect(0, cy + dy, bw, 1, RetroPixelBuffer.tint(Int(Double(cr) * f), Int(Double(cg) * f), Int(Double(cb) * f), palette: pal))
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 4. C64: DYCP Scroller (Different Y Character Position sine scroller)
    private static func drawC64Dycp(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.tint(18, 12, 48, palette: pal))
        let msg = "   GREETINGS FROM 1986 COMMODORE 64 DEMOSCENE - STARFIELD TV   "
        let chars = Array(msg)
        let scrollX = Int(t * 180.0)
        for i in 0..<24 {
            let x = (i * 14) - (scrollX % 14)
            let idx = (i + scrollX / 14) % chars.count
            let y = bh / 2 + Int(sin(Double(x) * 0.035 + t * 14.0) * 42.0)
            let col = RetroPixelBuffer.hsv(Double(i) / 24.0 + t * 0.2, 0.85, 0.98, palette: pal)
            buf.drawText5x7(String(chars[idx]), x: x, y: y, scale: 2, color: col)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 5. C64: Sprite Multiplexer (swirling Lissajous ring of 8-bit hardware sprites)
    private static func drawC64Sprites(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.tint(20, 14, 52, palette: pal))
        let count = density == .low ? 20 : 36
        for i in 0..<count {
            let a = t * 9.0 + Double(i) * 0.28
            let x = Int(Double(bw) * (0.5 + 0.38 * sin(a)))
            let y = Int(Double(bh) * (0.5 + 0.36 * cos(a * 1.5)))
            buf.fillShadedSphere(x, y, 7, r: 90 + (i * 29) % 160, g: 120 + (i * 53) % 130, b: 220, palette: pal)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 6. Amiga: Guru Meditation (blinking red alert banner over Workbench)
    private static func drawAmigaGuru(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(0x000000FF)
        let red = RetroPixelBuffer.tint(235, 32, 32, palette: pal)
        let blink = Int(t * 14.0) % 2 == 0
        if blink {
            buf.fillRect(16, 18, bw - 32, 4, red)
            buf.fillRect(16, 68, bw - 32, 4, red)
            buf.fillRect(16, 18, 4, 54, red)
            buf.fillRect(bw - 20, 18, 4, 54, red)
        }
        buf.drawText5x7("SOFTWARE FAILURE.  PRESS LEFT MOUSE BUTTON.", x: 30, y: 30, color: red)
        buf.drawText5x7("GURU MEDITATION #00000004.00001985", x: 56, y: 48, color: red)
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 7. Amiga: Vector Balls (depth-sorted shaded 3D chrome spheres forming a rotating cube)
    private static func drawAmigaVectorBalls(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.tint(8, 12, 28, palette: pal))
        var pts: [(x: Int, y: Int, z: Double, idx: Int)] = []
        let rx = t * 5.2, ry = t * 6.8
        for ix in -1...1 {
            for iy in -1...1 {
                for iz in -1...1 {
                    let v = Vec3(x: Double(ix), y: Double(iy), z: Double(iz)).rotated(rx: rx, ry: ry, rz: 0.4)
                    let z = v.z + 4.4
                    let sx = Int(Double(bw) * 0.5 + v.x / z * 120.0)
                    let sy = Int(Double(bh) * 0.5 + v.y / z * 120.0)
                    pts.append((sx, sy, z, (ix + 1) + (iy + 1) * 3))
                }
            }
        }
        pts.sort { $0.z > $1.z }
        for p in pts {
            let r = max(4, Int(26.0 / p.z))
            buf.fillShadedSphere(p.x, p.y, r, r: 90 + (p.idx * 24) % 160, g: 185, b: 250, palette: pal)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 8. Amiga: Glenz Vectors (translucent faceted crystal octahedron)
    private static func drawAmigaGlenz(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let focal = min(w, h) * 0.72
        let rx = t * 5.0, ry = t * 6.2
        let verts = [
            Vec3(x: 0, y: -1.4, z: 0), Vec3(x: 1.1, y: 0, z: 0), Vec3(x: 0, y: 0, z: 1.1),
            Vec3(x: -1.1, y: 0, z: 0), Vec3(x: 0, y: 0, z: -1.1), Vec3(x: 0, y: 1.4, z: 0)
        ].map { $0.rotated(rx: rx, ry: ry, rz: t * 2.1) }
        let tris = [[0,1,2],[0,2,3],[0,3,4],[0,4,1],[5,2,1],[5,3,2],[5,4,3],[5,1,4]]
        for (i, tri) in tris.enumerated() {
            var p = Path()
            for (k, idx) in tri.enumerated() {
                let v = verts[idx]
                let z = v.z + 3.8
                let pt = CGPoint(x: cx + CGFloat(v.x / z) * focal, y: cy + CGFloat(v.y / z) * focal)
                if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            p.closeSubpath()
            ctx.fill(p, with: .color(pal.shaded(index: i % 2 == 0 ? 0 : 4, intensity: 0.95).opacity(0.45)))
            ctx.stroke(p, with: .color(pal.starNear.opacity(0.8)), lineWidth: 1.8)
        }
    }

    // 9. Amiga: Twister Bar (rotating ribbed 3D twisted vertical column)
    private static func drawAmigaTwister(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.tint(10, 8, 22, palette: pal))
        let cx = Double(bw) * 0.5
        let rad = 46.0
        for y in 0..<bh {
            let a = t * 14.0 + Double(y) * 0.025 + sin(t * 5.0 + Double(y) * 0.015) * 1.6
            let x0 = cx + sin(a) * rad
            let x1 = cx + sin(a + .pi * 0.5) * rad
            let x2 = cx + sin(a + .pi) * rad
            let x3 = cx + sin(a + .pi * 1.5) * rad
            let spans: [(Double, Double, Int)] = [(x0, x1, 0), (x1, x2, 1), (x2, x3, 2), (x3, x0, 3)]
            let cols: [(Int, Int, Int)] = [(60, 220, 255), (255, 80, 140), (255, 220, 60), (90, 240, 120)]
            for (lx, rx, ci) in spans where rx > lx {
                let width = rx - lx
                let shade = min(1.0, width / (rad * 1.4))
                let (cr, cg, cb) = cols[ci]
                buf.fillRect(Int(lx), y, max(1, Int(width)), 1,
                             RetroPixelBuffer.tint(Int(Double(cr) * shade), Int(Double(cg) * shade), Int(Double(cb) * shade), palette: pal))
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 10. Amiga: Unlimited Bobs (overlapping trail of blitted metallic orbs)
    private static func drawAmigaBobs(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(0x000000FF)
        let count = density == .low ? 32 : 54
        for i in 0..<count {
            let st = t * 10.0 - Double(i) * 0.06
            let x = Int(Double(bw) * (0.5 + 0.40 * sin(st * 1.3) * cos(st * 0.45)))
            let y = Int(Double(bh) * (0.5 + 0.38 * sin(st * 1.9)))
            let f = 1.0 - Double(i) / Double(count)
            buf.fillShadedSphere(x, y, 10, r: Int(255 * f), g: Int(180 * f), b: Int(90 + 165 * f), palette: pal)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 11–14. Atari ST (Star Tunnel, Palette Cycle, Wire Cubes, Blitter Wave)
    private static func drawSTTunnel(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let rings = density == .low ? 12 : 20
        for i in 0..<rings {
            let z = (Double(i) + (1.0 - (t * 8.0).truncatingRemainder(dividingBy: 1.0))) * 0.4
            let r = min(w, h) * 0.65 / CGFloat(max(0.25, z))
            for k in 0..<16 {
                let a = Double(k) / 16.0 * .pi * 2.0 + z * 0.35 + t * 3.0
                let px = cx + CGFloat(cos(a)) * r
                let py = cy + CGFloat(sin(a)) * r
                ctx.fill(Path(CGRect(x: px - 2, y: py - 2, width: 4, height: 4)), with: .color(pal.shaded(index: i % 6, intensity: max(0.25, 1.0 - z * 0.14))))
            }
        }
    }

    private static func drawSTPalette(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 240, bh = 135
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let shift = t * 18.0
        for y in 0..<bh {
            let row = y * bw
            for x in 0..<bw {
                let dx = Double(x - bw / 2), dy = Double(y - bh / 2)
                let d = hypot(dx, dy) * 0.08 + atan2(dy, dx) * 1.5
                buf.pixels[row + x] = RetroPixelBuffer.hsv(d * 0.15 - shift * 0.05, 0.90, 0.92, palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    private static func drawSTCubes(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let focal = min(w, h) * 0.6
        let edges = [(0,1),(1,2),(2,3),(3,0),(4,5),(5,6),(6,7),(7,4),(0,4),(1,5),(2,6),(3,7)]
        let base: [Vec3] = [
            Vec3(x: -1, y: -1, z: -1), Vec3(x: 1, y: -1, z: -1), Vec3(x: 1, y: 1, z: -1), Vec3(x: -1, y: 1, z: -1),
            Vec3(x: -1, y: -1, z:  1), Vec3(x: 1, y: -1, z:  1), Vec3(x: 1, y: 1, z:  1), Vec3(x: -1, y: 1, z:  1)
        ]
        for c in 0..<4 {
            let ox = w * (0.2 + CGFloat(c) * 0.2)
            let oy = h * (0.5 + CGFloat(sin(t * 6.0 + Double(c))) * 0.18)
            let rot = base.map { $0.rotated(rx: t * 5.0 + Double(c), ry: t * 6.5 - Double(c), rz: 0) }
            var p = Path()
            for (a, b) in edges {
                let va = rot[a], vb = rot[b]
                p.move(to: CGPoint(x: ox + CGFloat(va.x / (va.z + 5.5)) * focal, y: oy + CGFloat(va.y / (va.z + 5.5)) * focal))
                p.addLine(to: CGPoint(x: ox + CGFloat(vb.x / (vb.z + 5.5)) * focal, y: oy + CGFloat(vb.y / (vb.z + 5.5)) * focal))
            }
            ctx.stroke(p, with: .color(pal.shaded(index: c, intensity: 0.95)), lineWidth: 2.0)
        }
    }

    private static func drawSTWave(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        for i in 0..<18 {
            var p = Path()
            for x in stride(from: 0, through: Int(w), by: 16) {
                let nx = Double(x) / Double(w)
                let y = h * 0.5 + CGFloat(sin(nx * 10.0 + t * 12.0 + Double(i) * 0.35) * cos(nx * 4.0 - t * 5.0)) * h * 0.34
                if x == 0 { p.move(to: CGPoint(x: CGFloat(x), y: y)) } else { p.addLine(to: CGPoint(x: CGFloat(x), y: y)) }
            }
            ctx.stroke(p, with: .color(pal.shaded(index: i % 6, intensity: 0.85)), lineWidth: 2.0)
        }
    }

    // 15–17. ZX Spectrum (Tape Loader, Attribute Clash, Wireframe Elite Ship)
    private static func drawZXTapeLoader(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 256, bh = 192
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let cyan = RetroPixelBuffer.tint(0, 215, 215, palette: pal)
        let red = RetroPixelBuffer.tint(215, 0, 0, palette: pal)
        let yellow = RetroPixelBuffer.tint(215, 215, 0, palette: pal)
        let blue = RetroPixelBuffer.tint(0, 0, 215, palette: pal)
        let isData = Int(t * 4.0) % 2 == 0
        for y in 0..<bh {
            let stripe = isData ? (((y + Int(t * 220.0)) >> 2) & 1) : (((y + Int(t * 90.0)) >> 3) & 1)
            let c = isData ? (stripe == 0 ? yellow : blue) : (stripe == 0 ? cyan : red)
            buf.fillRect(0, y, bw, 1, c)
        }
        buf.fillRect(28, 24, bw - 56, bh - 48, RetroPixelBuffer.tint(210, 210, 210, palette: pal))
        buf.drawText5x7("BYTES: STARFIELD", x: 40, y: 36, color: 0x000000FF)
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    private static func drawZXAttrClash(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let cols = 32, rows = 24
        let cw = size.width / CGFloat(cols), ch = size.height / CGFloat(rows)
        let sx = Int((0.5 + 0.35 * sin(t * 7.0)) * Double(cols))
        let sy = Int((0.5 + 0.35 * cos(t * 5.5)) * Double(rows))
        for r in 0..<rows {
            for c in 0..<cols {
                let near = abs(c - sx) <= 2 && abs(r - sy) <= 2
                let col = near ? pal.shaded(index: 3, intensity: 1.0) : pal.shaded(index: (r + c) % 6, intensity: 0.45)
                ctx.fill(Path(CGRect(x: CGFloat(c) * cw, y: CGFloat(r) * ch, width: cw - 1, height: ch - 1)), with: .color(col))
            }
        }
    }

    private static func drawZXElite(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        // Classic Cobra Mk III wireframe spacecraft rotating in deep space
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let focal = min(w, h) * 0.72
        let verts = [
            Vec3(x: 0, y: 0, z: 1.8), Vec3(x: -1.6, y: 0.1, z: -0.9), Vec3(x: 1.6, y: 0.1, z: -0.9),
            Vec3(x: -0.6, y: -0.45, z: -0.6), Vec3(x: 0.6, y: -0.45, z: -0.6), Vec3(x: 0, y: 0.45, z: -0.8)
        ].map { $0.rotated(rx: t * 3.8, ry: t * 5.2, rz: t * 2.0) }
        let edges = [(0,1),(0,2),(0,3),(0,4),(1,3),(2,4),(3,4),(1,5),(2,5),(3,5),(4,5),(1,2)]
        var p = Path()
        for (a, b) in edges {
            let va = verts[a], vb = verts[b]
            p.move(to: CGPoint(x: cx + CGFloat(va.x / (va.z + 4.5)) * focal, y: cy + CGFloat(va.y / (va.z + 4.5)) * focal))
            p.addLine(to: CGPoint(x: cx + CGFloat(vb.x / (vb.z + 4.5)) * focal, y: cy + CGFloat(vb.y / (vb.z + 4.5)) * focal))
        }
        ctx.stroke(p, with: .color(pal.primaryText), lineWidth: 2.2)
    }

    // 18–20. BBC Micro Mode 7 Teletext, Acorn Archimedes Solid 3D, RISC Plasma
    private static func drawBBCTeletext(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(0x000000FF)
        let yel = RetroPixelBuffer.tint(255, 255, 0, palette: pal)
        let cyn = RetroPixelBuffer.tint(0, 255, 255, palette: pal)
        let wht = RetroPixelBuffer.tint(255, 255, 255, palette: pal)
        let blu = RetroPixelBuffer.tint(0, 0, 210, palette: pal)
        buf.fillRect(0, 0, bw, 18, blu)
        buf.drawText5x7("P100  BBC CEEFAX  100", x: 10, y: 5, color: yel)
        let sec = Int(t * 10.0) % 60
        buf.drawText5x7(String(format: "19:86:%02d", sec), x: bw - 62, y: 5, color: wht)
        buf.drawText5x7("BBC MICRO MODE 7 TELETEXT", x: 16, y: 30, color: cyn)
        buf.drawText5x7("101 NEWS HEADLINES ........ 101", x: 16, y: 52, color: wht)
        buf.drawText5x7("300 SPORT & SCORES ........ 300", x: 16, y: 68, color: wht)
        buf.drawText5x7("400 WEATHER FORECAST ...... 400", x: 16, y: 84, color: wht)
        buf.drawText5x7("600 TV & RADIO GUIDE ...... 600", x: 16, y: 100, color: wht)
        buf.fillRect(0, bh - 18, bw, 18, RetroPixelBuffer.tint(180, 0, 0, palette: pal))
        buf.drawText5x7("RED:NEWS  GRN:SPORT  YEL:TV", x: 24, y: bh - 13, color: yel)
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    private static func drawAcornSolid(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        drawAmigaGlenz(&ctx, size, t * 1.35, pal)
    }

    private static func drawAcornPlasma(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        drawSTPalette(&ctx, size, t * 1.4, pal)
    }

    // 21–28. Sharp X68000, NEC PC-98, MSX, Apple II
    private static func drawX68kGrid(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let horizon = h * 0.44
        // Retrowave sun
        let sr = min(w, h) * 0.16
        ctx.fill(Path(ellipseIn: CGRect(x: w * 0.5 - sr, y: horizon - sr * 0.85, width: sr * 2, height: sr * 2)), with: .color(pal.shaded(index: 4, intensity: 0.95)))
        // Perspective neon floor grid
        var grid = Path()
        for i in -10...10 {
            grid.move(to: CGPoint(x: w * 0.5 + CGFloat(i) * w * 0.04, y: horizon))
            grid.addLine(to: CGPoint(x: w * 0.5 + CGFloat(i) * w * 0.18, y: h))
        }
        let scroll = (t * 8.0).truncatingRemainder(dividingBy: 1.0)
        for r in 0..<12 {
            let f = pow((Double(r) + scroll) / 12.0, 2.0)
            let y = horizon + (h - horizon) * CGFloat(f)
            grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: w, y: y))
        }
        ctx.stroke(grid, with: .color(pal.shaded(index: 0, intensity: 0.95)), lineWidth: 1.8)
    }

    private static func drawX68kStarlanes(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let count = density == .low ? 40 : 80
        var rng = RetroRNG(seed: 0x6800_057A)
        for i in 0..<count {
            let y = CGFloat(rng.nextUnit()) * h
            let spd = 1.5 + rng.nextUnit() * 3.5
            let x = CGFloat(1.0 - (t * spd * 2.2 + rng.nextUnit()).truncatingRemainder(dividingBy: 1.0)) * w
            let len = CGFloat(18 + spd * 14)
            ctx.fill(Path(CGRect(x: x, y: y, width: len, height: 2.5)), with: .color(pal.shaded(index: i % 6, intensity: 0.95)))
        }
    }

    private static func drawPC98Sunset(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 240, bh = 135
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let sunY = Double(bh) * (0.48 + 0.08 * sin(t * 2.5))
        for y in 0..<bh {
            let ny = Double(y) / Double(bh)
            let row = y * bw
            for x in 0..<bw {
                let dither = RetroPixelBuffer.bayer4(x, y) * 0.14
                let dist = hypot(Double(x - bw / 2), Double(y) - sunY)
                if dist < 28.0 && y < Int(Double(bh) * 0.62) {
                    buf.pixels[row + x] = RetroPixelBuffer.tint(255, 220, 70, palette: pal)
                } else if ny < 0.62 {
                    let v = min(1.0, ny / 0.62 + dither)
                    buf.pixels[row + x] = RetroPixelBuffer.tint(Int(40 + v * 200), Int(18 + v * 75), Int(95 - v * 50), palette: pal)
                } else {
                    let wave = sin(Double(x) * 0.18 + t * 14.0 + Double(y) * 0.5) * 0.1
                    let v = min(1.0, max(0.0, (ny - 0.62) / 0.38 + wave + dither))
                    buf.pixels[row + x] = RetroPixelBuffer.tint(Int(30 + (1 - v) * 160), Int(20 + (1 - v) * 60), Int(80 + v * 40), palette: pal)
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    private static func drawPC98Terminal(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        RetroWorkstation.draw(mode: .x11GLMatrix, context: &ctx, size: size, elapsed: t * 1.15, density: density, palette: pal)
    }

    private static func drawMSXWaves(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        drawSTWave(&ctx, size, t * 1.2, pal)
    }

    private static func drawMSXCity(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let scroll = CGFloat((t * 140.0).truncatingRemainder(dividingBy: Double(w)))
        for layer in 0..<2 {
            let count = 14
            let bw = w / CGFloat(count)
            var rng = RetroRNG(seed: UInt64(0x1985_C177 + layer * 99))
            for i in 0..<(count * 2) {
                let bh = h * CGFloat(0.16 + rng.nextUnit() * (layer == 0 ? 0.34 : 0.22))
                let bx = CGFloat(i) * bw - scroll * (layer == 0 ? 0.5 : 1.0)
                if bx + bw < 0 || bx > w { continue }
                ctx.fill(Path(CGRect(x: bx, y: h - bh, width: bw - 2, height: bh)),
                         with: .color(pal.shaded(index: layer == 0 ? 5 : 4, intensity: layer == 0 ? 0.28 : 0.45)))
            }
        }
    }

    private static func drawApple2HGR(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let R = min(w, h) * 0.34, r = R * 0.37, d = R * 0.62
        var p = Path()
        for i in 0...260 {
            let a = Double(i) * 0.14 + t * 3.0
            let x = cx + CGFloat((R - r) * cos(a) + d * cos((R - r) / r * a))
            let y = cy + CGFloat((R - r) * sin(a) - d * sin((R - r) / r * a))
            if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
        }
        ctx.stroke(p, with: .color(pal.shaded(index: 2, intensity: 0.98)), lineWidth: 2.2)
    }

    private static func drawApple2Lores(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let cols = 40, rows = 40
        let cw = size.width / CGFloat(cols), ch = size.height / CGFloat(rows)
        let phase = Int(t * 16.0)
        for r in 0..<rows {
            for c in 0..<cols {
                let v = ((c ^ r) + phase + abs(c - 20) + abs(r - 20)) % 6
                ctx.fill(Path(CGRect(x: CGFloat(c) * cw, y: CGFloat(r) * ch, width: cw + 0.5, height: ch + 0.5)),
                         with: .color(pal.shaded(index: v, intensity: 0.85)))
            }
        }
    }
}
