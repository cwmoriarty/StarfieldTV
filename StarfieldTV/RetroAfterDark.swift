import SwiftUI

/// After Dark & Classic Mac / Sierra Screensavers (11 modes — pixel-art sprites & layered scenes)
enum RetroAfterDark {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        toastDarkness: ToastDarknessOption = .medium
    ) {
        switch mode {
        case .adToasters: drawFlyingToasters(&context, size, elapsed, density, palette, toastDarkness)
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

    // Authentic multi-frame pixel-art sprites for Berkeley Systems Flying Toasters (3/4 top-left chrome + red knob + wide feathered wings)
    private static let toasterFrames: [[String]] = [
        // Frame 0: wings up
        [
            "..............WWWW......",
            ".............WWWWWW.....",
            "............WWWWGGW.....",
            "...........WWWWGGWW.....",
            "....KKKKKKKWWGGGWW......",
            "...KWWWWWWWKGGWWW.......",
            "..KWKKWKKWWWKWW.........",
            "..KWSWSWWSWWWKK.........",
            "..KWWWWWWWWWWGK.........",
            ".KWWWWCCWWWWGGK.........",
            "RRKWWWWCCWWWGGK..WWWW...",
            "RKKWWWWWCCWWGGK.WWWWWW..",
            ".KGGGGGGGGGGGGKWWWWGGW..",
            ".KGGGGGGGGGGGGKWWGGGWW..",
            "..KKKKKKKKKKKKK.GGWWW...",
            "....KK....KK............"
        ],
        // Frame 1: wings mid
        [
            "........................",
            "........................",
            "........................",
            "....KKKKKKK.............",
            "...KWWWWWWWK............",
            "..KWKKWKKWWWK.WWWWWW....",
            "..KWSWSWWSWWWKKWWWWWWW..",
            "..KWWWWWWWWWWGKWWGGGGW..",
            ".KWWWWCCWWWWGGKWWWWWW...",
            "RRKWWWWCCWWWGGK..WWWW...",
            "RKKWWWWWCCWWGGK.........",
            ".KGGGGGGGGGGGGK.........",
            ".KGGGGGGGGGGGGK.........",
            "..KKKKKKKKKKKKK.........",
            "....KK....KK............",
            "........................"
        ],
        // Frame 2: wings down
        [
            "........................",
            "........................",
            "........................",
            "....KKKKKKK.............",
            "...KWWWWWWWK............",
            "..KWKKWKKWWWK...........",
            "..KWSWSWWSWWWKK.........",
            "..KWWWWWWWWWWGK.........",
            ".KWWWWCCWWWWGGKWW.......",
            "RRKWWWWCCWWWGGKWWWW.....",
            "RKKWWWWWCCWWGGKWWGGW....",
            ".KGGGGGGGGGGGGKWWWWWW...",
            ".KGGGGGGGGGGGGK.WWWWGG..",
            "..KKKKKKKKKKKKK..WWWWW..",
            "....KK....KK......WWW...",
            "........................"
        ]
    ]

    private static let toastSprite: [String] = [
        "..BBBBBBBB..",
        ".BTTTTTTTTB.",
        "BTTYYYYTTTTB",
        "BTTYYYYTTTTB",
        "BTTTTTTTTTTB",
        ".BTTTTTTTTB.",
        ".BTTttttTTB.",
        ".BTTTTTTTTB.",
        ".BTTttttTTB.",
        ".BTTTTTTTTB.",
        "..BBBBBBBB.."
    ]

    // 1. Flying Toasters (After Dark, 1989 — pure pitch-black void, shaded chrome pixel-art toasters, flapping white wings & buttered toast)
    private static func drawFlyingToasters(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette, _ darkness: ToastDarknessOption) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.black)

        let toasterColors: [Character: UInt32] = [
            "K": RetroPixelBuffer.tint(38, 42, 54, palette: pal),
            "W": RetroPixelBuffer.tint(248, 250, 255, palette: pal),
            "G": RetroPixelBuffer.tint(158, 168, 186, palette: pal),
            "C": RetroPixelBuffer.tint(198, 224, 248, palette: pal),
            "S": RetroPixelBuffer.tint(255, 136, 36, palette: pal),
            "R": RetroPixelBuffer.tint(172, 46, 32, palette: pal)
        ]
        let toastColors: [Character: UInt32] = switch darkness {
        case .light: [
            "B": RetroPixelBuffer.tint(176, 114, 48, palette: pal),
            "T": RetroPixelBuffer.tint(244, 208, 128, palette: pal),
            "t": RetroPixelBuffer.tint(224, 178, 92, palette: pal),
            "Y": RetroPixelBuffer.tint(255, 246, 152, palette: pal)
        ]
        case .medium: [
            "B": RetroPixelBuffer.tint(138, 76, 26, palette: pal),
            "T": RetroPixelBuffer.tint(224, 168, 86, palette: pal),
            "t": RetroPixelBuffer.tint(198, 136, 58, palette: pal),
            "Y": RetroPixelBuffer.tint(255, 238, 120, palette: pal)
        ]
        case .dark: [
            "B": RetroPixelBuffer.tint(92, 46, 14, palette: pal),
            "T": RetroPixelBuffer.tint(164, 102, 38, palette: pal),
            "t": RetroPixelBuffer.tint(128, 76, 26, palette: pal),
            "Y": RetroPixelBuffer.tint(245, 218, 92, palette: pal)
        ]
        case .burnt: [
            "B": RetroPixelBuffer.tint(26, 14, 8, palette: pal),
            "T": RetroPixelBuffer.tint(58, 34, 18, palette: pal),
            "t": RetroPixelBuffer.tint(38, 22, 10, palette: pal),
            "Y": RetroPixelBuffer.tint(212, 184, 72, palette: pal)
        ]
        }

        let count = density == .low ? 7 : (density == .normal ? 11 : 16)
        var rng = RetroRNG(seed: 0xAF7E_AD89)
        for i in 0..<count {
            let isToast = (i % 3 == 2)
            let x0 = rng.nextUnit()
            let y0 = rng.nextUnit()
            let spd = 0.55 + rng.nextUnit() * 0.45
            let prog = (t * spd * 1.4 + x0).truncatingRemainder(dividingBy: 1.0)
            let px = Int((1.12 - prog * 1.28) * Double(bw))
            let py = Int(((y0 + prog * 0.72).truncatingRemainder(dividingBy: 1.22) - 0.10) * Double(bh))
            let scale = (i % 3 == 0) ? 2 : 1
            if isToast {
                buf.drawSprite(toastSprite, colors: toastColors, x: px, y: py, scale: scale)
            } else {
                let fIdx = Int((t * 28.0 + Double(i) * 1.3)) % 4
                let frame = toasterFrames[fIdx == 3 ? 1 : fIdx]
                buf.drawSprite(frame, colors: toasterColors, x: px, y: py, scale: scale)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 2. Johnny Castaway (Sierra, 1992 — matched to real EGA/VGA capture: bright cyan sky, deep royal-indigo rolling ocean, golden sandbar, tall palm & swimming Johnny!)
    private static func drawJohnnyCastaway(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let horizon = 98

        // Iconic 1992 Sierra bright cyan-turquoise tropical sky
        buf.fillVerticalGradient(y0: 0, y1: horizon, top: (0, 206, 240), bottom: (86, 242, 255), dither: true, palette: pal)

        // Crisp white cumulus pixel clouds
        for c in 0..<3 {
            let cx = Int((t * 1.2 + Double(c) * 0.34).truncatingRemainder(dividingBy: 1.25) * Double(bw)) - 32
            let cy = 20 + (c % 2) * 16
            let cloudW = RetroPixelBuffer.tint(252, 252, 255, palette: pal)
            let cloudS = RetroPixelBuffer.tint(188, 236, 248, palette: pal)
            buf.fillEllipse(cx, cy + 3, 22, 6, cloudS)
            buf.fillEllipse(cx - 8, cy, 14, 6, cloudW)
            buf.fillEllipse(cx + 6, cy - 1, 16, 7, cloudW)
            buf.fillEllipse(cx + 16, cy + 2, 10, 5, cloudW)
        }

        // Gliding distant seagulls
        let gullCol = RetroPixelBuffer.tint(38, 48, 66, palette: pal)
        for g in 0..<2 {
            let gx = Int((t * 2.8 + Double(g) * 0.45).truncatingRemainder(dividingBy: 1.1) * Double(bw)) - 10
            let gy = 34 + g * 12 + Int(sin(t * 10.0 + Double(g)) * 3.0)
            let wing = Int(sin(t * 28.0 + Double(g) * 1.7) * 3.0)
            buf.drawLine(gx - 5, gy - wing, gx, gy, gullCol)
            buf.drawLine(gx, gy, gx + 5, gy - wing, gullCol)
        }

        // Deep royal-indigo rolling ocean waves + bright cyan horizon surf
        buf.fillVerticalGradient(
            y0: horizon, y1: bh,
            top: (34, 80, 228), bottom: (22, 32, 200),
            dither: true, palette: pal
        )
        buf.fillRect(0, horizon, bw, 2, RetroPixelBuffer.tint(132, 246, 255, palette: pal))
        for r in 0..<10 {
            let wy = horizon + 5 + r * 8
            let waveCol = r % 2 == 0
                ? RetroPixelBuffer.tint(46, 114, 242, palette: pal)
                : RetroPixelBuffer.tint(16, 24, 156, palette: pal)
            for s in 0..<5 {
                let wx = ((s * 68 + r * 29 + Int(t * (18.0 + Double(r % 3) * 6.0))) % (bw + 40)) - 20
                buf.fillRect(wx, wy, 18 + (s % 3) * 7, 2, waveCol)
            }
        }

        // Circling shark fin on the far left ocean
        let finX = 48 + Int(cos(t * 3.0) * 24.0)
        let finY = 122 + Int(sin(t * 3.0) * 6.0)
        let finCol = RetroPixelBuffer.tint(56, 70, 92, palette: pal)
        for dy in 0..<7 {
            buf.fillRect(finX - dy / 2, finY - 7 + dy, dy + 1, 1, finCol)
        }
        buf.fillRect(finX - 6, finY, 13, 1, RetroPixelBuffer.tint(195, 246, 255, palette: pal))

        // Compact golden-yellow sandbar island positioned right-of-center (matching g2ZLxtqJuKE)
        let islandCX = 176, islandCY = 132
        buf.fillEllipse(islandCX, islandCY + 3, 58, 14, RetroPixelBuffer.tint(208, 174, 34, palette: pal))
        buf.fillEllipse(islandCX, islandCY, 54, 12, RetroPixelBuffer.tint(244, 220, 72, palette: pal))
        buf.fillEllipse(islandCX - 6, islandCY - 2, 38, 7, RetroPixelBuffer.tint(252, 236, 118, palette: pal))
        buf.fillRect(islandCX - 54, islandCY + 10, 108, 2, RetroPixelBuffer.tint(168, 248, 255, palette: pal))

        // Small wooden lean-to shelter on right side of island
        let hutCol = RetroPixelBuffer.tint(124, 78, 38, palette: pal)
        let thatch = RetroPixelBuffer.tint(198, 162, 74, palette: pal)
        buf.fillRect(198, 114, 2, 15, hutCol)
        buf.fillRect(218, 118, 2, 11, hutCol)
        for i in 0..<12 {
            buf.drawLine(194 + i * 2, 112 + i / 3, 222, 118 + i / 5, i % 2 == 0 ? thatch : hutCol)
        }

        // Tall curved segmented coconut palm tree
        let sway = sin(t * 4.5) * 3.5
        var px = 156.0, py = 124.0
        for seg in 0..<14 {
            let f = Double(seg) / 13.0
            let nx = 156.0 - sin(f * 1.45) * 16.0 + sway * f
            let ny = 124.0 - f * 58.0
            let col = (seg % 2 == 0)
                ? RetroPixelBuffer.tint(148, 88, 38, palette: pal)
                : RetroPixelBuffer.tint(112, 62, 22, palette: pal)
            buf.fillRect(Int(nx) - 2, Int(ny) - 2, 5, 5, col)
            px = nx; py = ny
        }
        let coco = RetroPixelBuffer.tint(86, 48, 18, palette: pal)
        buf.fillCircle(Int(px) - 2, Int(py) + 3, 2, coco)
        buf.fillCircle(Int(px) + 3, Int(py) + 3, 2, coco)
        let frondAngles = [-2.65, -2.05, -1.25, -0.50, 0.22, 0.68]
        for (fi, ang) in frondAngles.enumerated() {
            let fCol = (fi % 2 == 0)
                ? RetroPixelBuffer.tint(34, 168, 52, palette: pal)
                : RetroPixelBuffer.tint(20, 124, 38, palette: pal)
            for step in 1...20 {
                let d = Double(step) * 1.35
                let fx = Int(px + cos(ang) * d + sway * 0.25)
                let fy = Int(py + sin(ang) * d * 0.7 + d * d * 0.025)
                buf.fillRect(fx, fy, 2, 2, fCol)
                if step % 3 == 0 { buf.setPixel(fx, fy + 2, fCol) }
            }
        }

        // 4-act Sierra gag cycle: pacing/waving, fishing, campfire, AND swimming in the royal-blue ocean!
        let act = Int(t * 1.8) % 4
        if act == 3 {
            let sx = 92 + Int(sin(t * 6.0) * 24.0)
            let sy = 144 + Int(sin(t * 18.0) * 2.0)
            buf.fillRect(sx - 4, sy - 6, 8, 6, RetroPixelBuffer.tint(244, 192, 144, palette: pal))
            buf.fillRect(sx - 4, sy - 8, 8, 2, RetroPixelBuffer.tint(224, 168, 52, palette: pal))
            let armOff = sin(t * 28.0) > 0 ? -7 : 5
            buf.fillRect(sx + armOff, sy - 5, 5, 3, RetroPixelBuffer.tint(244, 192, 144, palette: pal))
            buf.fillRect(sx - 10, sy, 20, 2, RetroPixelBuffer.tint(248, 252, 255, palette: pal))
            buf.fillRect(sx - 6, sy - 2, 2, 2, RetroPixelBuffer.tint(248, 252, 255, palette: pal))
            buf.fillRect(sx + 5, sy - 2, 2, 2, RetroPixelBuffer.tint(248, 252, 255, palette: pal))
        } else {
            let jx = 166 + Int(sin(t * 2.4) * 14.0)
            let jy = 112
            let waveUp = sin(t * 14.0) > 0
            let johnny: [String] = [
                "..HHH...",
                "..SSS...",
                "..BBB...",
                waveUp ? "S.RRR.S." : "..RRR...",
                ".SRRRRS.",
                "..WWWW..",
                "..W..W..",
                "..S..S.."
            ]
            let jColors: [Character: UInt32] = [
                "H": RetroPixelBuffer.tint(224, 178, 62, palette: pal),
                "S": RetroPixelBuffer.tint(244, 186, 140, palette: pal),
                "B": RetroPixelBuffer.tint(164, 108, 46, palette: pal),
                "R": RetroPixelBuffer.tint(212, 62, 54, palette: pal),
                "W": RetroPixelBuffer.tint(238, 238, 242, palette: pal)
            ]
            buf.drawSprite(johnny, colors: jColors, x: jx, y: jy, scale: 2)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 3. Daredevil Dan (night stadium stunt jumper over painted buses & ring of fire)
    private static func drawDaredevilDan(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: 142, top: (6, 8, 26), bottom: (22, 16, 48), dither: true, palette: pal)
        buf.fillRect(0, 142, bw, 38, RetroPixelBuffer.tint(46, 46, 54, palette: pal))
        buf.fillRect(0, 142, bw, 2, RetroPixelBuffer.tint(180, 180, 190, palette: pal))

        // Stadium floodlight beams
        for sx in [52, 268] {
            for dy in 0..<110 {
                let half = 4 + dy / 3
                let a = max(0, 28 - dy / 4)
                for dx in -half...half {
                    buf.blendAdd(sx + dx, 14 + dy, r: a, g: a, b: a + 6, palette: pal)
                }
            }
            buf.fillCircle(sx, 14, 5, RetroPixelBuffer.tint(255, 250, 220, palette: pal))
        }

        // Launch & landing ramps
        for dx in 0..<42 {
            let h = dx * 24 / 42
            buf.fillRect(46 + dx, 142 - h, 1, h, RetroPixelBuffer.tint(210, 48, 42, palette: pal))
            buf.fillRect(274 - dx, 142 - h, 1, h, RetroPixelBuffer.tint(210, 48, 42, palette: pal))
        }

        // 4 detailed yellow stunt school buses
        for b in 0..<4 {
            let bx = 98 + b * 32
            buf.fillRect(bx, 120, 28, 18, RetroPixelBuffer.tint(238, 186, 36, palette: pal))
            buf.fillRect(bx, 130, 28, 2, RetroPixelBuffer.tint(30, 30, 35, palette: pal))
            for win in 0..<4 {
                buf.fillRect(bx + 2 + win * 6, 123, 4, 5, RetroPixelBuffer.tint(140, 210, 245, palette: pal))
            }
            buf.fillCircle(bx + 6, 139, 3, RetroPixelBuffer.tint(24, 24, 28, palette: pal))
            buf.fillCircle(bx + 22, 139, 3, RetroPixelBuffer.tint(24, 24, 28, palette: pal))
        }

        // Ring of fire above the center bus
        for k in 0..<24 {
            let a = Double(k) / 24.0 * .pi * 2.0 + t * 14.0
            let fx = 160 + Int(cos(a) * 14.0), fy = 84 + Int(sin(a) * 20.0)
            buf.drawGlowDisk(fx, fy, radius: 4, r: 255, g: 130, b: 20, palette: pal)
        }

        // Parabolic motorcycle + helmeted rider
        let prog = (t * 2.1).truncatingRemainder(dividingBy: 1.0)
        let mx = Int(16.0 + prog * 288.0)
        let arc = (prog > 0.24 && prog < 0.76) ? sin((prog - 0.24) / 0.52 * .pi) * 66.0 : 0.0
        let my = 132 - Int(arc)
        let bike: [String] = [
            "....WWW...",
            "....RBB...",
            "..RRRRRR..",
            ".K..RR..K.",
            "KKK....KKK",
            ".K......K."
        ]
        let bCol: [Character: UInt32] = [
            "W": RetroPixelBuffer.tint(250, 250, 255, palette: pal),
            "R": RetroPixelBuffer.tint(240, 48, 48, palette: pal),
            "B": RetroPixelBuffer.tint(48, 128, 245, palette: pal),
            "K": RetroPixelBuffer.tint(200, 206, 218, palette: pal)
        ]
        buf.drawSprite(bike, colors: bCol, x: mx - 10, y: my - 10, scale: 2)
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 4. Hard Rain (After Dark — stormy blue-slate sky, diagonal rain sheets, ripples & flashes)
    private static func drawHardRain(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let flash = sin(t * 29.0) > 0.96 ? 48 : 0
        buf.fillVerticalGradient(
            y0: 0, y1: bh,
            top: (6 + flash, 14 + flash, 32 + flash),
            bottom: (14 + flash / 2, 26 + flash / 2, 48 + flash / 2),
            dither: false, palette: pal
        )
        let drops = density == .low ? 90 : (density == .normal ? 150 : 220)
        var rng = RetroRNG(seed: 0x4A8D_2A11)
        let dropCol = RetroPixelBuffer.tint(142, 212, 255, palette: pal)
        let splashCol = RetroPixelBuffer.tint(205, 242, 255, palette: pal)
        for i in 0..<drops {
            let x0 = rng.nextUnit() * Double(bw + 40)
            let spd = 2.6 + rng.nextUnit() * 2.2
            let p = (t * spd * 3.4 + rng.nextUnit()).truncatingRemainder(dividingBy: 1.0)
            let x = Int(x0 - p * 36.0)
            let y = Int(p * Double(bh + 20)) - 10
            buf.drawLine(x, y, x - 3, y + 10, dropCol)
            if i % 6 == 0 && p > 0.84 {
                let rad = Int((p - 0.84) / 0.16 * 12.0)
                buf.fillEllipse(x, bh - 12, max(1, rad), max(1, rad / 3), splashCol)
                buf.fillEllipse(x, bh - 12, max(0, rad - 1), max(0, rad / 3 - 1), RetroPixelBuffer.tint(12, 24, 44, palette: pal))
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 5. Starry Night (After Dark — pixel-art skyline with toggling golden windows, crescent moon & meteors)
    private static func drawStarryNight(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: bh, top: (4, 6, 22), bottom: (18, 22, 54), dither: true, palette: pal)
        var rng = RetroRNG(seed: 0x57A8_1991)
        let stars = density == .low ? 70 : 130
        for i in 0..<stars {
            let sx = rng.nextInt(bw), sy = rng.nextInt(120)
            let b = 120 + Int(135.0 * (0.5 + 0.5 * sin(t * 14.0 + Double(i) * 1.9)))
            buf.setPixel(sx, sy, RetroPixelBuffer.tint(b, b, min(255, b + 20), palette: pal))
        }
        // Crescent moon
        buf.fillCircle(266, 30, 12, RetroPixelBuffer.tint(252, 244, 198, palette: pal))
        buf.fillCircle(272, 27, 11, RetroPixelBuffer.tint(8, 10, 30, palette: pal))

        // Shooting star
        let mp = (t * 2.2).truncatingRemainder(dividingBy: 1.0)
        if mp < 0.25 {
            let mf = mp / 0.25
            let mx = Int(40 + mf * 160), my = Int(16 + mf * 44)
            buf.drawLine(mx - 14, my - 4, mx, my, RetroPixelBuffer.tint(255, 255, 230, palette: pal))
        }

        // Layered city towers with crisp lit/unlit windows
        let count = 16
        let colW = bw / count
        for i in 0..<count {
            let h = 42 + rng.nextInt(72)
            let bx = i * colW
            let by = bh - h
            buf.fillRect(bx + 1, by, colW - 2, h, RetroPixelBuffer.tint(12, 16, 28, palette: pal))
            buf.fillRect(bx + 1, by, colW - 2, 1, RetroPixelBuffer.tint(46, 58, 86, palette: pal))
            for wy in stride(from: by + 5, to: bh - 6, by: 6) {
                for wx in stride(from: bx + 4, to: bx + colW - 4, by: 5) {
                    let on = ((i * 13 + wy * 7 + wx * 3 + Int(t * 1.8)) % 7) < 4
                    if on {
                        buf.fillRect(wx, wy, 3, 3, RetroPixelBuffer.tint(255, 224, 104, palette: pal))
                    }
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 6. Mowing Man (After Dark — dual-tone lawn stripes, daisies, pixel mower & flying clippings)
    private static func drawMowingMan(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let rows = 9
        let rh = bh / rows
        let tall = RetroPixelBuffer.tint(24, 104, 34, palette: pal)
        let cutA = RetroPixelBuffer.tint(54, 166, 62, palette: pal)
        let cutB = RetroPixelBuffer.tint(44, 146, 52, palette: pal)
        buf.clear(tall)

        // Uncut grass blades & daisies
        var drng = RetroRNG(seed: 0x0A15_1992)
        for _ in 0..<55 {
            let dx = drng.nextInt(bw), dy = drng.nextInt(bh)
            buf.setPixel(dx, dy, RetroPixelBuffer.tint(255, 255, 240, palette: pal))
            buf.setPixel(dx + 1, dy, RetroPixelBuffer.tint(255, 220, 48, palette: pal))
        }

        let total = (t * 2.1).truncatingRemainder(dividingBy: Double(rows))
        let curRow = Int(total)
        let frac = total - Double(curRow)
        for r in 0..<curRow {
            buf.fillRect(0, r * rh, bw, rh, (r % 2 == 0) ? cutA : cutB)
        }
        let goingRight = (curRow % 2 == 0)
        let mx = goingRight ? Int(Double(bw) * frac) : Int(Double(bw) * (1.0 - frac))
        let my = curRow * rh
        if goingRight {
            buf.fillRect(0, my, mx, rh, cutA)
        } else {
            buf.fillRect(mx, my, bw - mx, rh, cutB)
        }

        // Flying grass clippings behind mower
        let dir = goingRight ? -1 : 1
        for k in 0..<8 {
            let cx = mx + dir * (10 + (k * 3 + Int(t * 90.0)) % 14)
            let cy = my + 8 + ((k * 7) % 10) - 4
            buf.setPixel(cx, cy, RetroPixelBuffer.tint(124, 232, 92, palette: pal))
        }

        // Pixel-art red lawnmower & straw-hatted operator
        let mower: [String] = [
            ".YYY........",
            ".YPY........",
            "..BBR.......",
            "..BB.RRRRR..",
            "..KK.RRRRR..",
            ".....KK.KK.."
        ]
        let mCol: [Character: UInt32] = [
            "Y": RetroPixelBuffer.tint(246, 214, 96, palette: pal),
            "P": RetroPixelBuffer.tint(242, 184, 146, palette: pal),
            "B": RetroPixelBuffer.tint(56, 118, 228, palette: pal),
            "R": RetroPixelBuffer.tint(228, 42, 42, palette: pal),
            "K": RetroPixelBuffer.tint(34, 38, 44, palette: pal)
        ]
        buf.drawSprite(mower, colors: mCol, x: mx - 12, y: my + 3, scale: 2, flipX: !goingRight)
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 7. Spotlight (After Dark — roving circular spotlights illuminating a vibrant geometric tapestry)
    private static func drawSpotlight(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 240, bh = 135
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let spots = density == .low ? 2 : 3
        let centers: [(Double, Double)] = (0..<spots).map { s in
            (
                Double(StarSimulation.triangleBounce(t * (1.2 + Double(s) * 0.35) + Double(s) * 0.7)) * Double(bw),
                Double(StarSimulation.triangleBounce(t * (0.95 + Double(s) * 0.28) + Double(s) * 1.3)) * Double(bh)
            )
        }
        let rad2 = 34.0 * 34.0
        for y in 0..<bh {
            let row = y * bw
            for x in 0..<bw {
                var lit = 0.0
                for (cx, cy) in centers {
                    let d2 = (Double(x) - cx) * (Double(x) - cx) + (Double(y) - cy) * (Double(y) - cy)
                    if d2 < rad2 { lit = max(lit, 1.0 - d2 / rad2 * 0.35) }
                }
                if lit <= 0.01 {
                    buf.pixels[row + x] = RetroPixelBuffer.black
                } else {
                    let pattern = ((x >> 4) ^ (y >> 4)) & 7
                    buf.pixels[row + x] = RetroPixelBuffer.hsv(Double(pattern) / 8.0, 0.85, lit, palette: pal)
                }
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 8. String Art (After Dark — luminous rainbow pin-board chord envelopes)
    private static func drawStringArt(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let rad = min(w, h) * 0.44
        let pins = density == .low ? 48 : 72
        let mult = 2.0 + sin(t * 2.0) * 1.5 + 1.5
        for i in 0..<pins {
            let a1 = Double(i) / Double(pins) * .pi * 2.0 + t * 1.2
            let a2 = a1 * mult + t * 2.4
            var p = Path()
            p.move(to: CGPoint(x: cx + CGFloat(cos(a1)) * rad, y: cy + CGFloat(sin(a1)) * rad))
            p.addLine(to: CGPoint(x: cx + CGFloat(cos(a2)) * rad, y: cy + CGFloat(sin(a2)) * rad))
            ctx.stroke(p, with: .color(pal.shaded(index: i % 6, intensity: 0.95).opacity(0.68)), lineWidth: 1.5)
        }
    }

    // 9. Lunatic Fringe (After Dark — glowing vector arcade space arena)
    private static func drawLunaticFringe(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let shipA = t * 5.0
        let sx = cx + CGFloat(cos(shipA * 0.6)) * w * 0.18
        let sy = cy + CGFloat(sin(shipA * 0.8)) * h * 0.18
        var ship = Path()
        ship.move(to: CGPoint(x: sx + CGFloat(cos(shipA)) * 20, y: sy + CGFloat(sin(shipA)) * 20))
        ship.addLine(to: CGPoint(x: sx + CGFloat(cos(shipA + 2.4)) * 15, y: sy + CGFloat(sin(shipA + 2.4)) * 15))
        ship.addLine(to: CGPoint(x: sx + CGFloat(cos(shipA - 2.4)) * 15, y: sy + CGFloat(sin(shipA - 2.4)) * 15))
        ship.closeSubpath()
        ctx.stroke(ship, with: .color(pal.shaded(index: 0, intensity: 0.45)), lineWidth: 5.5)
        ctx.stroke(ship, with: .color(pal.shaded(index: 0, intensity: 1.1)), lineWidth: 2.2)

        let bolt = CGFloat((t * 14.0).truncatingRemainder(dividingBy: 1.0)) * min(w, h) * 0.45
        var las = Path()
        las.move(to: CGPoint(x: sx + CGFloat(cos(shipA)) * (22 + bolt), y: sy + CGFloat(sin(shipA)) * (22 + bolt)))
        las.addLine(to: CGPoint(x: sx + CGFloat(cos(shipA)) * (44 + bolt), y: sy + CGFloat(sin(shipA)) * (44 + bolt)))
        ctx.stroke(las, with: .color(pal.shaded(index: 3, intensity: 1.1)), lineWidth: 3.0)

        let rocks = density == .low ? 8 : 14
        var rng = RetroRNG(seed: 0x104A_71C5)
        for i in 0..<rocks {
            let rx = StarSimulation.triangleBounce(t * (0.7 + rng.nextUnit()) + rng.nextUnit() * 2) * w
            let ry = StarSimulation.triangleBounce(t * (0.6 + rng.nextUnit()) + rng.nextUnit() * 2) * h
            let rr = CGFloat(14 + rng.nextUnit() * 20)
            var poly = Path()
            for k in 0...7 {
                let a = Double(k) / 7.0 * .pi * 2.0 + t * 4.0 + Double(i)
                let jitter = (k % 2 == 0) ? 1.0 : 0.72
                let pt = CGPoint(x: rx + CGFloat(cos(a)) * rr * CGFloat(jitter), y: ry + CGFloat(sin(a)) * rr * CGFloat(jitter))
                if k == 0 { poly.move(to: pt) } else { poly.addLine(to: pt) }
            }
            ctx.stroke(poly, with: .color(pal.shaded(index: (i % 5) + 1, intensity: 0.95)), lineWidth: 2.0)
        }
    }

    // 10. Bad Dog (After Dark — pixel-art spotted terrier digging holes & chasing bones on fenced lawn)
    private static func drawBadDog(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: 42, top: (72, 148, 224), bottom: (146, 206, 246), dither: true, palette: pal)
        // Wooden picket fence
        for fx in stride(from: 0, to: bw, by: 10) {
            buf.fillRect(fx + 1, 22, 8, 24, RetroPixelBuffer.tint(234, 228, 212, palette: pal))
            buf.fillRect(fx + 2, 19, 6, 3, RetroPixelBuffer.tint(246, 242, 232, palette: pal))
        }
        buf.fillRect(0, 30, bw, 3, RetroPixelBuffer.tint(202, 194, 174, palette: pal))
        buf.fillVerticalGradient(y0: 44, y1: bh, top: (48, 136, 46), bottom: (32, 102, 34), dither: true, palette: pal)

        // Dug dirt mounds + buried bone
        var rng = RetroRNG(seed: 0xBAD0_6993)
        for _ in 0..<5 {
            let hx = 36 + rng.nextInt(248), hy = 66 + rng.nextInt(96)
            buf.fillEllipse(hx, hy, 14, 6, RetroPixelBuffer.tint(104, 66, 32, palette: pal))
            buf.fillEllipse(hx, hy + 1, 10, 4, RetroPixelBuffer.tint(58, 34, 16, palette: pal))
        }
        // Pixel-art spotted terrier
        let prog = StarSimulation.triangleBounce(t * 2.2)
        let dx = Int(28.0 + Double(prog) * 244.0)
        let dy = Int(74.0 + Double(StarSimulation.triangleBounce(t * 1.4 + 0.3)) * 78.0) - Int(abs(sin(t * 26.0)) * 6.0)
        let facingLeft = sin(t * 2.2 * .pi) < 0
        let dog: [String] = [
            ".........KK..",
            "........KWWK.",
            ".W......WWKW.",
            "..WWKKKKWWWWK",
            "..WWWWWWWWW..",
            "..WWKKWWWWW..",
            "..WW....WW...",
            "..K.....K...."
        ]
        let dCol: [Character: UInt32] = [
            "W": RetroPixelBuffer.tint(244, 236, 218, palette: pal),
            "K": RetroPixelBuffer.tint(112, 68, 36, palette: pal)
        ]
        buf.drawSprite(dog, colors: dCol, x: dx, y: dy, scale: 2, flipX: facingLeft)
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 11. Tropical Reef (After Dark — coral reef, sunbeams & multi-species pixel-art tropical fish)
    private static func drawTropicalReef(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: 152, top: (8, 72, 138), bottom: (4, 28, 66), dither: true, palette: pal)

        // Subtle sunlit caustic shafts
        for s in 0..<5 {
            let x0 = 30 + s * 64 + Int(sin(t * 3.0 + Double(s)) * 12.0)
            for y in 0..<148 {
                let w = 10 + y / 7
                let cx = x0 + y / 5
                let glow = max(0, 18 - y / 9)
                for dx in -w / 2 ... w / 2 {
                    buf.blendAdd(cx + dx, y, r: glow / 2, g: glow, b: glow + 4, palette: pal)
                }
            }
        }

        // Sandy seafloor & coral heads
        buf.fillVerticalGradient(y0: 152, y1: bh, top: (208, 178, 114), bottom: (156, 126, 74), dither: true, palette: pal)
        let coralCols = [
            RetroPixelBuffer.tint(234, 92, 124, palette: pal),
            RetroPixelBuffer.tint(244, 146, 56, palette: pal),
            RetroPixelBuffer.tint(176, 86, 224, palette: pal)
        ]
        for c in 0..<6 {
            let cx = 24 + c * 54
            let col = coralCols[c % coralCols.count]
            buf.fillEllipse(cx, 152, 14, 10, col)
            buf.fillEllipse(cx - 8, 145, 7, 8, col)
            buf.fillEllipse(cx + 8, 146, 6, 7, col)
        }

        // Swaying kelp fronds
        let kelpCol = RetroPixelBuffer.tint(34, 154, 72, palette: pal)
        for k in 0..<8 {
            let kx = 14 + k * 42
            for seg in 0..<38 {
                let sw = Int(sin(t * 7.0 + Double(k) + Double(seg) * 0.16) * 4.0)
                buf.fillRect(kx + sw, 154 - seg, 2, 2, kelpCol)
            }
        }

        // Pixel-art clownfish & angelfish sprites
        let clownFish: [String] = [
            "....OOOOO...",
            "..OOWOOWOO..",
            ".OOWWOOWWOK.",
            "OOOWWOOWWOOO",
            ".OOWWOOWWOO.",
            "..OOWOOWOO..",
            "....OOOO...."
        ]
        let angelFish: [String] = [
            ".....YY.....",
            "...YYYYYY...",
            "..YYKYYKYY..",
            ".YYYKYYKYYK.",
            "YYYYKYYKYYYY",
            ".YYYKYYKYYY.",
            "..YYKYYKYY..",
            "...YYYYYY...",
            ".....YY....."
        ]
        let clownColors: [Character: UInt32] = [
            "O": RetroPixelBuffer.tint(255, 118, 28, palette: pal),
            "W": RetroPixelBuffer.tint(248, 250, 255, palette: pal),
            "K": RetroPixelBuffer.tint(16, 18, 24, palette: pal)
        ]
        let angelColors: [Character: UInt32] = [
            "Y": RetroPixelBuffer.tint(252, 222, 62, palette: pal),
            "K": RetroPixelBuffer.tint(28, 36, 56, palette: pal)
        ]
        let blueTangColors: [Character: UInt32] = [
            "O": RetroPixelBuffer.tint(38, 128, 246, palette: pal),
            "W": RetroPixelBuffer.tint(252, 226, 52, palette: pal),
            "K": RetroPixelBuffer.tint(12, 18, 32, palette: pal)
        ]

        let fishCount = density == .low ? 7 : (density == .normal ? 12 : 17)
        var rng = RetroRNG(seed: 0xA00A_9104)
        for i in 0..<fishCount {
            let goingRight = (i % 2 == 0)
            let spd = 0.48 + rng.nextUnit() * 0.72
            let prog = (t * spd * 1.4 + rng.nextUnit()).truncatingRemainder(dividingBy: 1.0)
            let fx = goingRight ? Int(prog * Double(bw + 44)) - 22 : bw - Int(prog * Double(bw + 44)) + 22
            let fy = 22 + rng.nextInt(108) + Int(sin(t * 7.0 + Double(i)) * 5.0)
            if i % 3 == 0 {
                buf.drawSprite(angelFish, colors: angelColors, x: fx, y: fy, scale: 2, flipX: !goingRight)
            } else if i % 3 == 1 {
                buf.drawSprite(clownFish, colors: clownColors, x: fx, y: fy, scale: 2, flipX: !goingRight)
            } else {
                buf.drawSprite(clownFish, colors: blueTangColors, x: fx, y: fy, scale: 2, flipX: !goingRight)
            }
        }

        // Rising oxygen bubbles
        let bubCol = RetroPixelBuffer.tint(196, 238, 255, palette: pal)
        for b in 0..<18 {
            let bx = 20 + (b * 19) % 280 + Int(sin(t * 8.0 + Double(b)) * 3.0)
            let by = 152 - Int((t * 32.0 + Double(b) * 19.0).truncatingRemainder(dividingBy: 148.0))
            buf.setPixel(bx, by, bubCol)
            buf.setPixel(bx + 1, by, bubCol)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }
}
