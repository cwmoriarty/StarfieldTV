import SwiftUI

/// Mac OS X PowerPC G3/G4/G5 Era Screensavers (10.0 Cheetah – 10.5 Leopard, 15 modes)
enum RetroMacOSPPC {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        switch mode {
        case .osxFlurry: drawFlurry(&context, size, elapsed, density, palette)
        case .osxSpectrum: drawSpectrum(&context, size, elapsed, palette)
        case .osxArabesque: drawArabesque(&context, size, elapsed, density, palette)
        case .osxShell: drawShell(&context, size, elapsed, density, palette)
        case .osxRSS: drawRSS(&context, size, elapsed, palette)
        case .osxComputerName: drawComputerName(&context, size, elapsed, palette)
        case .osxWordOfTheDay: drawWordOfTheDay(&context, size, elapsed, palette)
        case .osxITunes: drawITunesArtwork(&context, size, elapsed, density, palette)
        case .osxAbstract: drawKenBurnsPhoto(&context, size, elapsed, theme: 0, palette: palette)
        case .osxCosmos: drawKenBurnsPhoto(&context, size, elapsed, theme: 1, palette: palette)
        case .osxBeach: drawKenBurnsPhoto(&context, size, elapsed, theme: 2, palette: palette)
        case .osxForest: drawKenBurnsPhoto(&context, size, elapsed, theme: 3, palette: palette)
        case .osxNaturePatterns: drawKenBurnsPhoto(&context, size, elapsed, theme: 4, palette: palette)
        case .osxPaperShadow: drawPaperShadow(&context, size, elapsed, density, palette)
        case .osxFloatingApple: drawAquaApple(&context, size, elapsed, palette)
        default: break
        }
    }

    // 1. OS X: Flurry (10.2 Jaguar — silky additive glowing multi-stream particle ribbons on deep black)
    private static func drawFlurry(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.black)
        let streams = density == .low ? 5 : (density == .normal ? 7 : 9)
        let tailSteps = density == .low ? 44 : 68
        let cx = Double(bw) * 0.5, cy = Double(bh) * 0.5
        let time = t * 12.0

        // Bright pulsing core star
        let coreX = Int(cx + sin(time * 0.52) * 26.0)
        let coreY = Int(cy + cos(time * 0.43) * 18.0)
        buf.drawGlowDisk(coreX, coreY, radius: 18, r: 95, g: 135, b: 225, palette: pal)

        for s in 0..<streams {
            let ds = Double(s)
            let hueBase = (ds / Double(streams) * 0.85 + t * 0.35).truncatingRemainder(dividingBy: 1.0)
            for k in 0..<tailSteps {
                let f = 1.0 - Double(k) / Double(tailSteps)
                let st = time - Double(k) * 0.048
                let spread = (1.0 - f) * 72.0 + 14.0 * sin(st * 0.85 + ds * 1.3)
                let ang = st * (1.15 + ds * 0.14) + ds * (.pi * 2.0 / Double(streams)) + (1.0 - f) * 1.4
                let px = Int(cx + sin(st * 0.52) * 26.0 + cos(ang) * spread * 1.55)
                let py = Int(cy + cos(st * 0.43) * 18.0 + sin(ang) * spread * 1.05)
                let col = RetroPixelBuffer.hsv(hueBase + (1.0 - f) * 0.18, 0.82, f * 0.95, palette: pal)
                let (cr, cg, cb) = RetroPixelBuffer.unpackRGB(col)
                let rad = k < 14 ? 7 : (k < 36 ? 5 : 3)
                let scale = 0.28 + 0.34 * f
                buf.drawGlowDisk(px, py, radius: rad, r: Int(Double(cr) * scale), g: Int(Double(cg) * scale), b: Int(Double(cb) * scale), palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: true)
    }

    // 2. OS X: Spectrum (10.4 Tiger — slowly breathing full-screen silk color field)
    private static func drawSpectrum(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 160, bh = 90
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let time = t * 3.8
        for y in 0..<bh {
            let ny = Double(y) / Double(bh)
            let row = y * bw
            for x in 0..<bw {
                let nx = Double(x) / Double(bw)
                let hue = (time * 0.08 + nx * 0.24 + ny * 0.16 + sin(nx * 3.0 + time) * 0.05)
                let val = 0.65 + 0.30 * sin(ny * .pi + sin(nx * 2.5 - time * 0.7) * 0.4)
                buf.pixels[row + x] = RetroPixelBuffer.hsv(hue, 0.78, val, palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: true)
    }

    // 3. OS X: Arabesque (10.5 Leopard — silky luminous translucent spirograph ribbons)
    private static func drawArabesque(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let ribbons = density == .low ? 18 : (density == .normal ? 28 : 40)
        let rx = min(w, h) * 0.42
        for i in 0..<ribbons {
            let phase = t * 3.2 - Double(i) * 0.055
            let f = 1.0 - Double(i) / Double(ribbons)
            var p = Path()
            for s in 0...96 {
                let u = Double(s) / 96.0 * .pi * 2.0
                let r = Double(rx) * (0.55 + 0.38 * sin(u * 3.0 + phase * 1.4))
                let x = cx + CGFloat(cos(u * 2.0 + phase) * r)
                let y = cy + CGFloat(sin(u * 3.0 - phase * 0.8) * r * 0.78)
                if s == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(p, with: .color(pal.shaded(index: i % 6, intensity: 0.4 + f * 0.75).opacity(0.18 + f * 0.55)), lineWidth: 2.0)
        }
    }

    // 4. OS X: Shell (10.5 Leopard — iridescent sweeping 3D nautilus wave mesh)
    private static func drawShell(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let ribs = density == .low ? 24 : 38
        for i in 0..<ribs {
            let f = Double(i) / Double(ribs)
            let a = f * .pi * 2.0 + t * 2.2
            let rx = min(w, h) * CGFloat(0.14 + 0.32 * (0.5 + 0.5 * sin(f * .pi * 2.0 + t * 3.0)))
            let ry = rx * CGFloat(0.45 + 0.35 * cos(a))
            let ox = cx + CGFloat(cos(a)) * min(w, h) * 0.14
            let oy = cy + CGFloat(sin(a)) * min(w, h) * 0.10
            ctx.stroke(Path(ellipseIn: CGRect(x: ox - rx, y: oy - ry, width: rx * 2, height: ry * 2)),
                       with: .color(pal.shaded(index: (i / 3) % 6, intensity: 0.88).opacity(0.54)), lineWidth: 1.8)
        }
    }

    // 5. OS X: RSS Visualizer (10.4 Tiger — floating glass headline cards on deep Aqua blue)
    private static func drawRSS(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let bg = pal == .ega ? Color(red: 0.03, green: 0.09, blue: 0.22) : pal.shaded(index: 5, intensity: 0.12)
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(bg))
        let headlines = [
            "POWER MAC G5 DUAL 2.7 GHZ",
            "MAC OS X 10.4 TIGER SHIPS",
            "QUARTZ EXTREME & CORE IMAGE",
            "SPOTLIGHT DESKTOP SEARCH"
        ]
        for i in 0..<headlines.count {
            let cy = h * (0.18 + CGFloat(i) * 0.21)
            let drift = CGFloat(sin(t * 2.8 + Double(i) * 1.4)) * w * 0.06
            let card = CGRect(x: w * 0.14 + drift, y: cy - h * 0.06, width: w * 0.72, height: h * 0.13)
            ctx.fill(Path(roundedRect: card, cornerRadius: 12), with: .color(pal.shaded(index: 0, intensity: 0.28).opacity(0.68)))
            ctx.stroke(Path(roundedRect: card, cornerRadius: 12), with: .color(pal.primaryText.opacity(0.55)), lineWidth: 1.5)
            ctx.draw(
                Text(headlines[i])
                    .font(.system(size: max(13, min(w, h) * 0.032), weight: .semibold, design: .rounded))
                    .foregroundStyle(pal.starNear),
                at: CGPoint(x: card.midX, y: card.midY)
            )
        }
    }

    // 6. OS X: Computer Name (10.0 — floating brushed Apple emblem + Power Mac label)
    private static func drawComputerName(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let x = StarSimulation.triangleBounce(t * 1.1 + 0.3) * (w * 0.56) + w * 0.22
        let y = StarSimulation.triangleBounce(t * 0.85 + 0.6) * (h * 0.56) + h * 0.22
        ctx.draw(
            Text("Power Mac G4")
                .font(.system(size: max(22, min(w, h) * 0.062), weight: .light, design: .default))
                .foregroundStyle(pal.starNear.opacity(0.92)),
            at: CGPoint(x: x, y: y)
        )
        ctx.draw(
            Text("Mac OS X 10.2 Jaguar")
                .font(.system(size: max(12, min(w, h) * 0.026), weight: .regular, design: .default))
                .foregroundStyle(pal.secondaryText),
            at: CGPoint(x: x, y: y + min(w, h) * 0.055)
        )
    }

    // 7. OS X: Word of the Day (10.5 Leopard — refined serif typography fading on slate blue)
    private static func drawWordOfTheDay(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let words: [(String, String, String)] = [
            ("ephemeral", "adjective", "lasting for a very short time"),
            ("phosphor", "noun", "a substance that exhibits luminescence"),
            ("verisimilitude", "noun", "the appearance of being true or real"),
            ("luminescence", "noun", "emission of light not caused by heat")
        ]
        let cycle = Int(t * 1.4) % words.count
        let entry = words[cycle]
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pal == .ega ? Color(red: 0.05, green: 0.07, blue: 0.12) : Color.black))
        ctx.draw(
            Text(entry.0)
                .font(.system(size: max(30, min(w, h) * 0.095), weight: .light, design: .serif))
                .foregroundStyle(pal.starNear),
            at: CGPoint(x: w * 0.5, y: h * 0.44)
        )
        ctx.draw(
            Text("\(entry.1) — \(entry.2)")
                .font(.system(size: max(14, min(w, h) * 0.030), weight: .regular, design: .serif))
                .foregroundStyle(pal.secondaryText),
            at: CGPoint(x: w * 0.5, y: h * 0.56)
        )
    }

    // 8. OS X: iTunes Artwork (10.4 — flipping 3D mosaic grid of vibrant album covers)
    private static func drawITunesArtwork(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let cols = density == .low ? 6 : 8
        let rows = density == .low ? 4 : 5
        let cw = size.width / CGFloat(cols)
        let ch = size.height / CGFloat(rows)
        for r in 0..<rows {
            for c in 0..<cols {
                let id = r * cols + c
                let flip = sin(t * 4.5 + Double(id) * 0.9)
                let scaleX = max(0.08, abs(flip))
                let colorIdx = (id + (flip < 0 ? 3 : 0)) % 6
                let pad: CGFloat = 4
                let tileW = (cw - pad * 2) * CGFloat(scaleX)
                let rect = CGRect(x: CGFloat(c) * cw + (cw - tileW) * 0.5, y: CGFloat(r) * ch + pad, width: tileW, height: ch - pad * 2)
                ctx.fill(Path(rect), with: .color(pal.shaded(index: colorIdx, intensity: 0.72)))
                let ir = min(tileW, ch - pad * 2) * 0.28
                ctx.fill(Path(ellipseIn: CGRect(x: rect.midX - ir, y: rect.midY - ir, width: ir * 2, height: ir * 2)),
                         with: .color(pal.shaded(index: (colorIdx + 2) % 6, intensity: 1.0).opacity(0.85)))
                ctx.fill(Path(ellipseIn: CGRect(x: rect.midX - ir * 0.28, y: rect.midY - ir * 0.28, width: ir * 0.56, height: ir * 0.56)),
                         with: .color(.black.opacity(0.7)))
            }
        }
    }

    // 9–13. OS X Ken Burns Galleries: Abstract, Cosmos, Beach, Forest, Nature Patterns
    private static func drawKenBurnsPhoto(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, theme: Int, palette: DisplayPalette) {
        let bw = 240, bh = 135
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let pan = sin(t * 1.4) * 0.35
        let zoom = 1.0 + 0.22 * (0.5 + 0.5 * cos(t * 1.1))
        for y in 0..<bh {
            let ny = (Double(y) / Double(bh) - 0.5) / zoom + pan * 0.2
            let row = y * bw
            for x in 0..<bw {
                let nx = (Double(x) / Double(bw) - 0.5) / zoom + pan * 0.3
                let r: Int, g: Int, b: Int
                switch theme {
                case 0:
                    let v = sin(nx * 9.0 + sin(ny * 7.0 + t * 2.5)) + cos(ny * 8.0 - nx * 5.0 + t * 1.8)
                    buf.pixels[row + x] = RetroPixelBuffer.hsv(0.55 + v * 0.18, 0.78, 0.85, palette: palette)
                    continue
                case 1:
                    let neb = sin(nx * 6.0 + ny * 4.0) * cos(ny * 7.0 - nx * 3.0)
                    let starHash = ((x &* 73856093) ^ (y &* 19349663)) & 255
                    let star = starHash == 0 ? 220 : 0
                    r = min(255, Int(max(0, neb) * 165) + star + 14)
                    g = min(255, Int(max(0, -neb) * 110 + max(0, neb) * 55) + star + 10)
                    b = min(255, Int(abs(neb) * 210) + star + 34)
                case 2:
                    if ny < -0.05 {
                        r = Int(90 + (0.5 + ny) * 90); g = Int(165 + (0.5 + ny) * 60); b = 235
                    } else if ny < 0.22 {
                        let foam = sin(nx * 24.0 + t * 6.0) * 0.02
                        r = ny + foam > 0.19 ? 235 : 22; g = ny + foam > 0.19 ? 245 : 155; b = ny + foam > 0.19 ? 250 : 185
                    } else {
                        r = 216; g = 186; b = 132
                    }
                case 3:
                    let shaft = max(0.0, sin(nx * 14.0 + ny * 4.0))
                    r = Int(22 + shaft * 68); g = Int(64 + shaft * 128); b = Int(26 + shaft * 42)
                default:
                    let vein = abs(sin(nx * 26.0 + abs(ny) * 18.0))
                    r = Int(30 + vein * 95); g = Int(100 + vein * 135); b = Int(45 + vein * 55)
                }
                buf.pixels[row + x] = RetroPixelBuffer.tint(r, g, b, palette: palette)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: true)
    }

    // 14. OS X: Paper Shadow (10.5 Leopard — layered floating white sheets with soft drop shadows)
    private static func drawPaperShadow(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(white: 0.10)))
        let sheets = density == .low ? 5 : 8
        for i in 0..<sheets {
            let f = Double(i) / Double(sheets)
            let sw = w * CGFloat(0.28 + f * 0.12)
            let sh = sw * 1.25
            let sx = w * CGFloat(0.12 + 0.65 * (0.5 + 0.5 * sin(t * (1.6 + f) + Double(i) * 1.5))) - sw * 0.5
            let sy = h * CGFloat(0.15 + 0.65 * (0.5 + 0.5 * cos(t * (1.3 + f) + Double(i) * 1.9))) - sh * 0.5
            ctx.fill(Path(CGRect(x: sx + 10, y: sy + 12, width: sw, height: sh)), with: .color(.black.opacity(0.42)))
            ctx.fill(Path(CGRect(x: sx, y: sy, width: sw, height: sh)), with: .color(pal.starNear.opacity(0.86)))
        }
    }

    // 15. OS X: Aqua Apple (10.1 Puma — glossy floating gel-shaded Aqua Apple silhouette)
    private static func drawAquaApple(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: bh, top: (6, 12, 26), bottom: (14, 28, 56), dither: false, palette: pal)
        let cx = Int(Double(StarSimulation.triangleBounce(t * 1.0 + 0.25)) * 180.0) + 70
        let cy = Int(Double(StarSimulation.triangleBounce(t * 0.78 + 0.55)) * 84.0) + 48
        buf.drawGlowDisk(cx, cy, radius: 46, r: 32, g: 120, b: 235, palette: pal)
        let mask = [
            "..........###...",
            ".........####...",
            ".........###....",
            "........##......",
            "...####...####..",
            "..############..",
            ".##############.",
            ".############...",
            "############....",
            "############....",
            "############....",
            "############....",
            ".############...",
            ".##############.",
            "..#############.",
            "..############..",
            "...###########..",
            "....####..###..."
        ]
        let scale = 3
        let ox = cx - (16 * scale) / 2
        let oy = cy - (mask.count * scale) / 2
        for (ry, line) in mask.enumerated() {
            let fy = Double(ry) / Double(mask.count)
            for (rx, ch) in line.enumerated() where ch == "#" {
                let fx = Double(rx) / 16.0
                // Glossy Aqua gel shading: bright ice-blue upper pill, deep cobalt mid, luminous aqua bottom bounce
                let topGloss = (ry >= 5 && ry <= 8 && rx >= 3 && rx <= 11) ? 0.55 : 0.0
                let bottomGlow = max(0.0, (fy - 0.65) * 1.4) * (1.0 - abs(fx - 0.45) * 1.2)
                let r = min(255, Int(28 + topGloss * 195 + bottomGlow * 95))
                let g = min(255, Int(126 + topGloss * 125 + bottomGlow * 125))
                let b = min(255, Int(238 + topGloss * 17 + bottomGlow * 17))
                buf.fillRect(ox + rx * scale, oy + ry * scale, scale, scale, RetroPixelBuffer.tint(r, g, b, palette: pal))
            }
        }
        buf.blit(into: &ctx, size: size, smooth: true)
    }
}
