import SwiftUI

/// Classic Open-Source & Vintage Demoscene Productions (6 multi-effect modes)
enum RetroDemoscene {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        switch mode {
        case .demoSecondReality: drawSecondReality(&context, size, elapsed, density, palette)
        case .demoStateOfTheArt: drawStateOfTheArt(&context, size, elapsed, palette)
        case .demoElevated: drawElevated4K(&context, size, elapsed, palette)
        case .demoFr08: drawTheProduct(&context, size, elapsed, palette)
        case .demoCopperMaster: drawCopperMaster(&context, size, elapsed, palette)
        case .demoRotozoom: drawRotozoomScroller(&context, size, elapsed, palette)
        default: break
        }
    }

    // 1. Second Reality (Future Crew, 1993 — rotating checkerboard plasma floor + bouncing metallic spheres)
    private static func drawSecondReality(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let baseW = density == .low ? 200 : 280
        let bw = RetroRenderStyle.hiDef ? (baseW * 3 / 2) : baseW
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let horizon = bh * 42 / 100
        let time = t * 14.0
        for y in 0..<bh {
            let row = y * bw
            if y < horizon {
                let f = Double(y) / Double(horizon)
                let sky = RetroPixelBuffer.tint(Int(16 + f * 40), Int(12 + f * 24), Int(64 + f * 90), palette: pal)
                for x in 0..<bw { buf.pixels[row + x] = sky }
            } else {
                let z = Double(bh) / Double(max(1, y - horizon + 4))
                let fog = min(1.0, Double(y - horizon) / Double(bh - horizon) * 1.4)
                for x in 0..<bw {
                    let u = (Double(x) - Double(bw) * 0.5) * z * 0.04 + sin(time * 0.35) * 3.0
                    let v = z * 0.35 + time * 1.2
                    let check = ((Int(floor(u)) + Int(floor(v))) & 1) == 0
                    let c = check
                        ? RetroPixelBuffer.tint(Int(235 * fog), Int(70 * fog), Int(170 * fog), palette: pal)
                        : RetroPixelBuffer.tint(Int(40 * fog), Int(210 * fog), Int(245 * fog), palette: pal)
                    buf.pixels[row + x] = c
                }
            }
        }
        // Bouncing chrome vector spheres
        for i in 0..<3 {
            let sx = Int(Double(bw) * (0.25 + Double(i) * 0.25) + sin(time * 0.7 + Double(i)) * 22.0)
            let bounce = abs(sin(time * 0.9 + Double(i) * 1.1))
            let sy = Int(Double(bh) * 0.72 - bounce * Double(bh) * 0.42)
            buf.fillShadedSphere(sx, sy, 18, r: 230, g: 240, b: 255, palette: pal)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 2. State of the Art (Spaceballs, 1992 — bold silhouette dancer pulses & strobe geometric ribbons)
    private static func drawStateOfTheArt(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let beat = sin(t * 28.0)
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pal.shaded(index: beat > 0 ? 4 : 1, intensity: 0.24)))
        // Sweeping diagonal Amiga copper ribbons
        for i in 0..<8 {
            let y0 = h * CGFloat((Double(i) / 8.0 + (t * 2.5).truncatingRemainder(dividingBy: 1.0)).truncatingRemainder(dividingBy: 1.0))
            var band = Path()
            band.move(to: CGPoint(x: 0, y: y0))
            band.addLine(to: CGPoint(x: w, y: y0 - h * 0.18))
            band.addLine(to: CGPoint(x: w, y: y0 - h * 0.12))
            band.addLine(to: CGPoint(x: 0, y: y0 + h * 0.06))
            band.closeSubpath()
            ctx.fill(band, with: .color(pal.shaded(index: i % 6, intensity: 0.90)))
        }
        // Iconic bold rotating starburst polygon silhouette
        let cx = w * 0.5, cy = h * 0.5
        let rad = min(w, h) * CGFloat(0.28 + 0.06 * abs(beat))
        var star = Path()
        for k in 0..<12 {
            let a = t * 6.0 + Double(k) * (.pi / 6.0)
            let r = (k % 2 == 0) ? rad : rad * 0.45
            let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
            if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
        }
        star.closeSubpath()
        ctx.fill(star, with: .color(.black))
        ctx.stroke(star, with: .color(pal.starNear), lineWidth: 3)
    }

    // 3. Elevated 4K (rgba & TBC, 2009 — procedural voxel mountain terrain flyover at sunrise)
    private static func drawElevated4K(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 240, bh = 135
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        // Alpine sky gradient
        for y in 0..<bh {
            let f = Double(y) / Double(bh)
            let c = RetroPixelBuffer.tint(Int(45 + f * 185), Int(85 + f * 125), Int(175 + f * 50), palette: pal)
            buf.fillRect(0, y, bw, 1, c)
        }
        // Procedural voxel-space alpine mountain range flyover at sunrise with directional slope shading
        buf.drawGlowDisk(bw * 3 / 4, bh / 4, radius: 34, r: 255, g: 224, b: 145, palette: pal)
        let camZ = t * 24.0
        let camX = sin(t * 2.0) * 5.0
        let camH = 3.25
        for x in 0..<bw {
            let rayX = (Double(x) / Double(bw) - 0.5) * 1.45
            var maxY = bh
            var prevH = 0.0
            for step in 5..<76 {
                let d = Double(step) * 0.45
                let wx = camX + rayX * d
                let wz = camZ + d
                let hVal = abs(sin(wx * 0.34) * cos(wz * 0.28)) * 1.95
                    + sin(wx * 0.85 + wz * 0.72) * 0.55
                    + cos(wx * 1.9 - wz * 1.4) * 0.24
                let slopeShade = max(0.38, min(1.15, 0.72 + (hVal - prevH) * 1.8))
                prevH = hVal
                let screenY = Int(Double(bh) * 0.40 + (camH - hVal) * 26.0 / d)
                if screenY < maxY {
                    let fog = max(0.10, 1.0 - d / 34.0)
                    let snow = hVal > 1.92
                    let rock = hVal > 1.15
                    let baseR = (snow ? 242.0 : (rock ? 114.0 : 48.0)) * slopeShade
                    let baseG = (snow ? 244.0 : (rock ? 104.0 : 88.0)) * slopeShade
                    let baseB = (snow ? 255.0 : (rock ? 118.0 : 58.0)) * slopeShade
                    let r = min(255, Int(baseR * fog + 214.0 * (1.0 - fog)))
                    let g = min(255, Int(baseG * fog + 196.0 * (1.0 - fog)))
                    let b = min(255, Int(baseB * fog + 212.0 * (1.0 - fog)))
                    let col = RetroPixelBuffer.tint(r, g, b, palette: pal)
                    let yStart = max(0, screenY)
                    for py in yStart..<maxY { buf.pixels[py * bw + x] = col }
                    maxY = yStart
                    if maxY <= 0 { break }
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 4. .the .product (farbrausch, 2000 — pulsing procedural 64K raymarched metaball core)
    private static func drawTheProduct(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 240, bh = 135
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let time = t * 12.0
        for y in 0..<bh {
            let ny = (Double(y) / Double(bh) - 0.5) * 2.0
            let row = y * bw
            for x in 0..<bw {
                let nx = (Double(x) / Double(bw) - 0.5) * 3.55
                let r = hypot(nx, ny)
                let a = atan2(ny, nx)
                let pulse = sin(r * 10.0 - time * 1.8 + sin(a * 6.0 + time * 0.7) * 1.4)
                let glow = max(0.0, 1.0 - r * 0.62)
                let v = max(0.0, min(1.0, (pulse * 0.5 + 0.5) * glow + glow * 0.35))
                buf.pixels[row + x] = RetroPixelBuffer.tint(Int(v * 255), Int(v * 185), Int(60 + v * 195), palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 5. Copper Master (Amiga OCS — waving multi-layer copper raster bars & logo)
    private static func drawCopperMaster(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.black)
        for y in 0..<bh {
            let wave = sin(Double(y) * 0.055 + t * 12.0) + cos(Double(y) * 0.028 - t * 8.0)
            let col = RetroPixelBuffer.hsv(wave * 0.25 + t * 0.15, 0.90, 0.35 + abs(wave) * 0.32, palette: pal)
            buf.fillRect(0, y, bw, 1, col)
        }
        buf.drawText5x7("AMIGA COPPER MASTER", x: 52, y: bh / 2 - 10, scale: 2, color: RetroPixelBuffer.tint(255, 255, 255, palette: pal))
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 6. Rotozoom & Scroller (1993 PC/Amiga — rotating zooming XOR texture + sine text)
    private static func drawRotozoomScroller(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 240, bh = 135
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let ang = t * 5.0
        let scale = 1.2 + 0.65 * sin(t * 3.8)
        let ca = cos(ang) * scale, sa = sin(ang) * scale
        for y in 0..<bh {
            let dy = Double(y - bh / 2)
            let row = y * bw
            for x in 0..<bw {
                let dx = Double(x - bw / 2)
                let u = Int(dx * ca - dy * sa + t * 80.0) & 63
                let v = Int(dx * sa + dy * ca + t * 50.0) & 63
                let tex = (u ^ v) * 4
                buf.pixels[row + x] = RetroPixelBuffer.tint(tex, (u * 4) & 255, 255 - (tex >> 1), palette: pal)
            }
        }
        let scroll = Int(t * 140.0)
        let banner = "  STARFIELD DEMOSCENE ROTOZOOMER  "
        buf.drawText5x7(banner + banner, x: -(scroll % 200), y: bh - 20, scale: 1, color: RetroPixelBuffer.tint(255, 255, 110, palette: pal))
        buf.blit(into: &ctx, size: size, smooth: false)
    }
}
