import SwiftUI

/// After Dark & Classic Mac / Sierra Screensavers (11 modes)
enum RetroAfterDark {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) {
        switch mode {
        case .adToasters: drawFlyingToasters(&context, size, elapsed, density, palette)
        case .sierraCastaway: drawJohnnyCastaway(&context, size, elapsed, palette)
        case .adDaredevil: drawDaredevilDan(&context, size, elapsed, palette)
        case .adHardRain: drawHardRain(&context, size, elapsed, density, palette)
        case .adStarryNight: drawStarryNight(&context, size, elapsed, density, palette)
        case .adMowingMan: drawMowingMan(&context, size, elapsed, palette)
        case .adSpotlight: drawSpotlight(&context, size, elapsed, density, palette)
        case .adStringArt: drawStringArt(&context, size, elapsed, density, palette)
        case .adLunatic: drawLunaticFringe(&context, size, elapsed, density, palette)
        case .adBadDog: drawBadDog(&context, size, elapsed, palette)
        case .adAquarium: drawTropicalReef(&context, size, elapsed, density, palette)
        default: break
        }
    }

    // 1. Flying Toasters (After Dark, 1989 — chrome toasters with flapping wings & golden toast)
    private static func drawFlyingToasters(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let count = density == .low ? 7 : (density == .normal ? 12 : 18)
        var rng = RetroRNG(seed: 0xAF7E_AD89)
        let scale = min(w, h) / 720.0

        for i in 0..<count {
            let isToast = (i % 3 == 2)
            let startX = rng.nextUnit()
            let startY = rng.nextUnit()
            let spd = 0.65 + rng.nextUnit() * 0.45
            let prog = (t * spd * 1.45 + startX).truncatingRemainder(dividingBy: 1.0)
            let px = (1.12 - prog * 1.24) * Double(w)
            let py = ((startY + prog * 0.72).truncatingRemainder(dividingBy: 1.15) - 0.08) * Double(h)
            let sz = CGFloat(44.0 + rng.nextUnit() * 14.0) * scale

            if isToast {
                let rect = CGRect(x: px - Double(sz * 0.42), y: py - Double(sz * 0.44), width: Double(sz * 0.84), height: Double(sz * 0.88))
                ctx.fill(Path(roundedRect: rect, cornerRadius: sz * 0.16), with: .color(pal.shaded(index: 3, intensity: 0.78)))
                ctx.stroke(Path(roundedRect: rect, cornerRadius: sz * 0.16), with: .color(pal.shaded(index: 1, intensity: 0.55)), lineWidth: max(2, sz * 0.07))
            } else {
                let flap = sin(t * 28.0 + Double(i) * 1.9)
                // Back wing
                var bw = Path()
                bw.move(to: CGPoint(x: px + Double(sz * 0.05), y: py - Double(sz * 0.25)))
                bw.addLine(to: CGPoint(x: px + Double(sz * 0.68), y: py - Double(sz * (0.28 + 0.44 * flap))))
                bw.addLine(to: CGPoint(x: px + Double(sz * 0.42), y: py - Double(sz * 0.04)))
                bw.closeSubpath()
                ctx.fill(bw, with: .color(pal.starMid))

                // Chrome toaster body
                let body = CGRect(x: px - Double(sz * 0.46), y: py - Double(sz * 0.34), width: Double(sz * 0.92), height: Double(sz * 0.68))
                ctx.fill(Path(roundedRect: body, cornerRadius: sz * 0.14), with: .color(pal.starNear))
                ctx.stroke(Path(roundedRect: body, cornerRadius: sz * 0.14), with: .color(pal.starFar), lineWidth: 2)
                // Chrome reflection stripe
                ctx.fill(Path(CGRect(x: body.minX + sz * 0.12, y: body.minY + sz * 0.12, width: sz * 0.16, height: body.height * 0.72)),
                         with: .color(pal.shaded(index: 0, intensity: 0.7).opacity(0.45)))
                // Two top toast slots
                ctx.fill(Path(CGRect(x: body.minX + sz * 0.18, y: body.minY + sz * 0.08, width: sz * 0.56, height: sz * 0.07)), with: .color(.black))
                ctx.fill(Path(CGRect(x: body.minX + sz * 0.18, y: body.minY + sz * 0.20, width: sz * 0.56, height: sz * 0.07)), with: .color(.black))

                // Front wing
                var fw = Path()
                fw.move(to: CGPoint(x: px - Double(sz * 0.10), y: py - Double(sz * 0.10)))
                fw.addLine(to: CGPoint(x: px + Double(sz * 0.48), y: py - Double(sz * (0.14 + 0.52 * flap))))
                fw.addLine(to: CGPoint(x: px + Double(sz * 0.24), y: py + Double(sz * 0.12)))
                fw.closeSubpath()
                ctx.fill(fw, with: .color(pal.starNear))
                ctx.stroke(fw, with: .color(pal.starFar), lineWidth: 1.5)
            }
        }
    }

    // 2. Johnny Castaway (Sierra, 1992 — desert island, palm tree, waves, clouds & castaway)
    private static func drawJohnnyCastaway(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let horizon = h * 0.58
        // Tropical sky
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: horizon)), with: .color(pal == .ega ? Color(red: 0.22, green: 0.58, blue: 0.90) : pal.shaded(index: 5, intensity: 0.26)))
        // Drifting clouds
        for c in 0..<4 {
            let cx = CGFloat((t * 0.6 + Double(c) * 0.27).truncatingRemainder(dividingBy: 1.2) - 0.1) * w
            let cy = h * (0.12 + CGFloat(c % 2) * 0.10)
            ctx.fill(Path(ellipseIn: CGRect(x: cx - 42, y: cy - 14, width: 84, height: 28)), with: .color(pal.starNear.opacity(0.88)))
        }
        // Ocean + animated whitecap waves
        ctx.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)), with: .color(pal == .ega ? Color(red: 0.04, green: 0.26, blue: 0.62) : pal.shaded(index: 5, intensity: 0.18)))
        for r in 0..<8 {
            let wy = horizon + (h - horizon) * CGFloat(r + 1) / 9.0
            let wx = CGFloat(sin(t * 5.0 + Double(r) * 1.4)) * 24 + w * CGFloat((r % 3)) * 0.30
            ctx.fill(Path(CGRect(x: wx, y: wy, width: w * 0.14, height: 3)), with: .color(pal.shaded(index: 0, intensity: 0.9).opacity(0.5)))
        }
        // Sandy island mound
        let iw = w * 0.38, ih = h * 0.18
        let ix = w * 0.5 - iw * 0.5, iy = horizon + h * 0.08
        ctx.fill(Path(ellipseIn: CGRect(x: ix, y: iy, width: iw, height: ih)), with: .color(pal.shaded(index: 3, intensity: 0.88)))
        // Curved palm tree trunk + swaying fronds
        let sway = CGFloat(sin(t * 4.5)) * 12
        let trunkTop = CGPoint(x: w * 0.44 + sway, y: iy - h * 0.22)
        var trunk = Path()
        trunk.move(to: CGPoint(x: w * 0.48, y: iy + ih * 0.30))
        trunk.addQuadCurve(to: trunkTop, control: CGPoint(x: w * 0.42, y: iy - h * 0.04))
        ctx.stroke(trunk, with: .color(pal == .ega ? Color(red: 0.48, green: 0.30, blue: 0.14) : pal.shaded(index: 3, intensity: 0.48)), lineWidth: max(6, min(w, h) * 0.014))
        for f in 0..<5 {
            let ang = -Double.pi * 0.9 + Double(f) * 0.52
            var frond = Path()
            frond.move(to: trunkTop)
            frond.addQuadCurve(
                to: CGPoint(x: trunkTop.x + CGFloat(cos(ang)) * min(w, h) * 0.13, y: trunkTop.y + CGFloat(sin(ang)) * min(w, h) * 0.08 + 18),
                control: CGPoint(x: trunkTop.x + CGFloat(cos(ang)) * min(w, h) * 0.07, y: trunkTop.y - 22)
            )
            ctx.stroke(frond, with: .color(pal.shaded(index: 2, intensity: 0.85)), lineWidth: 5)
        }
        // Johnny pacing along the beach & waving
        let jx = w * 0.52 + CGFloat(sin(t * 2.8)) * (iw * 0.22)
        let jy = iy + ih * 0.24
        ctx.fill(Path(ellipseIn: CGRect(x: jx - 6, y: jy - 28, width: 12, height: 12)), with: .color(pal.shaded(index: 3, intensity: 0.95)))
        ctx.fill(Path(CGRect(x: jx - 5, y: jy - 16, width: 10, height: 14)), with: .color(pal.shaded(index: 1, intensity: 0.85)))
        var legs = Path()
        let strideOff = CGFloat(sin(t * 18.0)) * 5
        legs.move(to: CGPoint(x: jx - 2, y: jy - 2)); legs.addLine(to: CGPoint(x: jx - 4 + strideOff, y: jy + 10))
        legs.move(to: CGPoint(x: jx + 2, y: jy - 2)); legs.addLine(to: CGPoint(x: jx + 4 - strideOff, y: jy + 10))
        ctx.stroke(legs, with: .color(pal.starNear), lineWidth: 2.5)
    }

    // 3. Daredevil Dan (motorcycle stunt jumper over flaming buses)
    private static func drawDaredevilDan(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let groundY = h * 0.78
        ctx.fill(Path(CGRect(x: 0, y: groundY, width: w, height: h - groundY)), with: .color(pal.borderInner.opacity(0.5)))
        // Ramps
        var r1 = Path()
        r1.move(to: CGPoint(x: w * 0.14, y: groundY)); r1.addLine(to: CGPoint(x: w * 0.28, y: groundY - h * 0.14)); r1.addLine(to: CGPoint(x: w * 0.28, y: groundY)); r1.closeSubpath()
        ctx.fill(r1, with: .color(pal.shaded(index: 1, intensity: 0.8)))
        var r2 = Path()
        r2.move(to: CGPoint(x: w * 0.72, y: groundY)); r2.addLine(to: CGPoint(x: w * 0.72, y: groundY - h * 0.14)); r2.addLine(to: CGPoint(x: w * 0.86, y: groundY)); r2.closeSubpath()
        ctx.fill(r2, with: .color(pal.shaded(index: 1, intensity: 0.8)))
        // Parked buses between ramps
        for b in 0..<4 {
            let bx = w * (0.31 + CGFloat(b) * 0.098)
            ctx.fill(Path(CGRect(x: bx, y: groundY - h * 0.10, width: w * 0.082, height: h * 0.10)), with: .color(pal.shaded(index: 3, intensity: 0.85)))
        }
        // Parabolic motorcycle jump
        let prog = (t * 2.2).truncatingRemainder(dividingBy: 1.0)
        let bx = w * (0.05 + CGFloat(prog) * 0.90)
        let jumpArc: CGFloat = (prog > 0.24 && prog < 0.76)
            ? CGFloat(sin((prog - 0.24) / 0.52 * .pi)) * h * 0.36
            : 0
        let by = groundY - h * 0.06 - jumpArc
        ctx.fill(Path(ellipseIn: CGRect(x: bx - 16, y: by - 4, width: 14, height: 14)), with: .color(pal.starNear))
        ctx.fill(Path(ellipseIn: CGRect(x: bx + 6, y: by - 4, width: 14, height: 14)), with: .color(pal.starNear))
        ctx.fill(Path(CGRect(x: bx - 10, y: by - 14, width: 22, height: 10)), with: .color(pal.shaded(index: 0, intensity: 1.0)))
    }

    // 4. Hard Rain (After Dark — heavy storm sheets & vivid splash crowns)
    private static func drawHardRain(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let drops = density == .low ? 75 : (density == .normal ? 130 : 190)
        var rng = RetroRNG(seed: 0x4A8D_2A11)
        var rain = Path()
        for i in 0..<drops {
            let x0 = rng.nextUnit() * Double(w)
            let spd = 3.0 + rng.nextUnit() * 2.2
            let p = (t * spd * 3.5 + rng.nextUnit()).truncatingRemainder(dividingBy: 1.0)
            let x = CGFloat(x0) - CGFloat(p) * 64
            let y = CGFloat(p) * (h + 50) - 25
            rain.move(to: CGPoint(x: x, y: y))
            rain.addLine(to: CGPoint(x: x - 6, y: y + 26))
            if i % 7 == 0 && p > 0.85 {
                let r = CGFloat((p - 0.85) / 0.15) * 24
                ctx.stroke(Path(ellipseIn: CGRect(x: x - r, y: h * 0.92 - r * 0.25, width: r * 2, height: r * 0.5)),
                           with: .color(pal.shaded(index: 0, intensity: 0.9).opacity(1.0 - Double(r / 24.0))), lineWidth: 1.5)
            }
        }
        ctx.stroke(rain, with: .color(pal.shaded(index: 0, intensity: 0.85).opacity(0.75)), lineWidth: 1.6)
    }

    // 5. Starry Night (After Dark — twinkling skyline with toggling office lights & shooting stars)
    private static func drawStarryNight(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        var rng = RetroRNG(seed: 0x57A8_1991)
        let stars = density == .low ? 60 : 120
        for i in 0..<stars {
            let sx = CGFloat(rng.nextUnit()) * w
            let sy = CGFloat(rng.nextUnit()) * h * 0.65
            let tw = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 16.0 + Double(i) * 2.3))
            ctx.fill(Path(CGRect(x: sx, y: sy, width: 2, height: 2)), with: .color(pal.starNear.opacity(tw)))
        }
        // Buildings with toggling golden windows
        let count = 16
        let bw = w / CGFloat(count)
        for i in 0..<count {
            let bh = h * CGFloat(0.22 + rng.nextUnit() * 0.36)
            let bx = CGFloat(i) * bw
            let by = h - bh
            ctx.fill(Path(CGRect(x: bx + 1, y: by, width: bw - 2, height: bh)), with: .color(Color(white: 0.06)))
            let rows = Int(bh / 18)
            for r in 1..<rows {
                for c in 0..<3 {
                    let on = ((i * 11 + r * 7 + c * 5 + Int(t * 2.0)) % 5) < 3
                    if on {
                        ctx.fill(Path(CGRect(x: bx + 6 + CGFloat(c) * (bw - 14) / 3.0, y: by + CGFloat(r) * 18, width: max(3, bw * 0.16), height: 8)),
                                 with: .color(pal.shaded(index: 3, intensity: 0.92)))
                    }
                }
            }
        }
    }

    // 6. Mowing Man (After Dark — pixel-art lawnmower carving fresh green stripes)
    private static func drawMowingMan(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let rows = 10
        let rh = h / CGFloat(rows)
        let total = (t * 2.2).truncatingRemainder(dividingBy: Double(rows))
        let curRow = Int(total)
        let frac = total - Double(curRow)
        let tallGreen = pal == .ega ? Color(red: 0.06, green: 0.36, blue: 0.10) : pal.shaded(index: 2, intensity: 0.35)
        let cutGreen = pal == .ega ? Color(red: 0.16, green: 0.62, blue: 0.20) : pal.shaded(index: 2, intensity: 0.68)
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(tallGreen))
        for r in 0..<curRow {
            ctx.fill(Path(CGRect(x: 0, y: CGFloat(r) * rh, width: w, height: rh - 1)), with: .color(cutGreen))
        }
        let goingRight = (curRow % 2 == 0)
        let mx = goingRight ? w * CGFloat(frac) : w * CGFloat(1.0 - frac)
        let my = CGFloat(curRow) * rh
        if goingRight {
            ctx.fill(Path(CGRect(x: 0, y: my, width: mx, height: rh - 1)), with: .color(cutGreen))
        } else {
            ctx.fill(Path(CGRect(x: mx, y: my, width: w - mx, height: rh - 1)), with: .color(cutGreen))
        }
        // Red mower + operator
        ctx.fill(Path(CGRect(x: mx - 18, y: my + rh * 0.28, width: 36, height: rh * 0.44)), with: .color(pal.shaded(index: 1, intensity: 0.95)))
        ctx.fill(Path(ellipseIn: CGRect(x: mx + (goingRight ? -34 : 18), y: my + rh * 0.24, width: 16, height: 16)), with: .color(pal.shaded(index: 3, intensity: 0.95)))
    }

    // 7. Spotlight (After Dark — sweeping searchlights revealing a colorful geometric mosaic)
    private static func drawSpotlight(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let spots = density == .low ? 2 : 3
        let r = min(w, h) * 0.19
        for s in 0..<spots {
            let sx = StarSimulation.triangleBounce(t * (1.2 + Double(s) * 0.35) + Double(s) * 0.7) * (w - r * 2) + r
            let sy = StarSimulation.triangleBounce(t * (0.95 + Double(s) * 0.28) + Double(s) * 1.3) * (h - r * 2) + r
            ctx.fill(Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)),
                     with: .color(pal.shaded(index: s * 2, intensity: 0.55).opacity(0.55)))
            ctx.stroke(Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)),
                       with: .color(pal.starNear.opacity(0.65)), lineWidth: 2)
        }
    }

    // 8. String Art (After Dark — classic pin-board rainbow Bezier chord envelopes)
    private static func drawStringArt(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let rad = min(w, h) * 0.44
        let pins = density == .low ? 36 : 56
        let mult = 2.0 + sin(t * 2.0) * 1.5 + 1.5
        for i in 0..<pins {
            let a1 = Double(i) / Double(pins) * .pi * 2.0 + t * 1.2
            let a2 = a1 * mult + t * 2.4
            var p = Path()
            p.move(to: CGPoint(x: cx + CGFloat(cos(a1)) * rad, y: cy + CGFloat(sin(a1)) * rad))
            p.addLine(to: CGPoint(x: cx + CGFloat(cos(a2)) * rad, y: cy + CGFloat(sin(a2)) * rad))
            ctx.stroke(p, with: .color(pal.shaded(index: i % 6, intensity: 0.9).opacity(0.72)), lineWidth: 1.4)
        }
    }

    // 9. Lunatic Fringe (After Dark — vector arcade space shooter arena with asteroids & lasers)
    private static func drawLunaticFringe(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let shipA = t * 5.0
        let sx = cx + CGFloat(cos(shipA * 0.6)) * w * 0.18
        let sy = cy + CGFloat(sin(shipA * 0.8)) * h * 0.18
        // Vector ship
        var ship = Path()
        ship.move(to: CGPoint(x: sx + CGFloat(cos(shipA)) * 18, y: sy + CGFloat(sin(shipA)) * 18))
        ship.addLine(to: CGPoint(x: sx + CGFloat(cos(shipA + 2.4)) * 14, y: sy + CGFloat(sin(shipA + 2.4)) * 14))
        ship.addLine(to: CGPoint(x: sx + CGFloat(cos(shipA - 2.4)) * 14, y: sy + CGFloat(sin(shipA - 2.4)) * 14))
        ship.closeSubpath()
        ctx.stroke(ship, with: .color(pal.shaded(index: 0, intensity: 1.0)), lineWidth: 2.2)
        // Laser bolt
        let bolt = CGFloat((t * 14.0).truncatingRemainder(dividingBy: 1.0)) * min(w, h) * 0.45
        var las = Path()
        las.move(to: CGPoint(x: sx + CGFloat(cos(shipA)) * (20 + bolt), y: sy + CGFloat(sin(shipA)) * (20 + bolt)))
        las.addLine(to: CGPoint(x: sx + CGFloat(cos(shipA)) * (38 + bolt), y: sy + CGFloat(sin(shipA)) * (38 + bolt)))
        ctx.stroke(las, with: .color(pal.shaded(index: 3, intensity: 1.0)), lineWidth: 2.6)
        // Tumbling asteroids
        let rocks = density == .low ? 8 : 14
        var rng = RetroRNG(seed: 0x104A_71C5)
        for i in 0..<rocks {
            let rx = StarSimulation.triangleBounce(t * (0.7 + rng.nextUnit()) + rng.nextUnit() * 2) * w
            let ry = StarSimulation.triangleBounce(t * (0.6 + rng.nextUnit()) + rng.nextUnit() * 2) * h
            let rr = CGFloat(14 + rng.nextUnit() * 18)
            var poly = Path()
            for k in 0...7 {
                let a = Double(k) / 7.0 * .pi * 2.0 + t * 4.0 + Double(i)
                let jitter = (k % 2 == 0) ? 1.0 : 0.72
                let pt = CGPoint(x: rx + CGFloat(cos(a)) * rr * CGFloat(jitter), y: ry + CGFloat(sin(a)) * rr * CGFloat(jitter))
                if k == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
            }
            ctx.stroke(poly, with: .color(pal.shaded(index: (i % 5) + 1, intensity: 0.9)), lineWidth: 1.8)
        }
    }

    // 10. Bad Dog (After Dark — mischievous terrier digging holes & chasing bones across screen)
    private static func drawBadDog(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pal == .ega ? Color(red: 0.08, green: 0.24, blue: 0.10) : pal.shaded(index: 2, intensity: 0.14)))
        // Dug dirt holes
        var rng = RetroRNG(seed: 0xBAD0_6993)
        for _ in 0..<6 {
            let hx = CGFloat(0.12 + rng.nextUnit() * 0.76) * w
            let hy = CGFloat(0.20 + rng.nextUnit() * 0.65) * h
            ctx.fill(Path(ellipseIn: CGRect(x: hx - 22, y: hy - 10, width: 44, height: 20)), with: .color(Color(red: 0.24, green: 0.15, blue: 0.07)))
        }
        // Running dog sprite
        let dx = StarSimulation.triangleBounce(t * 2.4) * (w * 0.80) + w * 0.10
        let dy = StarSimulation.triangleBounce(t * 1.5 + 0.4) * (h * 0.64) + h * 0.18
        let bounce = CGFloat(abs(sin(t * 26.0))) * 10
        ctx.fill(Path(roundedRect: CGRect(x: dx - 22, y: dy - 12 - bounce, width: 44, height: 22), cornerRadius: 8), with: .color(pal.shaded(index: 3, intensity: 0.85)))
        ctx.fill(Path(ellipseIn: CGRect(x: dx + 14, y: dy - 22 - bounce, width: 20, height: 18)), with: .color(pal.shaded(index: 3, intensity: 0.95)))
        ctx.fill(Path(ellipseIn: CGRect(x: dx + 24, y: dy - 16 - bounce, width: 4, height: 4)), with: .color(.black))
    }

    // 11. Tropical Reef (After Dark — rich multi-species coral aquarium with rising bubbles)
    private static func drawTropicalReef(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(pal == .ega ? Color(red: 0.01, green: 0.15, blue: 0.26) : pal.shaded(index: 5, intensity: 0.12)))
        ctx.fill(Path(CGRect(x: 0, y: h * 0.86, width: w, height: h * 0.14)), with: .color(pal.shaded(index: 3, intensity: 0.35)))
        let fishCount = density == .low ? 8 : (density == .normal ? 14 : 20)
        var rng = RetroRNG(seed: 0xA00A_9104)
        for i in 0..<fishCount {
            let dir: CGFloat = (i % 2 == 0) ? 1 : -1
            let spd = 0.55 + rng.nextUnit() * 0.9
            let prog = (t * spd * 1.5 + rng.nextUnit()).truncatingRemainder(dividingBy: 1.0)
            let fx = dir > 0 ? CGFloat(prog) * (w + 100) - 50 : w - CGFloat(prog) * (w + 100) + 50
            let fy = h * CGFloat(0.14 + rng.nextUnit() * 0.64) + CGFloat(sin(t * 7.0 + Double(i))) * 14
            let fl = CGFloat(24 + rng.nextUnit() * 20) * (min(w, h) / 720.0)
            let fh = fl * 0.56
            let col = pal.shaded(index: i % 6, intensity: 0.95)
            ctx.fill(Path(ellipseIn: CGRect(x: fx - fl * 0.5, y: fy - fh * 0.5, width: fl, height: fh)), with: .color(col))
            // Stripe + tail
            ctx.fill(Path(CGRect(x: fx - fl * 0.12, y: fy - fh * 0.45, width: fl * 0.18, height: fh * 0.90)), with: .color(pal.starNear.opacity(0.85)))
            var tail = Path()
            tail.move(to: CGPoint(x: fx - dir * fl * 0.44, y: fy))
            tail.addLine(to: CGPoint(x: fx - dir * fl * 0.84, y: fy - fh * 0.45))
            tail.addLine(to: CGPoint(x: fx - dir * fl * 0.84, y: fy + fh * 0.45))
            tail.closeSubpath()
            ctx.fill(tail, with: .color(col))
            ctx.fill(Path(ellipseIn: CGRect(x: fx + dir * fl * 0.24 - 2.5, y: fy - fh * 0.16, width: 5, height: 5)), with: .color(.black))
        }
    }
}
