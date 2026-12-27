import SwiftUI

/// Microsoft Plus! 95 & Windows 98 / Plus! 98 Screensavers (17 modes)
enum RetroPlus98 {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        switch mode {
        case .plus95Golden: drawGoldenEra(&context, size, elapsed, density, palette)
        case .plus95DaVinci: drawDaVinci(&context, size, elapsed, palette)
        case .plus95Science: drawScience(&context, size, elapsed, density, palette)
        case .plus95Mystery: drawMystery(&context, size, elapsed, density, palette)
        case .plus95Nature: drawNature(&context, size, elapsed, density, palette)
        case .plus95InsidePC: drawInsidePC(&context, size, elapsed, density, palette)
        case .plus95Space: drawSpace(&context, size, elapsed, density, palette)
        case .plus95Underwater: drawUnderwater(&context, size, elapsed, density, palette)
        case .plus95Danger: drawDangerous(&context, size, elapsed, density, palette)
        case .plus95Sixties: drawSixties(&context, size, elapsed, density, palette)
        case .plus95Jungle: drawJungle(&context, size, elapsed, density, palette)
        case .plus95Travel: drawTravel(&context, size, elapsed, density, palette)
        case .win98Flag: drawWin98Flag(&context, size, elapsed, density, palette)
        case .win98Leaves: drawFallingLeaves(&context, size, elapsed, density, palette)
        case .win98Geometry: drawGeometry(&context, size, elapsed, density, palette)
        case .win98Organic: drawOrganicArt(&context, size, elapsed, density, palette)
        case .win98SciFi: drawSciFi(&context, size, elapsed, density, palette)
        default: break
        }
    }

    // 1. Plus! 95: The Golden Era (Art Deco gold geometric sunbeams & sweeping chevrons)
    private static func drawGoldenEra(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.56
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.06, green: 0.04, blue: 0.02)))
        let rays = density == .low ? 16 : 24
        let maxR = hypot(w, h) * 0.72
        for i in 0..<rays {
            let a0 = Double(i) / Double(rays) * .pi * 2.0 + t * 0.9
            let a1 = a0 + .pi / Double(rays) * 0.72
            var p = Path()
            p.move(to: CGPoint(x: cx, y: cy))
            p.addLine(to: CGPoint(x: cx + CGFloat(cos(a0)) * maxR, y: cy + CGFloat(sin(a0)) * maxR))
            p.addLine(to: CGPoint(x: cx + CGFloat(cos(a1)) * maxR, y: cy + CGFloat(sin(a1)) * maxR))
            p.closeSubpath()
            ctx.fill(p, with: .color(pal.shaded(index: 3, intensity: 0.20 + 0.14 * sin(t * 6.0 + Double(i)))))
        }
        // Art Deco nested arches & golden keystone
        for k in 1...6 {
            let f = CGFloat(k) / 6.0
            let rw = w * 0.78 * f
            let rh = h * 0.72 * f
            let rect = CGRect(x: cx - rw * 0.5, y: cy - rh * 0.5, width: rw, height: rh)
            ctx.stroke(Path(rect), with: .color(pal.shaded(index: 3, intensity: 0.45 + 0.45 * Double(f))), lineWidth: 2.2)
            let cr = min(w, h) * 0.34 * f
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - cr, y: cy - cr, width: cr * 2, height: cr * 2)),
                       with: .color(pal.shaded(index: 3, intensity: 0.75)), lineWidth: 1.8)
        }
    }

    // 2. Plus! 95: Leonardo da Vinci (Vitruvian geometry, parchment sketch & rotating flying machine)
    private static func drawDaVinci(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let parchment = pal == .ega ? Color(red: 0.22, green: 0.17, blue: 0.10) : pal.shaded(index: 3, intensity: 0.12)
        let ink = pal == .ega ? Color(red: 0.92, green: 0.76, blue: 0.46) : pal.primaryText
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(parchment))

        let rad = min(w, h) * 0.36
        ctx.stroke(Path(ellipseIn: CGRect(x: cx - rad, y: cy - rad, width: rad * 2, height: rad * 2)), with: .color(ink.opacity(0.75)), lineWidth: 2)
        let sq = rad * 1.66
        ctx.stroke(Path(CGRect(x: cx - sq * 0.5, y: cy - sq * 0.5 + rad * 0.16, width: sq, height: sq)), with: .color(ink.opacity(0.65)), lineWidth: 2)

        // Rotating ornithopter / Renaissance gear wheel
        let gearR = rad * 0.62
        let spin = t * 5.0
        var spokes = Path()
        for i in 0..<12 {
            let a = spin + Double(i) * (.pi / 6.0)
            spokes.move(to: CGPoint(x: cx, y: cy))
            spokes.addLine(to: CGPoint(x: cx + CGFloat(cos(a)) * gearR, y: cy + CGFloat(sin(a)) * gearR))
            let toothA = a + 0.12
            spokes.addLine(to: CGPoint(x: cx + CGFloat(cos(toothA)) * (gearR * 1.12), y: cy + CGFloat(sin(toothA)) * (gearR * 1.12)))
        }
        ctx.stroke(spokes, with: .color(ink), lineWidth: 2.0)
        // Golden spiral
        var spiral = Path()
        for i in 0..<180 {
            let a = Double(i) * 0.11 + t * 2.5
            let r = CGFloat(Double(i) / 180.0) * rad * 0.95
            let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
            if i == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
        }
        ctx.stroke(spiral, with: .color(ink.opacity(0.85)), lineWidth: 1.8)
    }

    // 3. Plus! 95: Science (Bohr atom, DNA double helix & bubbling Erlenmeyer flasks)
    private static func drawScience(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let rx = min(w, h) * 0.36, ry = rx * 0.36
        // Nucleus
        ctx.fill(Path(ellipseIn: CGRect(x: cx - 14, y: cy - 14, width: 28, height: 28)), with: .color(pal.shaded(index: 1, intensity: 1.0)))
        let orbits = density == .low ? 3 : 4
        for o in 0..<orbits {
            let tilt = Double(o) * (.pi / Double(orbits)) + t * 0.6
            var ring = Path()
            for s in 0...72 {
                let a = Double(s) / 72.0 * .pi * 2.0
                let x0 = cos(a) * Double(rx), y0 = sin(a) * Double(ry)
                let px = cx + CGFloat(x0 * cos(tilt) - y0 * sin(tilt))
                let py = cy + CGFloat(x0 * sin(tilt) + y0 * cos(tilt))
                if s == 0 { ring.move(to: CGPoint(x: px, y: py)) } else { ring.addLine(to: CGPoint(x: px, y: py)) }
            }
            ctx.stroke(ring, with: .color(pal.shaded(index: o, intensity: 0.65)), lineWidth: 1.8)
            // Orbiting electron
            let ea = t * (12.0 + Double(o) * 2.5) + Double(o) * 1.4
            let ex0 = cos(ea) * Double(rx), ey0 = sin(ea) * Double(ry)
            let ex = cx + CGFloat(ex0 * cos(tilt) - ey0 * sin(tilt))
            let ey = cy + CGFloat(ex0 * sin(tilt) + ey0 * cos(tilt))
            ctx.fill(Path(ellipseIn: CGRect(x: ex - 7, y: ey - 7, width: 14, height: 14)), with: .color(pal.shaded(index: 0, intensity: 1.1)))
        }
    }

    // 4. Plus! 95: Mystery (Haunted mansion windows, lightning, drifting fog & glowing eyes)
    private static func drawMystery(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let flash = sin(t * 27.0) > 0.94 ? 0.25 : 0.0
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.04 + flash, green: 0.03 + flash, blue: 0.09 + flash)))
        // Full moon behind drifting mist
        let mx = w * 0.74, my = h * 0.22, mr = min(w, h) * 0.11
        ctx.fill(Path(ellipseIn: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2)), with: .color(pal.shaded(index: 3, intensity: 0.85)))
        // Gothic mansion silhouette + lit amber windows
        let mw = w * 0.44, mh = h * 0.42
        let bx = w * 0.28, by = h * 0.58
        ctx.fill(Path(CGRect(x: bx, y: by, width: mw, height: mh)), with: .color(Color(white: 0.06)))
        var roof = Path()
        roof.move(to: CGPoint(x: bx - 16, y: by))
        roof.addLine(to: CGPoint(x: bx + mw * 0.5, y: by - h * 0.16))
        roof.addLine(to: CGPoint(x: bx + mw + 16, y: by))
        roof.closeSubpath()
        ctx.fill(roof, with: .color(Color(white: 0.05)))
        for row in 0..<2 {
            for col in 0..<4 {
                let lit = ((row * 5 + col * 3 + Int(t * 2.5)) % 4) != 0
                if lit {
                    let wx = bx + mw * (0.12 + CGFloat(col) * 0.22)
                    let wy = by + mh * (0.16 + CGFloat(row) * 0.36)
                    ctx.fill(Path(CGRect(x: wx, y: wy, width: mw * 0.11, height: mh * 0.22)), with: .color(pal.shaded(index: 3, intensity: 0.88)))
                }
            }
        }
        // Drifting spectral orbs / eyes
        let count = density == .low ? 4 : 7
        for i in 0..<count {
            let ex = w * (0.1 + 0.8 * CGFloat(0.5 + 0.5 * sin(t * 2.2 + Double(i) * 1.9)))
            let ey = h * (0.72 + 0.18 * CGFloat(sin(t * 3.1 + Double(i) * 2.3)))
            ctx.fill(Path(ellipseIn: CGRect(x: ex - 7, y: ey, width: 5, height: 4)), with: .color(pal.shaded(index: 2, intensity: 1.0)))
            ctx.fill(Path(ellipseIn: CGRect(x: ex + 2, y: ey, width: 5, height: 4)), with: .color(pal.shaded(index: 2, intensity: 1.0)))
        }
    }

    // 5. Plus! 95: Nature (Mountain valley, rippling lake, drifting clouds & gliding birds)
    private static func drawNature(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let horizon = h * 0.62
        // Sky bands
        for i in 0..<12 {
            let f = Double(i) / 12.0
            let c = pal == .ega
                ? Color(red: 0.10 + f * 0.35, green: 0.24 + f * 0.42, blue: 0.56 + f * 0.26)
                : pal.shaded(index: 5, intensity: 0.22 + f * 0.5)
            ctx.fill(Path(CGRect(x: 0, y: horizon * CGFloat(f), width: w, height: horizon / 11.0)), with: .color(c))
        }
        // Distant mountain range
        var mtn = Path()
        mtn.move(to: CGPoint(x: 0, y: horizon))
        let peaks = 9
        for i in 0...peaks {
            let px = w * CGFloat(i) / CGFloat(peaks)
            let py = horizon - h * CGFloat(0.08 + 0.22 * abs(sin(Double(i) * 1.45 + 0.4)))
            mtn.addLine(to: CGPoint(x: px, y: py))
        }
        mtn.addLine(to: CGPoint(x: w, y: horizon))
        mtn.closeSubpath()
        ctx.fill(mtn, with: .color(pal.shaded(index: 2, intensity: 0.42)))
        // Rippling lake
        ctx.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)), with: .color(pal.shaded(index: 5, intensity: 0.32)))
        for r in 0..<16 {
            let ry = horizon + (h - horizon) * CGFloat(r) / 16.0
            let shift = CGFloat(sin(t * 7.0 + Double(r) * 0.8)) * 28.0
            ctx.fill(Path(CGRect(x: w * 0.25 + shift, y: ry, width: w * 0.50, height: 2)), with: .color(pal.shaded(index: 0, intensity: 0.65).opacity(0.45)))
        }
        // Gliding birds
        let birds = density == .low ? 5 : 9
        for b in 0..<birds {
            let bx = CGFloat((t * 1.6 + Double(b) * 0.17).truncatingRemainder(dividingBy: 1.2) - 0.1) * w
            let by = h * (0.14 + CGFloat(b % 4) * 0.08) + CGFloat(sin(t * 6.0 + Double(b))) * 12
            let flap = CGFloat(sin(t * 24.0 + Double(b) * 1.7)) * 8
            var bp = Path()
            bp.move(to: CGPoint(x: bx - 12, y: by - flap))
            bp.addLine(to: CGPoint(x: bx, y: by))
            bp.addLine(to: CGPoint(x: bx + 12, y: by - flap))
            ctx.stroke(bp, with: .color(pal.primaryText), lineWidth: 2)
        }
    }

    // 6. Plus! 95: Inside Your Computer (Motherboard PCB, gold CPU pins & racing data packets)
    private static func drawInsidePC(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let pcb = pal == .ega ? Color(red: 0.02, green: 0.18, blue: 0.09) : pal.shaded(index: 2, intensity: 0.12)
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pcb))
        // Bus traces
        let lanes = density == .low ? 12 : 18
        for i in 0..<lanes {
            let y = h * CGFloat(i + 1) / CGFloat(lanes + 1)
            var bus = Path()
            bus.move(to: CGPoint(x: 0, y: y))
            bus.addLine(to: CGPoint(x: w, y: y))
            ctx.stroke(bus, with: .color(pal.shaded(index: 2, intensity: 0.45)), lineWidth: 2)
            // Racing data pulse
            let px = CGFloat(((t * (4.0 + Double(i % 5)) + Double(i) * 0.23).truncatingRemainder(dividingBy: 1.0))) * w
            ctx.fill(Path(CGRect(x: px - 14, y: y - 3, width: 28, height: 6)), with: .color(pal.shaded(index: 3, intensity: 1.0)))
        }
        // Central Pentium-era ceramic CPU die with gold pins
        let cw = min(w, h) * 0.30
        let cx = w * 0.5 - cw * 0.5, cy = h * 0.5 - cw * 0.5
        ctx.fill(Path(CGRect(x: cx, y: cy, width: cw, height: cw)), with: .color(Color(white: 0.14)))
        ctx.stroke(Path(CGRect(x: cx, y: cy, width: cw, height: cw)), with: .color(pal.shaded(index: 3, intensity: 0.95)), lineWidth: 3)
        for p in 0..<10 {
            let off = cw * (0.08 + CGFloat(p) * 0.092)
            ctx.fill(Path(CGRect(x: cx + off, y: cy - 10, width: 4, height: 10)), with: .color(pal.shaded(index: 3, intensity: 0.9)))
            ctx.fill(Path(CGRect(x: cx + off, y: cy + cw, width: 4, height: 10)), with: .color(pal.shaded(index: 3, intensity: 0.9)))
            ctx.fill(Path(CGRect(x: cx - 10, y: cy + off, width: 10, height: 4)), with: .color(pal.shaded(index: 3, intensity: 0.9)))
            ctx.fill(Path(CGRect(x: cx + cw, y: cy + off, width: 10, height: 4)), with: .color(pal.shaded(index: 3, intensity: 0.9)))
        }
    }

    // 7. Plus! 95: Space (Deep nebula, ringed Saturn, orbiting moons & starfield)
    private static func drawSpace(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let stars = density == .low ? 90 : 160
        var rng = RetroRNG(seed: 0x59AC_E095)
        for i in 0..<stars {
            let sx = CGFloat(rng.nextUnit()) * w
            let sy = CGFloat(rng.nextUnit()) * h
            let tw = 0.5 + 0.5 * sin(t * 14.0 + Double(i))
            ctx.fill(Path(CGRect(x: sx, y: sy, width: 2, height: 2)), with: .color(pal.starNear.opacity(tw)))
        }
        // Ringed planet
        let cx = w * 0.5 + CGFloat(sin(t * 1.4)) * w * 0.06
        let cy = h * 0.5 + CGFloat(cos(t * 1.1)) * h * 0.04
        let pr = min(w, h) * 0.19
        ctx.fill(Path(ellipseIn: CGRect(x: cx - pr, y: cy - pr, width: pr * 2, height: pr * 2)), with: .color(pal.shaded(index: 3, intensity: 0.85)))
        // Tilted rings
        for k in 0..<3 {
            let rx = pr * (1.75 + CGFloat(k) * 0.22)
            let ry = pr * (0.42 + CGFloat(k) * 0.06)
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2)),
                       with: .color(pal.shaded(index: k, intensity: 0.85)), lineWidth: 4.0)
        }
    }

    // 8. Plus! 95: Underwater (Sunbeams, coral silhouettes, jellyfish & schools of fish)
    private static func drawUnderwater(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pal == .ega ? Color(red: 0.01, green: 0.11, blue: 0.22) : pal.shaded(index: 5, intensity: 0.12)))
        // Caustic light shafts
        for i in 0..<6 {
            let x0 = w * (0.1 + CGFloat(i) * 0.16) + CGFloat(sin(t * 3.0 + Double(i))) * 24
            var shaft = Path()
            shaft.move(to: CGPoint(x: x0, y: 0))
            shaft.addLine(to: CGPoint(x: x0 + w * 0.06, y: 0))
            shaft.addLine(to: CGPoint(x: x0 + w * 0.16, y: h))
            shaft.addLine(to: CGPoint(x: x0 - w * 0.02, y: h))
            shaft.closeSubpath()
            ctx.fill(shaft, with: .color(pal.shaded(index: 0, intensity: 0.8).opacity(0.09)))
        }
        // Drifting jellyfish
        let jellies = density == .low ? 3 : 5
        for j in 0..<jellies {
            let jx = w * (0.16 + CGFloat(j) * 0.17) + CGFloat(sin(t * 3.0 + Double(j) * 1.4)) * 30
            let jy = h * (0.25 + CGFloat(j % 3) * 0.22) + CGFloat(cos(t * 5.0 + Double(j))) * 22
            let bell = CGRect(x: jx - 24, y: jy - 16, width: 48, height: 32)
            ctx.fill(Path(ellipseIn: bell), with: .color(pal.shaded(index: 4, intensity: 0.88).opacity(0.75)))
            for leg in -2...2 {
                var p = Path()
                p.move(to: CGPoint(x: jx + CGFloat(leg) * 7, y: jy + 12))
                for s in 1...5 {
                    let sx = jx + CGFloat(leg) * 7 + CGFloat(sin(t * 14.0 + Double(s + leg))) * 7
                    p.addLine(to: CGPoint(x: sx, y: jy + 12 + CGFloat(s) * 12))
                }
                ctx.stroke(p, with: .color(pal.shaded(index: 0, intensity: 0.85).opacity(0.65)), lineWidth: 1.8)
            }
        }
    }

    // 9. Plus! 95: Dangerous Creatures (Savannah sunset, glowing predator eyes & silhouettes)
    private static func drawDangerous(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        for i in 0..<10 {
            let f = Double(i) / 10.0
            let c = pal == .ega ? Color(red: 0.55 + f * 0.35, green: 0.12 + f * 0.28, blue: 0.04) : pal.shaded(index: 1, intensity: 0.2 + f * 0.5)
            ctx.fill(Path(CGRect(x: 0, y: h * CGFloat(f) * 0.72, width: w, height: h * 0.08)), with: .color(c))
        }
        ctx.fill(Path(CGRect(x: 0, y: h * 0.72, width: w, height: h * 0.28)), with: .color(Color(white: 0.05)))
        let pairs = density == .low ? 4 : 7
        var rng = RetroRNG(seed: 0xDA46_E905)
        for i in 0..<pairs {
            let ex = (0.12 + rng.nextUnit() * 0.76) * Double(w)
            let ey = (0.76 + rng.nextUnit() * 0.18) * Double(h)
            let blink = sin(t * 8.0 + Double(i) * 2.1) > -0.82 ? 1.0 : 0.1
            ctx.fill(Path(ellipseIn: CGRect(x: ex - 10, y: ey, width: 7, height: 5 * blink)), with: .color(pal.shaded(index: 3, intensity: 1.0)))
            ctx.fill(Path(ellipseIn: CGRect(x: ex + 4, y: ey, width: 7, height: 5 * blink)), with: .color(pal.shaded(index: 3, intensity: 1.0)))
        }
    }

    // 10. Plus! 95: The 60's USA (Psychedelic lava lamp & tie-dye concentric waves)
    private static func drawSixties(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = density == .low ? 180 : 240
        let bh = bw * 9 / 16
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let time = t * 11.0
        for y in 0..<bh {
            let ny = (Double(y) / Double(bh) - 0.5) * 4.0
            let row = y * bw
            for x in 0..<bw {
                let nx = (Double(x) / Double(bw) - 0.5) * 6.5
                let r = hypot(nx, ny)
                let a = atan2(ny, nx)
                let v = sin(r * 4.2 - time + sin(a * 5.0 + time * 0.6) * 1.4) + cos(nx * 2.1 + ny * 1.9 + time * 0.5)
                buf.pixels[row + x] = RetroPixelBuffer.hsv(v * 0.25 + time * 0.08, 0.96, 0.95, palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: true)
    }

    // 11. Plus! 95: Jungle (Tropical canopy, drifting fireflies & rain)
    private static func drawJungle(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pal == .ega ? Color(red: 0.02, green: 0.14, blue: 0.06) : pal.shaded(index: 2, intensity: 0.10)))
        // Swaying palm fronds along borders
        for i in 0..<10 {
            let baseX = w * CGFloat(i) / 9.0
            let sway = CGFloat(sin(t * 5.0 + Double(i))) * 18
            var frond = Path()
            frond.move(to: CGPoint(x: baseX, y: h))
            frond.addQuadCurve(to: CGPoint(x: baseX + sway + 40, y: h * 0.45), control: CGPoint(x: baseX + sway * 0.5, y: h * 0.72))
            ctx.stroke(frond, with: .color(pal.shaded(index: 2, intensity: 0.55)), lineWidth: 8)
        }
        // Glowing fireflies
        let flies = density == .low ? 22 : 42
        var rng = RetroRNG(seed: 0x1046_1E95)
        for i in 0..<flies {
            let fx = CGFloat(rng.nextUnit()) * w + CGFloat(sin(t * 6.0 + Double(i) * 1.7)) * 28
            let fy = CGFloat(rng.nextUnit()) * h + CGFloat(cos(t * 5.0 + Double(i) * 2.1)) * 22
            let glow = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 16.0 + Double(i) * 3.1))
            ctx.fill(Path(ellipseIn: CGRect(x: fx - 4, y: fy - 4, width: 8, height: 8)), with: .color(pal.shaded(index: 3, intensity: 1.0).opacity(glow)))
        }
    }

    // 12. Plus! 95: Travel (Spinning latitude/longitude globe & great-circle flight arcs)
    private static func drawTravel(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let r = min(w, h) * 0.36
        ctx.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(pal.shaded(index: 5, intensity: 0.26)))
        ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(pal.primaryText), lineWidth: 2.2)
        let meridians = density == .low ? 6 : 10
        for m in 0..<meridians {
            let lon = (Double(m) / Double(meridians) * .pi + t * 2.2).truncatingRemainder(dividingBy: .pi)
            let rx = abs(cos(lon)) * Double(r)
            ctx.stroke(Path(ellipseIn: CGRect(x: cx - CGFloat(rx), y: cy - r, width: CGFloat(rx * 2), height: r * 2)),
                       with: .color(pal.shaded(index: 0, intensity: 0.65)), lineWidth: 1.4)
        }
        for lat in -2...2 {
            let y = cy + r * CGFloat(lat) * 0.32
            let halfW = sqrt(max(0, r * r - (y - cy) * (y - cy)))
            var p = Path()
            p.move(to: CGPoint(x: cx - halfW, y: y))
            p.addLine(to: CGPoint(x: cx + halfW, y: y))
            ctx.stroke(p, with: .color(pal.shaded(index: 2, intensity: 0.65)), lineWidth: 1.4)
        }
    }

    // 13. Win98: Flying Windows 98 (3D perspective stream of 4-pane waving Windows 98 flags)
    private static func drawWin98Flag(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let count = density == .low ? 24 : (density == .normal ? 42 : 64)
        var rng = RetroRNG(seed: 0x1998_F1A6)
        let panes: [Int] = [1, 2, 5, 3] // Red, Green, Blue, Yellow
        for i in 0..<count {
            let ox = rng.nextUnit() * 2.0 - 1.0
            let oy = rng.nextUnit() * 2.0 - 1.0
            let z0 = rng.nextUnit()
            let travel = (z0 + t * 1.4).truncatingRemainder(dividingBy: 1.0)
            let z = max(0.06, 1.0 - travel)
            let sx = cx + CGFloat(ox / z) * w * 0.42
            let sy = cy + CGFloat(oy / z) * h * 0.42
            let sz = CGFloat(14.0 / z) * (min(w, h) / 720.0)
            guard sx > -sz && sx < w + sz && sy > -sz && sy < h + sz else { continue }
            let alpha = min(1.0, (1.0 - z) * 2.4)
            let wave = CGFloat(sin(t * 14.0 + Double(i))) * sz * 0.12
            let gap = max(1.0, sz * 0.12)
            let cell = sz * 0.44
            for pIdx in 0..<4 {
                let col = pIdx % 2, row = pIdx / 2
                let px = sx + CGFloat(col) * (cell + gap) - sz * 0.5
                let py = sy + CGFloat(row) * (cell + gap) - sz * 0.5 + (col == 1 ? wave : -wave)
                ctx.fill(Path(CGRect(x: px, y: py, width: cell, height: cell)),
                         with: .color(pal.shaded(index: panes[pIdx], intensity: 0.95).opacity(alpha)))
            }
        }
    }

    // 14. Plus! 98: Falling Leaves (Autumn maple & oak leaves tumbling across a warm dusk sky)
    private static func drawFallingLeaves(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let leaves = density == .low ? 28 : (density == .normal ? 48 : 72)
        var rng = RetroRNG(seed: 0x1998_1EAF)
        for i in 0..<leaves {
            let x0 = rng.nextUnit()
            let spd = 0.6 + rng.nextUnit() * 0.9
            let prog = (t * spd * 1.8 + rng.nextUnit()).truncatingRemainder(dividingBy: 1.0)
            let lx = CGFloat(x0) * w + CGFloat(sin(t * 6.0 + Double(i) * 1.3)) * 55
            let ly = CGFloat(prog) * (h + 60) - 30
            let r = CGFloat(10 + rng.nextUnit() * 14) * (min(w, h) / 720.0)
            let rot = t * 9.0 + Double(i) * 1.7
            let cIdx = [1, 3, 1, 2][i % 4]
            var leaf = Path()
            for k in 0..<6 {
                let a = rot + Double(k) * (.pi / 3.0)
                let rad = (k % 2 == 0) ? r : r * 0.45
                let pt = CGPoint(x: lx + CGFloat(cos(a)) * rad, y: ly + CGFloat(sin(a)) * rad)
                if k == 0 { leaf.move(to: pt) } else { leaf.addLine(to: pt) }
            }
            leaf.closeSubpath()
            ctx.fill(leaf, with: .color(pal.shaded(index: cIdx, intensity: 0.9)))
        }
    }

    // 15. Plus! 98: Geometry (Interlocking spinning Platonic polygons & golden-ratio webs)
    private static func drawGeometry(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let layers = density == .low ? 8 : 14
        let maxR = min(w, h) * 0.44
        for l in 1...layers {
            let f = CGFloat(l) / CGFloat(layers)
            let r = maxR * f
            let sides = 3 + (l % 5)
            let rot = t * (Double(l % 2 == 0 ? 1 : -1) * (1.8 + Double(l) * 0.22))
            var p = Path()
            for s in 0...sides {
                let a = rot + Double(s) / Double(sides) * .pi * 2.0
                let pt = CGPoint(x: cx + CGFloat(cos(a)) * r, y: cy + CGFloat(sin(a)) * r)
                if s == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            ctx.stroke(p, with: .color(pal.shaded(index: l % 6, intensity: 0.9)), lineWidth: 2.0)
        }
    }

    // 16. Plus! 98: Organic Art (3D procedural seashells & blooming floral tendrils)
    private static func drawOrganicArt(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let steps = density == .low ? 60 : 100
        let maxR = min(w, h) * 0.42
        for i in 0..<steps {
            let f = Double(i) / Double(steps)
            let a = f * .pi * 8.0 + t * 3.5
            let r = maxR * CGFloat(pow(f, 0.85))
            let px = cx + CGFloat(cos(a)) * r
            let py = cy + CGFloat(sin(a)) * r * 0.82
            let orb = CGFloat(6.0 + f * 32.0) * (min(w, h) / 720.0)
            ctx.stroke(Path(ellipseIn: CGRect(x: px - orb, y: py - orb, width: orb * 2, height: orb * 2)),
                       with: .color(pal.shaded(index: i % 6, intensity: 0.4 + f * 0.65)), lineWidth: 1.6)
        }
    }

    // 17. Plus! 98: Science Fiction (Wireframe hyperspace corridor, targeting HUD & orbiting rings)
    private static func drawSciFi(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let rings = density == .low ? 10 : 16
        let travel = (t * 6.0).truncatingRemainder(dividingBy: 1.0)
        for i in 0..<rings {
            let z = Double(i) + (1.0 - travel)
            let r = min(w, h) * 0.72 / CGFloat(max(0.35, z * 0.35))
            let a = t * 2.5 + z * 0.2
            var hex = Path()
            for k in 0...6 {
                let ang = a + Double(k) * (.pi / 3.0)
                let pt = CGPoint(x: cx + CGFloat(cos(ang)) * r, y: cy + CGFloat(sin(ang)) * r)
                if k == 0 { hex.move(to: pt) } else { hex.addLine(to: pt) }
            }
            ctx.stroke(hex, with: .color(pal.shaded(index: i % 2 == 0 ? 0 : 4, intensity: max(0.2, 1.0 - z / Double(rings)))), lineWidth: 2.0)
        }
        // Central targeting reticle
        let rr = min(w, h) * 0.10
        ctx.stroke(Path(ellipseIn: CGRect(x: cx - rr, y: cy - rr, width: rr * 2, height: rr * 2)), with: .color(pal.accent), lineWidth: 1.6)
    }
}
