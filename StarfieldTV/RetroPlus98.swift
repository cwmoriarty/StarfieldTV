import SwiftUI

/// Microsoft Plus! 95 & Windows 98 / Plus! 98 Screensavers (17 rich themed modes)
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

    // 1. Plus! 95: The Golden Era (Art Deco Chrysler skyline, glowing gold sunburst & sweeping premiere spotlights)
    private static func drawGoldenEra(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: bh, top: (10, 8, 18), bottom: (46, 30, 12), dither: true, palette: pal)

        // Metallic gold Art Deco sunburst rays radiating behind skyline
        let cx = 160.0, cy = 128.0
        for y in 0..<bh {
            let dy = Double(y) - cy
            for x in 0..<bw {
                let dx = Double(x) - cx
                let ang = atan2(dy, dx) + t * 0.6
                let ray = sin(ang * 16.0)
                if ray > 0.35 {
                    let dist = hypot(dx, dy)
                    let atten = max(0.0, 1.0 - dist / 210.0) * (ray - 0.35) * 0.9
                    let addR = Int(165 * atten), addG = Int(124 * atten), addB = Int(34 * atten)
                    buf.blendAdd(x, y, r: addR, g: addG, b: addB, palette: pal)
                }
            }
        }

        // Sweeping theater spotlights from left and right
        for s in 0..<2 {
            let sx = s == 0 ? 48.0 : 272.0
            let sweep = (s == 0 ? 0.45 : -0.45) + sin(t * 4.5 + Double(s) * 2.1) * 0.42
            for step in 0..<150 {
                let d = Double(step)
                let bx = Int(sx + sin(sweep) * d)
                let by = Int(168.0 - cos(sweep) * d)
                let w = 2 + step / 12
                let a = max(0, 32 - step / 5)
                for dx in -w...w {
                    buf.blendAdd(bx + dx, by, r: a, g: a * 3 / 4, b: a / 4, palette: pal)
                }
            }
        }

        // Stepped obsidian & brass Art Deco skyscrapers + Chrysler spire
        let bld = RetroPixelBuffer.tint(18, 16, 22, palette: pal)
        let gold = RetroPixelBuffer.tint(234, 186, 74, palette: pal)
        let warmWin = RetroPixelBuffer.tint(255, 224, 128, palette: pal)
        let towers: [(Int, Int, Int)] = [(16, 42, 86), (62, 34, 108), (104, 30, 96), (138, 44, 132), (186, 32, 102), (224, 38, 114), (266, 40, 82)]
        for (bx, w, h) in towers {
            let top = bh - h
            buf.fillRect(bx, top, w, h, bld)
            buf.fillRect(bx, top, w, 2, gold)
            buf.fillRect(bx + 4, top - 10, w - 8, 10, bld)
            buf.fillRect(bx + 4, top - 10, w - 8, 2, gold)
            // Vertical Art Deco glowing window fins
            for wx in stride(from: bx + 5, to: bx + w - 5, by: 6) {
                for wy in stride(from: top + 6, to: bh - 6, by: 7) {
                    if ((wx * 3 + wy * 5) % 11) < 7 {
                        buf.fillRect(wx, wy, 3, 4, warmWin)
                    }
                }
            }
        }
        // Central Art Deco spire
        buf.fillRect(159, 14, 2, 34, gold)
        buf.fillRect(152, 28, 16, 12, bld)
        buf.fillRect(152, 28, 16, 2, gold)
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 2. Plus! 95: Leonardo da Vinci (aged parchment, sepia Vitruvian study & meshed Renaissance gears)
    private static func drawDaVinci(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        // Aged stippled parchment with warm vignette
        for y in 0..<bh {
            let ny = abs(Double(y) / Double(bh) - 0.5) * 2.0
            let row = y * bw
            for x in 0..<bw {
                let nx = abs(Double(x) / Double(bw) - 0.5) * 2.0
                let vig = max(0.42, 1.0 - (nx * nx * 0.35 + ny * ny * 0.35))
                let grain = Double(((x &* 37 ^ y &* 91) & 15)) * 0.008
                let f = min(1.0, vig + grain)
                buf.pixels[row + x] = RetroPixelBuffer.tint(Int(224 * f), Int(196 * f), Int(144 * f), palette: pal)
            }
        }
        let ink = RetroPixelBuffer.tint(86, 52, 28, palette: pal)
        let inkLight = RetroPixelBuffer.tint(138, 96, 56, palette: pal)
        // Vitruvian circle & square
        let cx = 160, cy = 90, r = 64
        for a in 0..<360 {
            let rad = Double(a) * .pi / 180.0
            buf.setPixel(cx + Int(cos(rad) * Double(r)), cy + Int(sin(rad) * Double(r)), ink)
        }
        buf.fillRect(cx - 52, cy - 44, 104, 1, inkLight)
        buf.fillRect(cx - 52, cy + 60, 104, 1, inkLight)
        buf.fillRect(cx - 52, cy - 44, 1, 104, inkLight)
        buf.fillRect(cx + 52, cy - 44, 1, 104, inkLight)
        // Rotating wooden gears
        for g in 0..<2 {
            let gx = g == 0 ? 116 : 206, gy = g == 0 ? 94 : 84
            let gr = g == 0 ? 34.0 : 24.0
            let rot = t * (g == 0 ? 5.0 : -7.0)
            for k in 0..<12 {
                let a = rot + Double(k) * (.pi / 6.0)
                buf.drawLine(gx, gy, gx + Int(cos(a) * gr), gy + Int(sin(a) * gr), ink)
                buf.fillCircle(gx + Int(cos(a) * (gr + 3)), gy + Int(sin(a) * (gr + 3)), 2, ink)
            }
            buf.fillCircle(gx, gy, 7, inkLight)
        }
        buf.drawText5x7("LEONARDO DA VINCI 1490", x: 96, y: 162, color: ink)
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 3. Plus! 95: Science (Glowing 3D Bohr atom with volumetric electron trails & nucleus cluster)
    private static func drawScience(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: bh, top: (4, 10, 26), bottom: (12, 24, 46), dither: false, palette: pal)
        let cx = 160.0, cy = 90.0
        // Nucleus protons & neutrons
        for n in 0..<7 {
            let a = t * 6.0 + Double(n) * 0.9
            let nx = Int(cx + cos(a) * 6.0), ny = Int(cy + sin(a * 1.3) * 6.0)
            buf.fillShadedSphere(nx, ny, 6, r: n % 2 == 0 ? 245 : 72, g: n % 2 == 0 ? 68 : 158, b: n % 2 == 0 ? 68 : 245, palette: pal)
        }
        let orbits = density == .low ? 3 : 4
        for o in 0..<orbits {
            let tilt = Double(o) * (.pi / Double(orbits)) + t * 0.5
            for s in 0..<90 {
                let a = Double(s) / 90.0 * .pi * 2.0
                let x0 = cos(a) * 108.0, y0 = sin(a) * 38.0
                let px = Int(cx + x0 * cos(tilt) - y0 * sin(tilt))
                let py = Int(cy + x0 * sin(tilt) + y0 * cos(tilt))
                buf.blendAdd(px, py, r: 22, g: 72, b: 112, palette: pal)
            }
            // Glowing electron + trail
            for k in 0..<10 {
                let ea = t * (12.0 + Double(o) * 2.2) + Double(o) * 1.4 - Double(k) * 0.09
                let x0 = cos(ea) * 108.0, y0 = sin(ea) * 38.0
                let ex = Int(cx + x0 * cos(tilt) - y0 * sin(tilt))
                let ey = Int(cy + x0 * sin(tilt) + y0 * cos(tilt))
                let f = 1.0 - Double(k) / 10.0
                buf.drawGlowDisk(ex, ey, radius: k == 0 ? 7 : 4, r: Int(80 * f), g: Int(235 * f), b: Int(255 * f), palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: true)
    }

    // 4. Plus! 95: Mystery (Matched to real Plus! 95 capture: pure pitch-black night, centered Victorian mansard mansion, yellow toggling windows, crooked bare trees & crescent moon!)
    private static func drawMystery(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let flash = sin(t * 27.0) > 0.93 ? 75 : 0
        if flash > 0 {
            buf.fillVerticalGradient(
                y0: 0, y1: bh,
                top: (75, 86, 138),
                bottom: (30, 34, 62),
                dither: true, palette: pal
            )
        } else {
            buf.clear(RetroPixelBuffer.black)
        }
        // Pale crescent/half moon near top-right
        buf.fillCircle(232, 34, 15, RetroPixelBuffer.tint(236, 232, 198, palette: pal))
        buf.fillCircle(238, 32, 14, flash > 0 ? RetroPixelBuffer.tint(68, 78, 126, palette: pal) : RetroPixelBuffer.black)
        // Lightning bolt during flash
        if flash > 0 {
            var lx = 68, ly = 0
            let boltCol = RetroPixelBuffer.tint(230, 244, 255, palette: pal)
            for seg in 0..<8 {
                let nx = lx + (seg % 2 == 0 ? 12 : -10), ny = ly + 15
                buf.drawLine(lx, ly, nx, ny, boltCol)
                buf.drawLine(lx + 1, ly, nx + 1, ny, boltCol)
                lx = nx; ly = ny
            }
        }
        // Hill & centered Victorian mansard haunted mansion
        buf.fillEllipse(160, 178, 142, 34, RetroPixelBuffer.tint(18, 16, 24, palette: pal))
        let facade = RetroPixelBuffer.tint(38, 34, 46, palette: pal)
        let roof = RetroPixelBuffer.tint(22, 20, 30, palette: pal)
        buf.fillRect(104, 96, 112, 62, facade)
        buf.fillRect(142, 66, 36, 34, facade)
        for i in 0..<24 {
            buf.fillRect(142 + i / 2, 66 - i, 36 - i, 1, roof)
            buf.fillRect(100 + i, 96 - i, 44 - i * 2, 1, roof)
            buf.fillRect(176 + i, 96 - i, 44 - i * 2, 1, roof)
        }
        // Flickering bright yellow square haunted windows
        for r in 0..<2 {
            for c in 0..<4 {
                let lit = ((r * 3 + c * 5 + Int(t * 2.5)) % 5) < 3
                if lit {
                    let glow = 228 + Int(sin(t * 28.0 + Double(c)) * 24)
                    buf.fillRect(114 + c * 24, 106 + r * 22, 12, 14, RetroPixelBuffer.tint(min(255, glow), min(255, glow * 7 / 8), 58, palette: pal))
                } else {
                    buf.fillRect(114 + c * 24, 106 + r * 22, 12, 14, RetroPixelBuffer.tint(14, 12, 20, palette: pal))
                }
            }
        }
        buf.fillRect(156, 74, 8, 12, RetroPixelBuffer.tint(255, 224, 68, palette: pal))
        // Crooked bare dead trees framing BOTH left & right sides
        let treeCol = RetroPixelBuffer.tint(32, 28, 36, palette: pal)
        for tx in [42, 276] {
            buf.fillRect(tx - 3, 98, 6, 72, treeCol)
            for b in 0..<7 {
                buf.drawLine(tx, 106 + b * 6, tx - 10 - b * 3, 98 + b * 3, treeCol)
                buf.drawLine(tx, 108 + b * 6, tx + 10 + b * 3, 100 + b * 3, treeCol)
            }
        }
        // Flying bats
        let bats = density == .low ? 4 : 7
        for b in 0..<bats {
            let bx = Int((t * 3.5 + Double(b) * 0.17).truncatingRemainder(dividingBy: 1.2) * Double(bw)) - 20
            let by = 24 + (b * 17) % 52 + Int(sin(t * 14.0 + Double(b)) * 5.0)
            let fl = Int(sin(t * 36.0 + Double(b) * 2.0) * 3.0)
            buf.drawLine(bx - 5, by - fl, bx, by, facade)
            buf.drawLine(bx, by, bx + 5, by - fl, facade)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 5. Plus! 95: Nature (Layered Alpine sunset, pine silhouettes, rippling mirror lake & gliding birds)
    private static func drawNature(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let hor = 108
        buf.fillVerticalGradient(y0: 0, y1: hor, top: (34, 86, 168), bottom: (238, 168, 104), dither: true, palette: pal)
        // Layered mountains with snow caps
        for x in 0..<bw {
            let nx = Double(x) / Double(bw)
            let hFar = 34.0 + sin(nx * 11.0) * 18.0 + cos(nx * 23.0) * 9.0
            let topFar = hor - Int(hFar)
            for y in topFar..<hor {
                let snow = (y - topFar) < 8 && hFar > 40
                buf.setPixel(x, y, snow ? RetroPixelBuffer.tint(244, 240, 232, palette: pal) : RetroPixelBuffer.tint(64, 84, 118, palette: pal))
            }
            let hNear = 18.0 + sin(nx * 17.0 + 1.4) * 11.0 + cos(nx * 31.0) * 5.0
            buf.fillRect(x, hor - Int(hNear), 1, Int(hNear), RetroPixelBuffer.tint(34, 68, 48, palette: pal))
        }
        // Rippling lake reflection
        buf.fillVerticalGradient(y0: hor, y1: bh, top: (146, 124, 108), bottom: (22, 48, 86), dither: true, palette: pal)
        for y in hor..<bh {
            if (y % 3) == 0 {
                let sh = Int(sin(t * 9.0 + Double(y) * 0.45) * 14.0)
                buf.fillRect(60 + sh, y, 200, 1, RetroPixelBuffer.tint(246, 204, 148, palette: pal))
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 6. Plus! 95: Inside Your Computer (Detailed 1995 green PCB motherboard, ceramic Pentium CPU, RAM SIMMs & glowing data packets)
    private static func drawInsidePC(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        let pcb = RetroPixelBuffer.tint(10, 62, 34, palette: pal)
        let trace = RetroPixelBuffer.tint(26, 128, 68, palette: pal)
        let copper = RetroPixelBuffer.tint(218, 178, 72, palette: pal)
        let chip = RetroPixelBuffer.tint(26, 28, 34, palette: pal)
        let silver = RetroPixelBuffer.tint(196, 204, 214, palette: pal)
        buf.clear(pcb)

        // Multi-bus copper PCB traces with 45-degree miters & solder vias
        let lanes = density == .low ? 12 : 18
        for i in 0..<lanes {
            let y = 10 + i * (bh - 20) / max(1, lanes - 1)
            let bendX = 64 + (i % 5) * 44
            buf.drawLine(0, y, bendX, y, trace)
            buf.drawLine(bendX, y, bendX + 12, y + (i % 2 == 0 ? 6 : -6), trace)
            buf.drawLine(bendX + 12, y + (i % 2 == 0 ? 6 : -6), bw, y + (i % 2 == 0 ? 6 : -6), trace)
            buf.fillCircle(bendX, y, 2, copper)

            // Glowing racing data packet along the trace
            let px = Int(((t * (3.6 + Double(i % 5) * 0.8) + Double(i) * 0.19).truncatingRemainder(dividingBy: 1.0)) * Double(bw))
            let py = px > bendX + 12 ? y + (i % 2 == 0 ? 6 : -6) : y
            buf.drawGlowDisk(px, py, radius: 5, r: 255, g: 224, b: 84, palette: pal)
            buf.fillRect(px - 4, py - 1, 8, 3, RetroPixelBuffer.tint(255, 250, 175, palette: pal))
        }

        // Left-side 72-pin RAM SIMM sticks
        for s in 0..<2 {
            let sx = 14 + s * 22
            buf.fillRect(sx, 24, 16, 132, RetroPixelBuffer.tint(18, 86, 46, palette: pal))
            buf.fillRect(sx + 1, 24, 14, 132, RetroPixelBuffer.tint(14, 72, 38, palette: pal))
            for ic in 0..<6 {
                buf.fillRect(sx + 3, 30 + ic * 20, 10, 14, chip)
                buf.fillRect(sx + 2, 32 + ic * 20, 1, 10, silver)
                buf.fillRect(sx + 13, 32 + ic * 20, 1, 10, silver)
            }
        }

        // Right-side ISA/PCI expansion slots & blinking status LEDs
        for slot in 0..<3 {
            let sy = 26 + slot * 46
            buf.fillRect(244, sy, 62, 26, chip)
            buf.fillRect(246, sy + 2, 58, 22, RetroPixelBuffer.tint(42, 46, 54, palette: pal))
            for pin in stride(from: 248, to: 300, by: 4) {
                buf.fillRect(pin, sy - 3, 2, 3, silver)
                buf.fillRect(pin, sy + 26, 2, 3, silver)
            }
            let ledOn = ((Int(t * 14.0) + slot) % 2) == 0
            if ledOn {
                buf.drawGlowDisk(252, sy + 13, radius: 5, r: slot == 0 ? 60 : 255, g: slot == 0 ? 255 : 190, b: 40, palette: pal)
            }
        }

        // Central ceramic Pentium-era CPU die with gold heatspreader & pin array
        let cx = 122, cy = 52, cw = 76
        buf.fillRect(cx - 4, cy - 4, cw + 8, cw + 8, RetroPixelBuffer.tint(42, 36, 46, palette: pal))
        buf.fillRect(cx, cy, cw, cw, chip)
        buf.fillRect(cx + 12, cy + 12, cw - 24, cw - 24, copper)
        buf.fillRect(cx + 15, cy + 15, cw - 30, cw - 30, RetroPixelBuffer.tint(188, 146, 52, palette: pal))
        buf.drawText5x7("P5-95", x: cx + 23, y: cy + 34, color: chip)
        for p in stride(from: 4, to: cw - 4, by: 5) {
            buf.fillRect(cx + p, cy - 7, 2, 4, copper)
            buf.fillRect(cx + p, cy + cw + 3, 2, 4, copper)
            buf.fillRect(cx - 7, cy + p, 4, 2, copper)
            buf.fillRect(cx + cw + 3, cy + p, 4, 2, copper)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 7. Plus! 95: Space (Hubble nebula clouds, Phong-shaded Saturn with back/front ring occlusion & comet)
    private static func drawSpace(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        // Deep nebula background
        for y in 0..<bh {
            let ny = Double(y) / Double(bh)
            let row = y * bw
            for x in 0..<bw {
                let nx = Double(x) / Double(bw)
                let neb = sin(nx * 5.0 + ny * 3.0) * cos(ny * 4.0 - nx * 4.0)
                buf.pixels[row + x] = RetroPixelBuffer.tint(
                    Int(8 + max(0, neb) * 52),
                    Int(6 + max(0, -neb) * 34),
                    Int(18 + abs(neb) * 68),
                    palette: pal
                )
            }
        }
        var rng = RetroRNG(seed: 0x59AC_E095)
        for i in 0..<(density == .low ? 80 : 150) {
            let sx = rng.nextInt(bw), sy = rng.nextInt(bh)
            let b = 120 + Int(135.0 * (0.5 + 0.5 * sin(t * 14.0 + Double(i))))
            buf.setPixel(sx, sy, RetroPixelBuffer.tint(b, b, 255, palette: pal))
        }
        let cx = 160 + Int(sin(t * 1.4) * 18.0), cy = 92 + Int(cos(t * 1.1) * 8.0)
        // Back half of Saturn rings
        for k in 0..<180 {
            let a = Double(k) * .pi / 180.0 + .pi // upper/back arc
            for ring in 0..<12 {
                let rr = 42.0 + Double(ring) * 2.0
                if ring == 6 { continue } // Cassini division
                let rx = cx + Int(cos(a) * rr * 1.35 - sin(a) * rr * 0.14)
                let ry = cy + Int(sin(a) * rr * 0.34 + cos(a) * rr * 0.16)
                buf.setPixel(rx, ry, RetroPixelBuffer.tint(216 - ring * 5, 186 - ring * 4, 132 - ring * 3, palette: pal))
            }
        }
        // Shaded banded Saturn sphere
        buf.fillShadedSphere(cx, cy, 32, r: 226, g: 184, b: 118, palette: pal)
        // Front half of Saturn rings
        for k in 0..<180 {
            let a = Double(k) * .pi / 180.0
            for ring in 0..<12 {
                let rr = 42.0 + Double(ring) * 2.0
                if ring == 6 { continue }
                let rx = cx + Int(cos(a) * rr * 1.35 - sin(a) * rr * 0.14)
                let ry = cy + Int(sin(a) * rr * 0.34 + cos(a) * rr * 0.16)
                buf.setPixel(rx, ry, RetroPixelBuffer.tint(238 - ring * 5, 206 - ring * 4, 148 - ring * 3, palette: pal))
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 8. Plus! 95: Underwater (Matched to real Plus! 95 capture: pure pitch-black sea, gliding spotted golden-brown stingrays & narrow white bubble columns!)
    private static func drawUnderwater(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.black)

        // Narrow rising columns of crisp white bubbles
        let cols = [70, 154, 248]
        let bRim = RetroPixelBuffer.tint(224, 244, 255, palette: pal)
        let bHi = RetroPixelBuffer.tint(255, 255, 255, palette: pal)
        for (c, colX) in cols.enumerated() {
            for b in 0..<8 {
                let p = (t * (1.5 + Double(c) * 0.25) + Double(b) / 8.0 + Double(c) * 0.17).truncatingRemainder(dividingBy: 1.0)
                let by = Int((1.0 - p) * Double(bh))
                let bx = colX + Int(sin(t * 12.0 + Double(b) * 1.7 + Double(c)) * 3.0)
                let r = (b % 3 == 0) ? 2 : 1
                buf.fillCircle(bx, by, r, bRim)
                buf.setPixel(bx - (r > 1 ? 1 : 0), by - (r > 1 ? 1 : 0), bHi)
            }
        }

        // Gliding spotted golden-brown stingrays flapping smoothly across pure black
        let count = density == .low ? 2 : (density == .high ? 4 : 3)
        let bodyCore = RetroPixelBuffer.tint(198, 156, 86, palette: pal)
        let bodyWing = RetroPixelBuffer.tint(156, 116, 60, palette: pal)
        let spotCol = RetroPixelBuffer.tint(238, 208, 140, palette: pal)
        let tailCol = RetroPixelBuffer.tint(138, 108, 62, palette: pal)
        let bellyCol = RetroPixelBuffer.tint(238, 224, 182, palette: pal)

        for i in 0..<count {
            let dir = (i % 2 == 0) ? 1 : -1
            let spd = 0.62 + Double(i) * 0.14
            let prog = (t * spd + Double(i) * 0.34).truncatingRemainder(dividingBy: 1.36) - 0.18
            let rx = Int((dir == 1 ? prog : 1.0 - prog) * Double(bw))
            let ry = Int(Double(bh) * (0.24 + Double(i) * 0.23) + sin(t * 6.0 + Double(i) * 2.1) * 8.0)
            let flap = sin(t * 16.0 + Double(i) * 2.4)

            // Long whip tail trailing behind
            for ts in 1...18 {
                let tx = rx - dir * (14 + ts * 2)
                let ty = ry + Int(sin(t * 20.0 + Double(ts) * 0.45 + Double(i)) * 2.0)
                buf.fillRect(tx, ty, 2, 1, tailCol)
            }
            // Flapping diamond body + golden dorsal spots
            for dx in -16...16 {
                let frac = 1.0 - Double(abs(dx)) / 17.0
                let halfH = max(1, Int(frac * (11.0 + flap * 4.5)))
                let x0 = rx + dir * dx
                let yOff = Int(flap * (1.0 - frac) * 5.0)
                buf.fillRect(x0, ry + yOff - halfH, 1, halfH * 2, abs(dx) < 6 ? bodyCore : bodyWing)
                if abs(dx) % 3 == 1 && halfH > 4 {
                    buf.setPixel(x0, ry + yOff - halfH / 2, spotCol)
                    buf.setPixel(x0, ry + yOff + halfH / 3, spotCol)
                }
            }
            buf.fillRect(rx - 7, ry + 2, 14, 1, bellyCol)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 9. Plus! 95: Dangerous Creatures (African savannah sunset, acacia tree silhouette & glowing predator eyes)
    private static func drawDangerous(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: 126, top: (118, 22, 18), bottom: (248, 148, 36), dither: true, palette: pal)
        buf.drawGlowDisk(160, 114, radius: 36, r: 255, g: 196, b: 64, palette: pal)
        buf.fillCircle(160, 114, 20, RetroPixelBuffer.tint(255, 232, 118, palette: pal))
        let sil = RetroPixelBuffer.tint(16, 10, 10, palette: pal)
        buf.fillRect(0, 126, bw, 54, sil)
        // Acacia tree silhouette
        buf.fillRect(74, 86, 4, 42, sil)
        buf.drawLine(76, 98, 52, 82, sil); buf.drawLine(76, 96, 104, 80, sil)
        buf.fillEllipse(76, 78, 38, 7, sil)
        buf.fillEllipse(54, 82, 20, 5, sil)
        buf.fillEllipse(100, 80, 22, 5, sil)
        // Glowing predator eyes in the tall dark grass
        var rng = RetroRNG(seed: 0xDA46_E905)
        for i in 0..<(density == .low ? 4 : 7) {
            let ex = 30 + rng.nextInt(260), ey = 136 + rng.nextInt(32)
            if sin(t * 7.0 + Double(i) * 2.1) > -0.82 {
                buf.fillRect(ex - 4, ey, 3, 2, RetroPixelBuffer.tint(255, 226, 62, palette: pal))
                buf.fillRect(ex + 2, ey, 3, 2, RetroPixelBuffer.tint(255, 226, 62, palette: pal))
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 10. Plus! 95: The 60's USA (Psychedelic tie-dye lava lamp swirls)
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
                buf.pixels[row + x] = RetroPixelBuffer.hsv(v * 0.25 + time * 0.08, 0.94, 0.94, palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: true)
    }

    // 11. Plus! 95: Jungle (Emerald rainforest canopy, misty light & glowing fireflies)
    private static func drawJungle(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.fillVerticalGradient(y0: 0, y1: bh, top: (6, 36, 18), bottom: (4, 18, 10), dither: true, palette: pal)
        // Layered dark green tropical foliage silhouettes
        for i in 0..<10 {
            let bx = i * 36
            let sway = Int(sin(t * 4.5 + Double(i)) * 6.0)
            buf.fillEllipse(bx + sway, 174, 24, 34, RetroPixelBuffer.tint(16, 74, 32, palette: pal))
            buf.fillEllipse(bx - sway, 8, 28, 22, RetroPixelBuffer.tint(12, 58, 26, palette: pal))
        }
        var rng = RetroRNG(seed: 0x1046_1E95)
        for i in 0..<(density == .low ? 24 : 44) {
            let fx = 16 + rng.nextInt(288) + Int(sin(t * 5.5 + Double(i) * 1.7) * 10.0)
            let fy = 16 + rng.nextInt(148) + Int(cos(t * 4.8 + Double(i) * 2.1) * 8.0)
            let glow = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 16.0 + Double(i) * 3.1))
            buf.drawGlowDisk(fx, fy, radius: 5, r: Int(210 * glow), g: Int(255 * glow), b: Int(80 * glow), palette: pal)
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 12. Plus! 95: Travel (Phong-shaded rotating 3D Earth sphere with procedural continents & cloud wisps)
    private static func drawTravel(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let bw = 320, bh = 180
        let buf = RetroBufferPool.acquire(width: bw, height: bh)
        buf.clear(RetroPixelBuffer.black)
        var rng = RetroRNG(seed: 0x78A7_E195)
        for _ in 0..<60 { buf.setPixel(rng.nextInt(bw), rng.nextInt(bh), RetroPixelBuffer.tint(180, 190, 220, palette: pal)) }

        let cx = 160.0, cy = 90.0, rad = 64.0
        let rot = t * 4.0
        for y in Int(cy - rad)...Int(cy + rad) {
            let dy = (Double(y) - cy) / rad
            let row = y * bw
            for x in Int(cx - rad)...Int(cx + rad) {
                let dx = (Double(x) - cx) / rad
                let d2 = dx * dx + dy * dy
                guard d2 <= 1.0 else { continue }
                let dz = sqrt(1.0 - d2)
                let lon = atan2(dx, dz) + rot
                let lat = asin(dy)
                let land = sin(lon * 2.2) * cos(lat * 2.6) + sin(lon * 5.1 + lat * 3.4) * 0.45
                let diff = max(0.14, -dx * 0.45 - dy * 0.32 + dz * 0.82)
                let rim = pow(1.0 - dz, 3.0) * 0.45
                let r: Int, g: Int, b: Int
                if abs(lat) > 1.25 {
                    r = Int(238 * diff); g = Int(244 * diff); b = Int(252 * diff)
                } else if land > 0.16 {
                    r = Int(58 * diff + 18 * rim); g = Int(162 * diff + 40 * rim); b = Int(66 * diff + 90 * rim)
                } else {
                    r = Int(22 * diff + 45 * rim); g = Int(94 * diff + 120 * rim); b = Int(204 * diff + 180 * rim)
                }
                buf.pixels[row + x] = RetroPixelBuffer.tint(min(255, r), min(255, g), min(255, b), palette: pal)
            }
        }
        buf.blit(into: &ctx, size: size, smooth: false)
    }

    // 13–17. Win98 Flag, Falling Leaves, Geometry, Organic Art, Science Fiction
    private static func drawWin98Flag(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5
        let count = density == .low ? 28 : (density == .normal ? 46 : 68)
        var rng = RetroRNG(seed: 0x1998_F1A6)
        let panes: [Int] = [1, 2, 5, 3]
        for i in 0..<count {
            let ox = rng.nextUnit() * 2.0 - 1.0
            let oy = rng.nextUnit() * 2.0 - 1.0
            let z0 = rng.nextUnit()
            let travel = (z0 + t * 1.4).truncatingRemainder(dividingBy: 1.0)
            let z = max(0.06, 1.0 - travel)
            let sx = cx + CGFloat(ox / z) * w * 0.42
            let sy = cy + CGFloat(oy / z) * h * 0.42
            let sz = CGFloat(16.0 / z) * (min(w, h) / 720.0)
            guard sx > -sz && sx < w + sz && sy > -sz && sy < h + sz else { continue }
            let alpha = min(1.0, (1.0 - z) * 2.4)
            let wave = CGFloat(sin(t * 14.0 + Double(i))) * sz * 0.14
            let gap = max(1.0, sz * 0.12)
            let cell = sz * 0.44
            // Trailing pixel squares on left like authentic Flying Windows
            for tr in 1...3 {
                let ts = max(1.5, cell * 0.32)
                ctx.fill(Path(CGRect(x: sx - sz * 0.5 - CGFloat(tr) * ts * 1.5, y: sy - ts * 0.5 + wave * 0.5, width: ts, height: ts)),
                         with: .color(pal.shaded(index: panes[tr % 4], intensity: 0.75).opacity(alpha * (1.0 - Double(tr) * 0.25))))
            }
            for pIdx in 0..<4 {
                let col = pIdx % 2, row = pIdx / 2
                let px = sx + CGFloat(col) * (cell + gap) - sz * 0.5
                let py = sy + CGFloat(row) * (cell + gap) - sz * 0.5 + (col == 1 ? wave : -wave)
                ctx.fill(Path(CGRect(x: px, y: py, width: cell, height: cell)),
                         with: .color(pal.shaded(index: panes[pIdx], intensity: 0.98).opacity(alpha)))
            }
        }
    }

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
            let r = CGFloat(12 + rng.nextUnit() * 14) * (min(w, h) / 720.0)
            let rot = t * 9.0 + Double(i) * 1.7
            let cIdx = [1, 3, 1, 2][i % 4]
            var leaf = Path()
            for k in 0..<8 {
                let a = rot + Double(k) * (.pi / 4.0)
                let rad = (k % 2 == 0) ? r : r * 0.42
                let pt = CGPoint(x: lx + CGFloat(cos(a)) * rad, y: ly + CGFloat(sin(a)) * rad)
                if k == 0 { leaf.move(to: pt) } else { leaf.addLine(to: pt) }
            }
            leaf.closeSubpath()
            ctx.fill(leaf, with: .color(pal.shaded(index: cIdx, intensity: 0.92)))
        }
    }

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
            ctx.stroke(p, with: .color(pal.shaded(index: l % 6, intensity: 0.92)), lineWidth: 2.2)
        }
    }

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
            ctx.stroke(hex, with: .color(pal.shaded(index: i % 2 == 0 ? 0 : 4, intensity: max(0.2, 1.0 - z / Double(rings)))), lineWidth: 2.2)
        }
        let rr = min(w, h) * 0.10
        ctx.stroke(Path(ellipseIn: CGRect(x: cx - rr, y: cy - rr, width: rr * 2, height: rr * 2)), with: .color(pal.accent), lineWidth: 1.8)
    }
}
