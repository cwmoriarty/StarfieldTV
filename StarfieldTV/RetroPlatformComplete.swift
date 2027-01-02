import CoreGraphics
import SwiftUI

/// Native CoreGraphics + SwiftUI renderers for the 19 non-OpenGL official platform screensavers
/// completing full platform coverage across Windows 3.1/95, Microsoft Plus! 95, Windows 98 / Plus! 98,
/// Mac OS X 10.4-10.5, and After Dark 2.0-3.0.
enum RetroPlatformComplete {
    private struct FlyWinSeed {
        let x: Double
        let y: Double
        let z0: Double
        let ci: Int
    }

    private static let flyWinSeeds: [FlyWinSeed] = {
        var rng = RetroRNG(seed: 0x55F1_7914_1995)
        var out: [FlyWinSeed] = []
        for i in 0..<64 {
            let x = (rng.nextUnit() * 2.0 - 1.0) * 0.85
            let y = (rng.nextUnit() * 2.0 - 1.0) * 0.85
            if hypot(x, y) < 0.12 { continue }
            out.append(FlyWinSeed(x: x, y: y, z0: rng.nextUnit(), ci: i % 6))
        }
        return out.sorted { $0.z0 < $1.z0 }
    }()

    @inline(__always)
    private static func tri(_ v: Double) -> Double {
        let m = (v.truncatingRemainder(dividingBy: 2.0) + 2.0).truncatingRemainder(dividingBy: 2.0)
        return m <= 1.0 ? m : 2.0 - m
    }

    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette,
        hiDef: Bool,
        clockText: String
    ) {
        let t = elapsed * 4.2
        switch mode {
        case .win95FlyingWindows:
            drawFlyingWindows(&context, size, t, density, palette, hiDef)
        case .plus95Sports:
            drawPlus95Sports(&context, size, t, palette)
        case .win98Channels:
            drawWin98Channels(&context, size, t, palette)
        case .plus98Architecture:
            drawPlus98Architecture(&context, size, t, palette)
        case .plus98Baseball:
            drawPlus98Baseball(&context, size, t, palette)
        case .plus98Cityscape:
            drawPlus98Cityscape(&context, size, t, palette)
        case .plus98Jazz:
            drawPlus98Jazz(&context, size, t, palette)
        case .plus98RockNRoll:
            drawPlus98RockNRoll(&context, size, t, palette)
        case .plus98WorldTraveler:
            drawPlus98WorldTraveler(&context, size, t, palette)
        case .osxMosaic:
            drawOsxMosaic(&context, size, t, palette)
        case .osxShiftingTiles:
            drawOsxShiftingTiles(&context, size, t, palette)
        case .osxMessage:
            drawOsxMessage(&context, size, t, palette, clockText)
        case .osxReflections:
            drawOsxReflections(&context, size, t, palette)
        case .adGlobe:
            drawAdGlobe(&context, size, t, palette)
        case .adWorms:
            drawAdWorms(&context, size, t, density, palette)
        case .adSatori:
            drawAdSatori(&context, size, t, palette)
        case .adNocturnes:
            drawAdNocturnes(&context, size, t, palette)
        case .adHallOfMirrors:
            drawAdHallOfMirrors(&context, size, t, palette)
        case .adRay:
            drawAdRay(&context, size, t, palette)
        default:
            break
        }
    }

    // Authentic 16x14 Wingdings 0xFF Windows 3.1/95 Flag bitmap silhouette + 15 non-black VGA EGA colors
    private static let winFlagRows: [String] = [
        "..........#####.",
        "......##########",
        "....####.###.###",
        "..#.####.###.###",
        "....####.###.###",
        "..#..###.###.###",
        "#....###########",
        "..#.####.###.###",
        "....####.###.###",
        "#.#.####.###.###",
        "....###..###.###",
        "..#......#######",
        ".........#####..",
        "................"
    ]
    private static let vga15Cols: [(Int, Int, Int)] = [
        (128, 0, 0), (0, 128, 0), (128, 128, 0), (0, 0, 128), (128, 0, 128), (0, 128, 128), (192, 192, 192),
        (128, 128, 128), (255, 0, 0), (0, 255, 0), (255, 255, 0), (0, 0, 255), (255, 0, 255), (0, 255, 255), (255, 255, 255)
    ]

    // MARK: - 1. Windows 3.1 / 95: Flying Windows (ssflywin.scr)

    private static func drawFlyingWindows(
        _ context: inout GraphicsContext,
        _ size: CGSize,
        _ t: Double,
        _ density: StarDensity,
        _ palette: DisplayPalette,
        _ hiDef: Bool
    ) {
        let w = size.width, h = size.height
        let cx = w * 0.5, cy = h * 0.5, sx = w * 0.52, sy = h * 0.52
        let prog = (t * 0.42).truncatingRemainder(dividingBy: 1.0)
        let count = switch density {
        case .low: 26
        case .normal: 40
        case .high: 56
        }

        let items: [(FlyWinSeed, Double, Int)] = flyWinSeeds.prefix(count).enumerated().map { idx, st in
            let travel = (st.z0 + prog).truncatingRemainder(dividingBy: 1.0)
            return (st, max(0.05, 1.0 - travel), idx)
        }.sorted { $0.1 > $1.1 }

        context.withCGContext { cg in
            cg.setFillColor(RetroHDMath.cgRGB255(0, 0, 0))
            cg.fill(CGRect(origin: .zero, size: size))
            cg.setShouldAntialias(hiDef)

            for (st, z, idx) in items {
                let p = 1.0 / z
                let px = cx + st.x * sx * p
                let py = cy + st.y * sy * p
                let sz = max(5.0, (w * 0.025) * p)
                if px + sz < 0 || px - sz > w || py + sz < 0 || py - sz > h { continue }

                cg.saveGState()
                cg.setAlpha(z > 0.88 ? 0.45 : 1.0)
                cg.translateBy(x: px, y: py)

                if !hiDef {
                    let cell = max(1.0, sz / 14.0)
                    let ox = -cell * 8.0, oy = -cell * 7.0
                    let c = vga15Cols[idx % vga15Cols.count]
                    cg.setFillColor(RetroHDMath.cgRGB255(c.0, c.1, c.2))
                    for (r, row) in winFlagRows.enumerated() {
                        for (col, ch) in row.enumerated() where ch == "#" {
                            cg.fill(CGRect(
                                x: round(ox + CGFloat(col) * cell),
                                y: round(oy + CGFloat(r) * cell),
                                width: ceil(cell),
                                height: ceil(cell)
                            ))
                        }
                    }
                } else {
                    let s = sz * 0.46
                    cg.setFillColor(RetroHDMath.cgRGB255(18, 21, 28))
                    cg.fill(CGRect(x: -s * 0.65, y: -s * 0.96, width: s * 1.72, height: s * 1.88))
                    let panes: [(CGFloat, CGFloat, CGColor, CGColor, CGFloat)] = [
                        (-s * 0.56, -s * 0.86, RetroHDMath.cgRGB255(245, 68, 48), RetroHDMath.cgRGB255(158, 22, 16), s * 0.08),
                        (s * 0.24, -s * 0.94, RetroHDMath.cgRGB255(58, 210, 74), RetroHDMath.cgRGB255(22, 108, 34), -s * 0.07),
                        (-s * 0.56, s * 0.04, RetroHDMath.cgRGB255(40, 132, 248), RetroHDMath.cgRGB255(14, 62, 150), s * 0.08),
                        (s * 0.24, -s * 0.04, RetroHDMath.cgRGB255(255, 208, 40), RetroHDMath.cgRGB255(168, 112, 8), -s * 0.07)
                    ]
                    let pw = s * 0.74, ph = s * 0.78
                    for (x0, y0, c0, c1, arch) in panes {
                        let path = CGMutablePath()
                        path.move(to: CGPoint(x: x0, y: y0 + arch))
                        path.addQuadCurve(to: CGPoint(x: x0 + pw, y: y0 + arch * 0.4), control: CGPoint(x: x0 + pw * 0.5, y: y0 - arch))
                        path.addLine(to: CGPoint(x: x0 + pw, y: y0 + ph + arch * 0.4))
                        path.addQuadCurve(to: CGPoint(x: x0, y: y0 + ph + arch), control: CGPoint(x: x0 + pw * 0.5, y: y0 + ph - arch))
                        path.closeSubpath()
                        if let g = RetroHDMath.makeLinearGradient([(0, c0), (1, c1)]) {
                            cg.saveGState()
                            cg.addPath(path); cg.clip()
                            cg.drawLinearGradient(g, start: CGPoint(x: x0, y: y0), end: CGPoint(x: x0 + pw, y: y0 + ph), options: [])
                            cg.restoreGState()
                        }
                    }
                    let trail: [(CGFloat, CGFloat, CGFloat, CGColor)] = [
                        (-0.95, -0.62, 0.22, RetroHDMath.cgRGB255(245, 68, 48)),
                        (-0.95, -0.22, 0.22, RetroHDMath.cgRGB255(245, 68, 48)),
                        (-0.95, 0.18, 0.22, RetroHDMath.cgRGB255(40, 132, 248)),
                        (-0.95, 0.56, 0.22, RetroHDMath.cgRGB255(40, 132, 248)),
                        (-1.26, -0.44, 0.18, RetroHDMath.cgRGB255(255, 120, 84)),
                        (-1.26, 0.36, 0.18, RetroHDMath.cgRGB255(90, 164, 255)),
                        (-1.54, -0.04, 0.14, RetroHDMath.cgRGB255(208, 216, 228))
                    ]
                    for (tx, ty, ts, tc) in trail {
                        cg.setFillColor(tc)
                        cg.fill(CGRect(x: tx * s, y: ty * s, width: ts * s, height: ts * s))
                    }
                }
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 2. Microsoft Plus! 95: Sports

    private static func drawPlus95Sports(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 1.4, w = size.width, h = size.height, u = min(w, h)
        context.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([
                (0, RetroHDMath.cgRGB255(11, 26, 52)),
                (0.45, RetroHDMath.cgRGB255(18, 42, 78)),
                (0.55, RetroHDMath.cgRGB255(31, 110, 44)),
                (1, RetroHDMath.cgRGB255(16, 66, 24))
            ]) {
                cg.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            cg.saveGState()
            cg.setBlendMode(.screen)
            for lx in [w * 0.14, w * 0.86] {
                if let g = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGBA(1, 0.98, 0.85, 0.60)), (1, RetroHDMath.cgRGBA(1, 0.94, 0.70, 0))]) {
                    cg.drawRadialGradient(g, startCenter: CGPoint(x: lx, y: h * 0.10), startRadius: 2, endCenter: CGPoint(x: lx, y: h * 0.30), endRadius: u * 0.62, options: [.drawsBeforeStartLocation])
                }
            }
            cg.restoreGState()

            cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.28))
            cg.setLineWidth(max(1.5, u * 0.004))
            for y in 0..<6 {
                let yy = h * (0.56 + CGFloat(y) * 0.09)
                cg.move(to: CGPoint(x: 0, y: yy)); cg.addLine(to: CGPoint(x: w, y: yy))
            }
            cg.strokePath()

            let balls: [(Double, Double, Double, CGColor, CGColor, Int, Double)] = [
                (0.22, 0.32, 0.075, RetroHDMath.cgRGB255(255, 140, 36), RetroHDMath.cgRGB255(150, 52, 8), 0, 0.1),
                (0.56, 0.42, 0.056, RetroHDMath.cgRGB255(255, 255, 255), RetroHDMath.cgRGB255(184, 180, 168), 1, 1.7),
                (0.78, 0.28, 0.068, RetroHDMath.cgRGB255(168, 82, 30), RetroHDMath.cgRGB255(74, 30, 8), 2, 3.2)
            ]
            for (x0, sp, rf, c0, c1, kind, ph) in balls {
                let bx = (0.12 + tri(x0 + t * sp) * 0.76) * w
                let bounce = abs(sin(t * 2.6 + ph))
                let by = h * (0.86 - bounce * 0.48)
                let rad = u * rf
                cg.setFillColor(RetroHDMath.cgRGBA(0, 0, 0, 0.32))
                cg.fillEllipse(in: CGRect(x: bx - rad * (0.9 - bounce * 0.35), y: h * 0.90 - rad * 0.22, width: rad * 2 * (0.9 - bounce * 0.35), height: rad * 0.44))

                cg.saveGState()
                cg.translateBy(x: bx, y: by)
                cg.rotate(by: t * (kind == 1 ? 4.2 : 2.1) + ph)
                let shapeRect = kind == 2
                    ? CGRect(x: -rad * 1.25, y: -rad * 0.74, width: rad * 2.5, height: rad * 1.48)
                    : CGRect(x: -rad, y: -rad, width: rad * 2, height: rad * 2)
                cg.addEllipse(in: shapeRect)
                cg.clip()
                if let g = RetroHDMath.makeLinearGradient([(0, c0), (1, c1)]) {
                    cg.drawRadialGradient(g, startCenter: CGPoint(x: -rad * 0.3, y: -rad * 0.3), startRadius: rad * 0.08, endCenter: .zero, endRadius: rad * 1.25, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }
                cg.setStrokeColor(kind == 1 ? RetroHDMath.cgRGB255(204, 34, 34) : kind == 2 ? RetroHDMath.cgRGB255(244, 244, 236) : RetroHDMath.cgRGB255(36, 20, 10))
                cg.setLineWidth(max(1.5, rad * 0.08))
                if kind == 0 {
                    cg.move(to: CGPoint(x: -rad, y: 0)); cg.addLine(to: CGPoint(x: rad, y: 0))
                    cg.move(to: CGPoint(x: 0, y: -rad)); cg.addLine(to: CGPoint(x: 0, y: rad))
                } else if kind == 1 {
                    cg.addArc(center: CGPoint(x: -rad * 0.65, y: 0), radius: rad * 0.6, startAngle: -0.9, endAngle: 0.9, clockwise: false)
                    cg.strokePath()
                    cg.addArc(center: CGPoint(x: rad * 0.65, y: 0), radius: rad * 0.6, startAngle: .pi - 0.9, endAngle: .pi + 0.9, clockwise: false)
                } else {
                    cg.move(to: CGPoint(x: -rad * 0.55, y: 0)); cg.addLine(to: CGPoint(x: rad * 0.55, y: 0))
                    for l in -2...2 {
                        let lx = CGFloat(l) * rad * 0.2
                        cg.move(to: CGPoint(x: lx, y: -rad * 0.18)); cg.addLine(to: CGPoint(x: lx, y: rad * 0.18))
                    }
                }
                cg.strokePath()
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 3. Windows 98: Channel Screen Saver

    private static func drawWin98Channels(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.9, w = size.width, h = size.height, u = min(w, h)
        let channels: [(String, CGColor)] = [
            ("ACTIVE CHANNEL", RetroHDMath.cgRGB255(30, 102, 204)),
            ("NEWSWIRE 98", RetroHDMath.cgRGB255(200, 50, 40)),
            ("SPORTS DESK", RetroHDMath.cgRGB255(36, 140, 60)),
            ("FINANCE LIVE", RetroHDMath.cgRGB255(184, 132, 24)),
            ("WEATHER MAP", RetroHDMath.cgRGB255(24, 140, 164)),
            ("ENTERTAINMENT", RetroHDMath.cgRGB255(140, 50, 164))
        ]
        var centers: [(CGPoint, String)] = []
        context.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([
                (0, RetroHDMath.cgRGB255(4, 20, 50)),
                (0.55, RetroHDMath.cgRGB255(11, 46, 102)),
                (1, RetroHDMath.cgRGB255(3, 12, 34))
            ]) {
                cg.drawLinearGradient(bg, start: .zero, end: CGPoint(x: w, y: h), options: [])
            }
            let activeIdx = Int(floor(t * 0.55)) % channels.count
            for (i, chItem) in channels.enumerated() {
                let col = i % 3, row = i / 3
                let cw = w * 0.26, ch = h * 0.28
                let cx = w * (0.18 + CGFloat(col) * 0.32) + sin(t * 0.8 + Double(i)) * w * 0.025
                let cy = h * (0.30 + CGFloat(row) * 0.40) + cos(t * 0.7 + Double(i) * 1.4) * h * 0.025
                let rect = CGRect(x: cx - cw * 0.5, y: cy - ch * 0.5, width: cw, height: ch)
                cg.setFillColor(RetroHDMath.cgRGBA(0, 0, 0, 0.45))
                cg.fill(rect.offsetBy(dx: 6, dy: 6))
                cg.setFillColor(chItem.1)
                cg.fill(rect)
                cg.setFillColor(RetroHDMath.cgRGBA(1, 1, 1, 0.16))
                cg.fill(CGRect(x: rect.minX, y: rect.minY, width: cw, height: ch * 0.32))
                cg.setStrokeColor(i == activeIdx ? RetroHDMath.cgRGB255(255, 242, 120) : RetroHDMath.cgRGBA(1, 1, 1, 0.45))
                cg.setLineWidth(i == activeIdx ? 3 : 1.5)
                cg.stroke(rect)
                centers.append((CGPoint(x: cx, y: cy + ch * 0.06), chItem.0))
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
        let fSize = max(10, u * 0.028)
        for (pt, title) in centers {
            context.draw(
                Text(title).font(.system(size: fSize, weight: .bold)).foregroundColor(palette == .ega ? .white : palette.primaryText),
                at: pt, anchor: .center
            )
        }
    }

    // MARK: - 4. Microsoft Plus! 98: Architecture

    private static func drawPlus98Architecture(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.75, w = size.width, h = size.height, u = min(w, h)
        context.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGB255(11, 40, 84)), (1, RetroHDMath.cgRGB255(7, 27, 60))]) {
                cg.drawLinearGradient(bg, start: .zero, end: CGPoint(x: w, y: h), options: [])
            }
            let step = max(20, u * 0.055)
            cg.setStrokeColor(RetroHDMath.cgRGBA(0.53, 0.78, 1.0, 0.15))
            cg.setLineWidth(1)
            var gx: CGFloat = 0
            while gx < w { cg.move(to: CGPoint(x: gx, y: 0)); cg.addLine(to: CGPoint(x: gx, y: h)); gx += step }
            var gy: CGFloat = 0
            while gy < h { cg.move(to: CGPoint(x: 0, y: gy)); cg.addLine(to: CGPoint(x: w, y: gy)); gy += step }
            cg.strokePath()

            let cx = w * 0.5, baseY = h * 0.80, topY = h * 0.34, tw = u * 0.76
            cg.setStrokeColor(RetroHDMath.cgRGBA(0.91, 0.96, 1.0, 0.84))
            cg.setLineWidth(max(1.4, u * 0.003))
            cg.stroke(CGRect(x: cx - tw * 0.54, y: baseY, width: tw * 1.08, height: u * 0.045))
            cg.stroke(CGRect(x: cx - tw * 0.48, y: topY - u * 0.05, width: tw * 0.96, height: u * 0.05))
            cg.move(to: CGPoint(x: cx - tw * 0.54, y: topY - u * 0.05))
            cg.addLine(to: CGPoint(x: cx, y: topY - u * 0.22))
            cg.addLine(to: CGPoint(x: cx + tw * 0.54, y: topY - u * 0.05))
            cg.closePath(); cg.strokePath()

            for i in 0..<6 {
                let colX = cx - tw * 0.40 + (CGFloat(i) / 5.0) * tw * 0.80
                let cw = u * 0.046
                cg.stroke(CGRect(x: colX - cw * 0.5, y: topY, width: cw, height: baseY - topY))
                cg.move(to: CGPoint(x: colX, y: topY)); cg.addLine(to: CGPoint(x: colX, y: baseY)); cg.strokePath()
            }

            cg.setStrokeColor(RetroHDMath.cgRGBA(1.0, 0.84, 0.38, 0.76))
            cg.setLineWidth(max(1.4, u * 0.0028))
            cg.setLineDash(phase: 0, lengths: [7, 5])
            let sweep = (t * 0.45).truncatingRemainder(dividingBy: 1.0) * .pi
            cg.addArc(center: CGPoint(x: cx, y: baseY), radius: u * 0.46, startAngle: .pi, endAngle: .pi + sweep, clockwise: false)
            cg.strokePath()
            cg.addArc(center: CGPoint(x: cx, y: topY + (baseY - topY) * 0.5), radius: u * (0.20 + 0.04 * sin(t)), startAngle: 0, endAngle: .pi * 2, clockwise: false)
            cg.strokePath()
            cg.setLineDash(phase: 0, lengths: [])
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 5. Microsoft Plus! 98: Baseball

    private static func drawPlus98Baseball(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 1.25, w = size.width, h = size.height, u = min(w, h)
        let sw = w * 0.44, sh = h * 0.17, sx = w * 0.28, sy = h * 0.44
        context.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGB255(18, 43, 94)), (1, RetroHDMath.cgRGB255(56, 104, 158))]) {
                cg.saveGState(); cg.clip(to: CGRect(x: 0, y: 0, width: w, height: h * 0.58))
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: h * 0.58), options: []); cg.restoreGState()
            }
            cg.setFillColor(RetroHDMath.cgRGB255(22, 77, 44))
            cg.fill(CGRect(x: 0, y: h * 0.42, width: w, height: h * 0.22))
            if let turf = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGB255(56, 146, 52)), (1, RetroHDMath.cgRGB255(30, 96, 30))]) {
                cg.saveGState(); cg.clip(to: CGRect(x: 0, y: h * 0.62, width: w, height: h * 0.38))
                cg.drawLinearGradient(turf, start: CGPoint(x: 0, y: h * 0.62), end: CGPoint(x: 0, y: h), options: []); cg.restoreGState()
            }
            cg.setFillColor(RetroHDMath.cgRGB255(184, 122, 68))
            cg.move(to: CGPoint(x: w * 0.5, y: h * 0.66)); cg.addLine(to: CGPoint(x: w * 0.74, y: h * 0.84))
            cg.addLine(to: CGPoint(x: w * 0.5, y: h * 0.98)); cg.addLine(to: CGPoint(x: w * 0.26, y: h * 0.84))
            cg.closePath(); cg.fillPath()

            let sb = CGRect(x: sx, y: sy, width: sw, height: sh)
            cg.setFillColor(RetroHDMath.cgRGB255(14, 38, 24)); cg.fill(sb)
            cg.setStrokeColor(RetroHDMath.cgRGB255(232, 228, 200)); cg.setLineWidth(2); cg.stroke(sb)

            for i in 0..<3 {
                let f = (t * 0.36 + Double(i) * 0.33).truncatingRemainder(dividingBy: 1.0)
                let bx = w * (0.08 + f * 0.84)
                let by = h * (0.76 - sin(f * .pi) * 0.54)
                let rad = u * (0.022 + sin(f * .pi) * 0.032)
                cg.saveGState()
                cg.translateBy(x: bx, y: by); cg.rotate(by: t * 7.5 + Double(i))
                cg.addEllipse(in: CGRect(x: -rad, y: -rad, width: rad * 2, height: rad * 2)); cg.clip()
                if let g = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGB255(255, 255, 255)), (1, RetroHDMath.cgRGB255(184, 180, 170))]) {
                    cg.drawRadialGradient(g, startCenter: CGPoint(x: -rad * 0.3, y: -rad * 0.3), startRadius: 1, endCenter: .zero, endRadius: rad, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }
                cg.setStrokeColor(RetroHDMath.cgRGB255(204, 36, 36)); cg.setLineWidth(max(1.2, rad * 0.1))
                cg.addArc(center: CGPoint(x: -rad * 0.62, y: 0), radius: rad * 0.58, startAngle: -0.85, endAngle: 0.85, clockwise: false); cg.strokePath()
                cg.addArc(center: CGPoint(x: rad * 0.62, y: 0), radius: rad * 0.58, startAngle: .pi - 0.85, endAngle: .pi + 0.85, clockwise: false); cg.strokePath()
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
        context.draw(
            Text("BALLPARK 98   HOME 4  VIS 3")
                .font(.system(size: max(10, u * 0.032), weight: .bold, design: .monospaced))
                .foregroundColor(palette == .ega ? Color(red: 1.0, green: 0.90, blue: 0.41) : palette.accent),
            at: CGPoint(x: sx + sw * 0.5, y: sy + sh * 0.5),
            anchor: .center
        )
    }

    // MARK: - 6. Microsoft Plus! 98: Cityscape

    private static func drawPlus98Cityscape(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.9, w = size.width, h = size.height, u = min(w, h)
        context.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([
                (0, RetroHDMath.cgRGB255(11, 12, 40)),
                (0.52, RetroHDMath.cgRGB255(44, 30, 82)),
                (0.84, RetroHDMath.cgRGB255(138, 60, 72)),
                (1, RetroHDMath.cgRGB255(18, 12, 24))
            ]) {
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            cg.saveGState(); cg.setBlendMode(.screen)
            for i in 0..<4 {
                let ox = w * (0.18 + CGFloat(i) * 0.22)
                let ang = -Double.pi * 0.5 + sin(t * (0.7 + Double(i) * 0.2) + Double(i) * 1.4) * 0.45
                let ex = ox + cos(ang) * h, ey = h * 0.8 + sin(ang) * h
                cg.saveGState()
                cg.move(to: CGPoint(x: ox, y: h * 0.85))
                cg.addLine(to: CGPoint(x: ox + cos(ang - 0.06) * h * 1.1, y: h * 0.85 + sin(ang - 0.06) * h * 1.1))
                cg.addLine(to: CGPoint(x: ox + cos(ang + 0.06) * h * 1.1, y: h * 0.85 + sin(ang + 0.06) * h * 1.1))
                cg.closePath(); cg.clip()
                if let g = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGBA(1.0, 0.89, 0.59, 0.34)), (1, RetroHDMath.cgRGBA(1.0, 0.89, 0.59, 0))]) {
                    cg.drawLinearGradient(g, start: CGPoint(x: ox, y: h * 0.8), end: CGPoint(x: ex, y: ey), options: [])
                }
                cg.restoreGState()
            }
            cg.restoreGState()

            var rng = RetroRNG(seed: 0x98C1_7701)
            let bCount = 15, bw = w / CGFloat(bCount)
            for i in 0..<bCount {
                let bh = h * (0.28 + rng.nextUnit() * 0.46), x0 = CGFloat(i) * bw, y0 = h - bh
                cg.setFillColor(i % 2 == 1 ? RetroHDMath.cgRGB255(22, 20, 40) : RetroHDMath.cgRGB255(29, 26, 52))
                cg.fill(CGRect(x: x0 + 1, y: y0, width: bw - 2, height: bh))
                cg.fill(CGRect(x: x0 + bw * 0.2, y: y0 - bh * 0.10, width: bw * 0.6, height: bh * 0.10))
                cg.fill(CGRect(x: x0 + bw * 0.46, y: y0 - bh * 0.18, width: bw * 0.08, height: bh * 0.08))
                let stepY = max(8, u * 0.022), stepX = max(6, u * 0.017)
                var wy = y0 + stepY * 0.6
                while wy < h - stepY {
                    var wx = x0 + stepX * 0.5
                    while wx < x0 + bw - stepX {
                        if rng.nextUnit() > 0.42 {
                            cg.setFillColor(rng.nextUnit() > 0.2 ? RetroHDMath.cgRGBA(1.0, 0.88, 0.51, 0.78) : RetroHDMath.cgRGBA(0.50, 0.87, 1.0, 0.72))
                            cg.fill(CGRect(x: wx, y: wy, width: stepX * 0.56, height: stepY * 0.58))
                        }
                        wx += stepX
                    }
                    wy += stepY
                }
            }
            for c in 0..<18 {
                let f = (t * (0.22 + Double(c % 4) * 0.08) + Double(c) * 0.13).truncatingRemainder(dividingBy: 1.1) - 0.05
                cg.setFillColor(c % 2 == 1 ? RetroHDMath.cgRGBA(1.0, 0.25, 0.19, 0.85) : RetroHDMath.cgRGBA(1.0, 0.94, 0.70, 0.85))
                cg.fill(CGRect(x: f * w, y: h * (0.93 + CGFloat(c % 2) * 0.03), width: u * 0.045, height: max(2, u * 0.005)))
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 7. Microsoft Plus! 98: Jazz

    private static func drawPlus98Jazz(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.95, w = size.width, h = size.height, u = min(w, h)
        context.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([
                (0, RetroHDMath.cgRGB255(59, 24, 70)),
                (0.55, RetroHDMath.cgRGB255(26, 10, 40)),
                (1, RetroHDMath.cgRGB255(8, 3, 16))
            ]) {
                cg.drawRadialGradient(bg, startCenter: CGPoint(x: w * 0.5, y: h * 0.35), startRadius: u * 0.04, endCenter: CGPoint(x: w * 0.5, y: h * 0.5), endRadius: max(w, h) * 0.8, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.saveGState(); cg.setBlendMode(.screen)
            for i in 0..<3 {
                let sx = w * (0.24 + CGFloat(i) * 0.26) + sin(t * 0.8 + Double(i) * 2) * w * 0.08
                let c0 = i == 1 ? RetroHDMath.cgRGBA(1.0, 0.78, 0.28, 0.34) : RetroHDMath.cgRGBA(0.30, 0.57, 1.0, 0.28)
                if let g = RetroHDMath.makeLinearGradient([(0, c0), (1, RetroHDMath.cgRGBA(0, 0, 0, 0))]) {
                    cg.drawRadialGradient(g, startCenter: CGPoint(x: sx, y: h * 0.52), startRadius: u * 0.02, endCenter: CGPoint(x: sx, y: h * 0.52), endRadius: u * 0.42, options: [.drawsBeforeStartLocation])
                }
            }
            cg.restoreGState()

            cg.saveGState()
            cg.translateBy(x: w * 0.48, y: h * 0.54); cg.rotate(by: sin(t * 1.4) * 0.08)
            cg.setStrokeColor(RetroHDMath.cgRGB255(232, 168, 40)); cg.setLineWidth(u * 0.042); cg.setLineCap(.round)
            cg.move(to: CGPoint(x: -u * 0.14, y: -u * 0.32))
            cg.addQuadCurve(to: CGPoint(x: -u * 0.02, y: -u * 0.12), control: CGPoint(x: -u * 0.04, y: -u * 0.26))
            cg.addLine(to: CGPoint(x: u * 0.06, y: u * 0.22))
            cg.addQuadCurve(to: CGPoint(x: u * 0.22, y: u * 0.22), control: CGPoint(x: u * 0.12, y: u * 0.34))
            cg.addLine(to: CGPoint(x: u * 0.26, y: u * 0.06))
            cg.strokePath()
            cg.setStrokeColor(RetroHDMath.cgRGB255(255, 242, 168)); cg.setLineWidth(u * 0.012)
            cg.move(to: CGPoint(x: -u * 0.14, y: -u * 0.32))
            cg.addQuadCurve(to: CGPoint(x: -u * 0.02, y: -u * 0.12), control: CGPoint(x: -u * 0.04, y: -u * 0.26))
            cg.addLine(to: CGPoint(x: u * 0.06, y: u * 0.22))
            cg.strokePath()
            cg.translateBy(x: u * 0.28, y: u * 0.04); cg.rotate(by: -0.35)
            cg.setFillColor(RetroHDMath.cgRGB255(242, 194, 68))
            cg.fillEllipse(in: CGRect(x: -u * 0.085, y: -u * 0.045, width: u * 0.17, height: u * 0.09))
            cg.restoreGState()

            for n in 0..<16 {
                let life = (t * 0.22 + Double(n) * 0.091).truncatingRemainder(dividingBy: 1.0)
                let nx = w * (0.12 + (Double(n) * 0.173).truncatingRemainder(dividingBy: 0.76)) + sin(t * 2.2 + Double(n)) * u * 0.03
                let ny = h * (0.94 - life * 0.88)
                let nr = u * 0.018
                let col = n % 2 == 1 ? RetroHDMath.cgRGB255(255, 216, 100, sin(life * .pi) * 0.88) : RetroHDMath.cgRGB255(130, 212, 255, sin(life * .pi) * 0.88)
                cg.saveGState()
                cg.setFillColor(col); cg.setStrokeColor(col); cg.setLineWidth(max(1.5, nr * 0.22))
                cg.saveGState(); cg.translateBy(x: nx, y: ny); cg.rotate(by: -0.35)
                cg.fillEllipse(in: CGRect(x: -nr, y: -nr * 0.72, width: nr * 2, height: nr * 1.44)); cg.restoreGState()
                cg.move(to: CGPoint(x: nx + nr * 0.8, y: ny)); cg.addLine(to: CGPoint(x: nx + nr * 0.8, y: ny - nr * 3.0))
                cg.addQuadCurve(to: CGPoint(x: nx + nr * 1.8, y: ny - nr * 1.4), control: CGPoint(x: nx + nr * 2.2, y: ny - nr * 2.4))
                cg.strokePath()
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 8. Microsoft Plus! 98: Rock 'n' Roll

    private static func drawPlus98RockNRoll(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 1.3, w = size.width, h = size.height, u = min(w, h)
        context.withCGContext { cg in
            cg.setFillColor(RetroHDMath.cgRGB255(16, 6, 26))
            cg.fill(CGRect(origin: .zero, size: size))
            cg.setStrokeColor(RetroHDMath.cgRGBA(1.0, 0.22, 0.70, 0.28)); cg.setLineWidth(1.5)
            for i in 0...10 {
                let y = h * (0.64 + CGFloat(i) / 10.0 * 0.36)
                cg.move(to: CGPoint(x: 0, y: y)); cg.addLine(to: CGPoint(x: w, y: y))
            }
            cg.strokePath()

            let discs: [(Double, Double, Double, CGColor)] = [
                (0.24, 0.44, 0.16, RetroHDMath.cgRGB255(255, 56, 82)),
                (0.52, 0.48, 0.22, RetroHDMath.cgRGB255(255, 190, 36)),
                (0.78, 0.40, 0.15, RetroHDMath.cgRGB255(40, 200, 255))
            ]
            for (i, d) in discs.enumerated() {
                let cx = w * d.0, cy = h * d.1 + sin(t * 1.6 + Double(i)) * u * 0.025, rad = u * d.2
                cg.saveGState()
                cg.translateBy(x: cx, y: cy); cg.rotate(by: t * (2.6 - Double(i) * 0.4))
                cg.setFillColor(RetroHDMath.cgRGB255(18, 18, 24))
                cg.fillEllipse(in: CGRect(x: -rad, y: -rad, width: rad * 2, height: rad * 2))
                cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.12)); cg.setLineWidth(1)
                var g: CGFloat = 0.45
                while g < 0.94 { cg.strokeEllipse(in: CGRect(x: -rad * g, y: -rad * g, width: rad * 2 * g, height: rad * 2 * g)); g += 0.10 }
                cg.setFillColor(RetroHDMath.cgRGBA(1, 1, 1, 0.16))
                cg.move(to: .zero); cg.addArc(center: .zero, radius: rad * 0.96, startAngle: -0.3, endAngle: 0.22, clockwise: false); cg.closePath(); cg.fillPath()
                cg.setFillColor(d.3)
                cg.fillEllipse(in: CGRect(x: -rad * 0.34, y: -rad * 0.34, width: rad * 0.68, height: rad * 0.68))
                cg.setFillColor(RetroHDMath.cgRGB255(16, 6, 26))
                cg.fillEllipse(in: CGRect(x: -rad * 0.09, y: -rad * 0.09, width: rad * 0.18, height: rad * 0.18))
                cg.restoreGState()
            }

            cg.setStrokeColor(RetroHDMath.cgRGB255(72, 244, 255)); cg.setLineWidth(max(2, u * 0.006))
            for x in 0...64 {
                let f = Double(x) / 64.0
                let py = h * 0.84 + sin(f * 20.0 - t * 8.0) * sin(f * .pi) * u * 0.07
                if x == 0 { cg.move(to: CGPoint(x: f * w, y: py)) } else { cg.addLine(to: CGPoint(x: f * w, y: py)) }
            }
            cg.strokePath()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 9. Microsoft Plus! 98: World Traveler

    private static func drawPlus98WorldTraveler(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.75, w = size.width, h = size.height, u = min(w, h)
        context.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([
                (0, RetroHDMath.cgRGB255(230, 210, 164)),
                (0.7, RetroHDMath.cgRGB255(198, 168, 112)),
                (1, RetroHDMath.cgRGB255(130, 100, 56))
            ]) {
                cg.drawRadialGradient(bg, startCenter: CGPoint(x: w * 0.5, y: h * 0.5), startRadius: u * 0.1, endCenter: CGPoint(x: w * 0.5, y: h * 0.5), endRadius: max(w, h) * 0.75, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.setStrokeColor(RetroHDMath.cgRGBA(0.36, 0.24, 0.11, 0.24)); cg.setLineWidth(1)
            for i in 1..<12 { let x = CGFloat(i) / 12.0 * w; cg.move(to: CGPoint(x: x, y: 0)); cg.addLine(to: CGPoint(x: x, y: h)) }
            for j in 1..<8 { let y = CGFloat(j) / 8.0 * h; cg.move(to: CGPoint(x: 0, y: y)); cg.addLine(to: CGPoint(x: w, y: y)) }
            cg.strokePath()

            let cx = w * 0.5, cy = h * 0.5, cr = u * 0.28
            cg.saveGState(); cg.translateBy(x: cx, y: cy)
            cg.setStrokeColor(RetroHDMath.cgRGB255(76, 50, 20)); cg.setLineWidth(max(2, u * 0.005))
            cg.strokeEllipse(in: CGRect(x: -cr, y: -cr, width: cr * 2, height: cr * 2))
            cg.strokeEllipse(in: CGRect(x: -cr * 0.86, y: -cr * 0.86, width: cr * 1.72, height: cr * 1.72))
            cg.rotate(by: sin(t * 0.8) * 0.35)
            for p in 0..<8 {
                cg.saveGState(); cg.rotate(by: Double(p) / 8.0 * .pi * 2)
                let len = p % 2 == 0 ? cr * 0.94 : cr * 0.62
                cg.setFillColor(p == 0 ? RetroHDMath.cgRGB255(184, 40, 28) : RetroHDMath.cgRGB255(60, 36, 16))
                cg.move(to: CGPoint(x: 0, y: -len)); cg.addLine(to: CGPoint(x: cr * 0.12, y: 0)); cg.addLine(to: .zero); cg.closePath(); cg.fillPath()
                cg.setFillColor(RetroHDMath.cgRGB255(230, 196, 120))
                cg.move(to: CGPoint(x: 0, y: -len)); cg.addLine(to: CGPoint(x: -cr * 0.12, y: 0)); cg.addLine(to: .zero); cg.closePath(); cg.fillPath()
                cg.restoreGState()
            }
            cg.restoreGState()

            cg.setStrokeColor(RetroHDMath.cgRGB255(184, 38, 28)); cg.setLineWidth(max(2, u * 0.005))
            cg.setLineDash(phase: 0, lengths: [8, 6])
            cg.move(to: CGPoint(x: w * 0.12, y: h * 0.72))
            cg.addQuadCurve(to: CGPoint(x: w * 0.88, y: h * 0.66), control: CGPoint(x: w * 0.48, y: h * 0.16))
            cg.strokePath()
            cg.setLineDash(phase: 0, lengths: [])
            let pf = (t * 0.25).truncatingRemainder(dividingBy: 1.0), inv = 1.0 - pf
            let px = inv * inv * w * 0.12 + 2 * inv * pf * w * 0.48 + pf * pf * w * 0.88
            let py = inv * inv * h * 0.72 + 2 * inv * pf * h * 0.16 + pf * pf * h * 0.66
            cg.setFillColor(RetroHDMath.cgRGB255(138, 24, 18))
            cg.fillEllipse(in: CGRect(x: px - u * 0.016, y: py - u * 0.016, width: u * 0.032, height: u * 0.032))
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 10. Mac OS X 10.4 Tiger: Mosaic

    private static func drawOsxMosaic(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.55, w = size.width, h = size.height
        let cols = 14, rows = 8
        let zoom = 1.0 + 0.55 * (0.5 - 0.5 * cos(t * 0.9))
        context.withCGContext { cg in
            cg.saveGState()
            cg.translateBy(x: w * 0.5, y: h * 0.5); cg.scaleBy(x: zoom, y: zoom); cg.translateBy(x: -w * 0.5, y: -h * 0.5)
            let tw = w / CGFloat(cols), th = h / CGFloat(rows)
            for r in 0..<rows {
                for c in 0..<cols {
                    let wave = sin(Double(c) * 0.45 + t) * cos(Double(r) * 0.55 - t * 0.7)
                    let hue = 198.0 + wave * 68.0 + Double(c + r) * 8.0 + t * 18.0
                    let lit = 0.32 + (0.5 + 0.5 * sin(Double(c) * 0.8 - Double(r) * 0.6 + t * 1.4)) * 0.34
                    let rect = CGRect(x: CGFloat(c) * tw + 1, y: CGFloat(r) * th + 1, width: tw - 2, height: th - 2)
                    cg.setFillColor(RetroHDMath.cgHSLA(hue, 0.68, lit))
                    cg.fill(rect)
                    cg.setFillColor(RetroHDMath.cgRGBA(1, 1, 1, 0.14))
                    cg.fill(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height * 0.36))
                }
            }
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 11. Mac OS X 10.5 Leopard: Shifting Tiles

    private static func drawOsxShiftingTiles(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.65, w = size.width, h = size.height
        let cols = 6, rows = 4, cw = w / CGFloat(cols), ch = h / CGFloat(rows)
        let phase = Int(floor(t * 0.6))
        let frac = (t * 0.6).truncatingRemainder(dividingBy: 1.0)
        let ease = frac * frac * (3.0 - 2.0 * frac)
        let shiftRow = phase % rows, shiftCol = (phase + 2) % cols

        context.withCGContext { cg in
            cg.setFillColor(RetroHDMath.cgRGB255(8, 9, 12)); cg.fill(CGRect(origin: .zero, size: size))
            for r in 0..<rows {
                for c in 0..<cols {
                    var ox: CGFloat = 0, oy: CGFloat = 0
                    if r == shiftRow { ox = ease * cw * (phase % 2 == 1 ? 1 : -1) }
                    else if c == shiftCol { oy = ease * ch * (phase % 2 == 1 ? -1 : 1) }
                    let x = (CGFloat(c) * cw + ox + w).truncatingRemainder(dividingBy: w)
                    let y = (CGFloat(r) * ch + oy + h).truncatingRemainder(dividingBy: h)
                    let hue = Double(r * 52 + c * 34 + 190)
                    let rect = CGRect(x: x + 3, y: y + 3, width: cw - 6, height: ch - 6)
                    if let g = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgHSLA(hue, 0.62, 0.52)), (1, RetroHDMath.cgHSLA(hue + 28, 0.66, 0.26))]) {
                        cg.saveGState(); cg.clip(to: rect)
                        cg.drawLinearGradient(g, start: rect.origin, end: CGPoint(x: rect.maxX, y: rect.maxY), options: [])
                        cg.restoreGState()
                    }
                    cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.22)); cg.setLineWidth(1); cg.stroke(rect)
                }
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 12. Mac OS X 10.5 Leopard: Floating Message

    private static func drawOsxMessage(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette, _ clockText: String) {
        let t = elapsed * 0.7, w = size.width, h = size.height, u = min(w, h)
        let mx = w * (0.24 + tri(t * 0.14) * 0.52)
        let my = h * (0.26 + tri(t * 0.11 + 0.35) * 0.48)
        let msg = clockText.isEmpty ? "Mac OS X Leopard" : clockText

        context.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGB255(24, 32, 44)), (1, RetroHDMath.cgRGB255(4, 6, 8))]) {
                cg.drawRadialGradient(bg, startCenter: CGPoint(x: w * 0.5, y: h * 0.5), startRadius: 10, endCenter: CGPoint(x: w * 0.5, y: h * 0.5), endRadius: max(w, h) * 0.75, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
        let fSize = max(16, u * 0.072)
        let glowCol = palette == .ega ? Color(red: 0.47, green: 0.75, blue: 1.0, opacity: 0.38) : palette.primaryText.opacity(0.30)
        context.draw(Text(msg).font(.system(size: fSize, weight: .semibold)).foregroundColor(glowCol), at: CGPoint(x: mx, y: my + 2), anchor: .center)
        context.draw(Text(msg).font(.system(size: fSize, weight: .semibold)).foregroundColor(palette == .ega ? Color(white: 0.92) : palette.primaryText), at: CGPoint(x: mx, y: my), anchor: .center)
    }

    // MARK: - 13. Mac OS X 10.5 Leopard: Reflections

    private static func drawOsxReflections(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.65, w = size.width, h = size.height, u = min(w, h), floorY = h * 0.68
        context.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGB255(5, 7, 12)), (0.68, RetroHDMath.cgRGB255(16, 22, 34)), (1, RetroHDMath.cgRGB255(2, 3, 6))]) {
                cg.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            let tiles: [(Double, Double, Double, Double)] = [
                (204, 0.18, 0.24, 0.32),
                (28, 0.50, 0.28, 0.38),
                (152, 0.82, 0.24, 0.32)
            ]
            for (hue, x0, wf, hf) in tiles {
                let cx = ((x0 + t * 0.08).truncatingRemainder(dividingBy: 1.32) - 0.16) * w
                let pw = w * wf, ph = h * hf
                let yTop = floorY - ph - u * 0.02

                func drawCard(yy: CGFloat, alpha: CGFloat) {
                    let rect = CGRect(x: cx - pw * 0.5, y: yy, width: pw, height: ph)
                    cg.saveGState(); cg.setAlpha(alpha); cg.clip(to: rect)
                    if let g = RetroHDMath.makeLinearGradient([
                        (0, RetroHDMath.cgHSLA(hue + t * 14, 0.74, 0.58)),
                        (1, RetroHDMath.cgHSLA(hue + 48 + t * 14, 0.72, 0.28))
                    ]) {
                        cg.drawLinearGradient(g, start: rect.origin, end: CGPoint(x: rect.maxX, y: rect.maxY), options: [])
                    }
                    cg.restoreGState()
                    cg.saveGState(); cg.setAlpha(alpha)
                    cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.42)); cg.setLineWidth(1.5); cg.stroke(rect)
                    cg.restoreGState()
                }
                drawCard(yy: yTop, alpha: 0.96)
                cg.saveGState()
                cg.clip(to: CGRect(x: 0, y: floorY, width: w, height: h - floorY))
                drawCard(yy: floorY + u * 0.015, alpha: 0.32)
                if let fade = RetroHDMath.makeLinearGradient([
                    (0, RetroHDMath.cgRGBA(0.02, 0.03, 0.05, 0.18)),
                    (0.7, RetroHDMath.cgRGBA(0.01, 0.01, 0.02, 0.92)),
                    (1, RetroHDMath.cgRGBA(0.01, 0.01, 0.02, 1.0))
                ]) {
                    cg.drawLinearGradient(fade, start: CGPoint(x: 0, y: floorY), end: CGPoint(x: 0, y: h), options: [])
                }
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 14. After Dark 2.0: Globe

    private static func drawAdGlobe(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.9, w = size.width, h = size.height, u = min(w, h)
        let rad = u * 0.24
        let gx = rad + tri(t * 0.22) * max(1, w - rad * 2)
        let gy = rad + tri(t * 0.17 + 0.31) * max(1, h - rad * 2)
        context.withCGContext { cg in
            cg.setFillColor(RetroHDMath.cgRGB255(2, 4, 10)); cg.fill(CGRect(origin: .zero, size: size))
            cg.saveGState(); cg.translateBy(x: gx, y: gy)
            cg.addEllipse(in: CGRect(x: -rad, y: -rad, width: rad * 2, height: rad * 2)); cg.clip()
            if let og = RetroHDMath.makeLinearGradient([
                (0, RetroHDMath.cgRGB255(56, 166, 255)),
                (0.55, RetroHDMath.cgRGB255(18, 82, 184)),
                (1, RetroHDMath.cgRGB255(6, 25, 66))
            ]) {
                cg.drawRadialGradient(og, startCenter: CGPoint(x: -rad * 0.32, y: -rad * 0.32), startRadius: rad * 0.08, endCenter: .zero, endRadius: rad, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            let spin = t * 1.1
            cg.setFillColor(RetroHDMath.cgRGB255(60, 168, 76))
            for c in 0..<6 {
                let lon = (Double(c) * 1.05 + spin).truncatingRemainder(dividingBy: .pi * 2) - .pi
                if abs(lon) > .pi * 0.58 { continue }
                let sx = sin(lon) * rad * 0.85, sy = sin(Double(c) * 2.1) * rad * 0.48
                let sw = max(2.0, cos(lon) * rad * (0.28 + Double(c % 3) * 0.11))
                cg.saveGState(); cg.translateBy(x: sx, y: sy); cg.rotate(by: Double(c) * 0.4)
                cg.fillEllipse(in: CGRect(x: -sw, y: -rad * 0.24, width: sw * 2, height: rad * 0.48))
                cg.restoreGState()
            }
            cg.setStrokeColor(RetroHDMath.cgRGBA(0.71, 0.91, 1.0, 0.26)); cg.setLineWidth(1)
            for l in -2...2 {
                let yy = CGFloat(l) * rad * 0.36
                cg.move(to: CGPoint(x: -rad, y: yy)); cg.addLine(to: CGPoint(x: rad, y: yy))
            }
            cg.strokePath()
            if let sh = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGBA(0, 0, 0, 0)), (1, RetroHDMath.cgRGBA(0, 0.02, 0.06, 0.68))]) {
                cg.drawRadialGradient(sh, startCenter: CGPoint(x: -rad * 0.35, y: -rad * 0.35), startRadius: rad * 0.4, endCenter: .zero, endRadius: rad * 1.1, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 15. After Dark 2.0: Can of Worms

    private static func drawAdWorms(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ palette: DisplayPalette) {
        let t = elapsed * 1.35, w = size.width, h = size.height, u = min(w, h)
        let count = switch density {
        case .low: 6
        case .normal: 10
        case .high: 14
        }
        let segs = 22
        context.withCGContext { cg in
            cg.setFillColor(RetroHDMath.cgRGB255(0, 0, 0)); cg.fill(CGRect(origin: .zero, size: size))
            for i in 0..<count {
                let hue = Double(i * 38 + 12)
                let rad = u * (0.016 + CGFloat(i % 3) * 0.005)
                let g = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgHSLA(hue, 0.96, 0.72)), (1, RetroHDMath.cgHSLA(hue, 0.82, 0.30))])
                for s in stride(from: segs - 1, through: 0, by: -1) {
                    let ts = t - Double(s) * 0.065
                    let wx = w * (0.5 + 0.42 * sin(ts * (0.72 + Double(i % 4) * 0.14) + Double(i) * 1.7) * cos(ts * 0.33 + Double(i)))
                    let wy = h * (0.5 + 0.42 * cos(ts * (0.64 + Double(i % 3) * 0.18) + Double(i) * 2.3))
                    let r = rad * (1.0 - CGFloat(s) / CGFloat(segs) * 0.42)
                    cg.saveGState()
                    cg.addEllipse(in: CGRect(x: wx - r, y: wy - r, width: r * 2, height: r * 2)); cg.clip()
                    if let g {
                        cg.drawRadialGradient(g, startCenter: CGPoint(x: wx - r * 0.3, y: wy - r * 0.3), startRadius: 1, endCenter: CGPoint(x: wx, y: wy), endRadius: r, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                    }
                    cg.restoreGState()
                }
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 16. After Dark 2.0: Satori

    private static func drawAdSatori(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 1.15, w = size.width, h = size.height, u = min(w, h), cx = w * 0.5, cy = h * 0.5
        context.withCGContext { cg in
            cg.setFillColor(RetroHDMath.cgRGB255(4, 2, 10)); cg.fill(CGRect(origin: .zero, size: size))
            cg.saveGState(); cg.setBlendMode(.plusLighter)
            for ring in 0..<6 {
                let rad = u * (0.09 + CGFloat(ring) * 0.072)
                let hue = t * 45.0 + Double(ring * 52)
                cg.setStrokeColor(RetroHDMath.cgHSLA(hue, 0.95, 0.62, 0.72))
                cg.setLineWidth(max(1.5, u * 0.004))
                for i in 0...96 {
                    let a = Double(i) / 96.0 * .pi * 2
                    let r = rad * (1.0 + 0.28 * sin(a * 12.0 + t * (ring % 2 == 1 ? 2.4 : -2.0) + Double(ring)))
                    let pt = CGPoint(x: cx + cos(a) * r, y: cy + sin(a) * r)
                    if i == 0 { cg.move(to: pt) } else { cg.addLine(to: pt) }
                }
                cg.closePath(); cg.strokePath()
            }
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 17. After Dark 2.0: Nocturnes

    private static func drawAdNocturnes(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 0.9, w = size.width, h = size.height, u = min(w, h)
        context.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([
                (0, RetroHDMath.cgRGB255(4, 8, 24)),
                (0.6, RetroHDMath.cgRGB255(13, 27, 56)),
                (1, RetroHDMath.cgRGB255(4, 9, 16))
            ]) {
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            let mx = w * 0.78, my = h * 0.20, mr = u * 0.075
            cg.setFillColor(RetroHDMath.cgRGB255(244, 246, 220))
            cg.fillEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2))
            cg.setFillColor(RetroHDMath.cgRGB255(7, 16, 36))
            let cr = mr * 0.88
            cg.fillEllipse(in: CGRect(x: mx + mr * 0.36 - cr, y: my - mr * 0.14 - cr, width: cr * 2, height: cr * 2))

            cg.setFillColor(RetroHDMath.cgRGB255(4, 10, 14))
            for i in 0..<12 {
                let tx = CGFloat(i) / 11.0 * w
                let th = h * (0.34 + CGFloat((i * 29) % 24) * 0.01)
                cg.move(to: CGPoint(x: tx, y: h - th)); cg.addLine(to: CGPoint(x: tx - w * 0.07, y: h)); cg.addLine(to: CGPoint(x: tx + w * 0.07, y: h))
                cg.closePath(); cg.fillPath()
            }

            let owls: [(CGFloat, CGFloat, Double)] = [(0.22, 0.68, 0.2), (0.54, 0.74, 1.9), (0.80, 0.64, 3.6)]
            for (ox, oy, ph) in owls {
                let bw = (t * 0.55 + ph).truncatingRemainder(dividingBy: 4.0)
                let open = bw < 0.2 ? abs(bw - 0.1) / 0.1 : 1.0
                let er = u * 0.013
                for s: CGFloat in [-1, 1] {
                    let ex = w * ox + s * er * 1.4, ey = h * oy
                    let eh = max(0.5, er * open)
                    cg.setFillColor(RetroHDMath.cgRGB255(255, 224, 66))
                    cg.fillEllipse(in: CGRect(x: ex - er, y: ey - eh, width: er * 2, height: eh * 2))
                    if open > 0.3 {
                        cg.setFillColor(RetroHDMath.cgRGB255(6, 6, 6))
                        let pr = er * 0.45
                        cg.fillEllipse(in: CGRect(x: ex - pr, y: ey - pr, width: pr * 2, height: pr * 2))
                    }
                }
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 18. After Dark 3.0: Hall of Mirrors

    private static func drawAdHallOfMirrors(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 1.15, w = size.width, h = size.height
        context.withCGContext { cg in
            cg.setFillColor(RetroHDMath.cgRGB255(5, 7, 14)); cg.fill(CGRect(origin: .zero, size: size))
            let frames = 22
            for i in 0..<frames {
                let f = (Double(i) + (t * 2.2).truncatingRemainder(dividingBy: 1.0)) / Double(frames)
                let scale = pow(f, 1.65)
                let fw = w * scale, fh = h * scale
                let cx = w * 0.5 + sin(t * 0.9 + f * 3.8) * w * 0.12 * (1.0 - scale)
                let cy = h * 0.5 + cos(t * 0.7 + f * 3.2) * h * 0.10 * (1.0 - scale)
                cg.saveGState()
                cg.translateBy(x: cx, y: cy); cg.rotate(by: sin(t * 0.65) * 0.24 * (1.0 - scale))
                let hue = Double(i * 18) + t * 55.0
                cg.setStrokeColor(RetroHDMath.cgHSLA(hue, 0.82, 0.40 + scale * 0.32, min(1.0, f * 1.5)))
                cg.setLineWidth(max(1.2, scale * 6.5))
                cg.stroke(CGRect(x: -fw * 0.5, y: -fh * 0.5, width: fw, height: fh))
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }

    // MARK: - 19. After Dark 3.0: Ray (Chrome Spheres over Checkerboard)

    private static func drawAdRay(_ context: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ palette: DisplayPalette) {
        let t = elapsed * 1.05, w = size.width, h = size.height, u = min(w, h), horizon = h * 0.44
        context.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGB255(16, 40, 94)), (1, RetroHDMath.cgRGB255(124, 196, 248))]) {
                cg.saveGState(); cg.clip(to: CGRect(x: 0, y: 0, width: w, height: horizon))
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: horizon), options: []); cg.restoreGState()
            }
            let rows = 24
            for r in 0..<rows {
                let y0 = horizon + pow(Double(r) / Double(rows), 1.8) * (h - horizon)
                let y1 = horizon + pow(Double(r + 1) / Double(rows), 1.8) * (h - horizon)
                let z = 1.0 / max(0.05, (Double(r) + 0.5) / Double(rows))
                let tileW = w * 0.16 / (z * 0.24)
                let zShift = Int(floor(z * 0.6 + t * 1.8))
                for c in -12...12 {
                    let x0 = w * 0.5 + CGFloat(c) * tileW
                    cg.setFillColor(((c + zShift + 40) & 1) == 1 ? RetroHDMath.cgRGB255(216, 38, 36) : RetroHDMath.cgRGB255(244, 240, 220))
                    cg.fill(CGRect(x: x0, y: y0, width: tileW + 1, height: y1 - y0 + 1))
                }
            }

            let spheres: [(CGFloat, CGFloat, Double)] = [(0.28, 0.13, 0.2), (0.54, 0.16, 1.8), (0.76, 0.11, 3.4)]
            for (sx, sr, ph) in spheres {
                let cx = w * sx + sin(t * 0.9 + ph) * w * 0.05
                let bounce = abs(sin(t * 2.2 + ph))
                let rad = u * sr
                let cy = h * (0.76 - bounce * 0.34)
                cg.setFillColor(RetroHDMath.cgRGBA(0, 0, 0, 0.34))
                let sw = rad * (0.95 - bounce * 0.32)
                cg.fillEllipse(in: CGRect(x: cx - sw, y: h * 0.88 - rad * 0.22, width: sw * 2, height: rad * 0.44))

                cg.saveGState()
                cg.addEllipse(in: CGRect(x: cx - rad, y: cy - rad, width: rad * 2, height: rad * 2)); cg.clip()
                if let g = RetroHDMath.makeLinearGradient([
                    (0, RetroHDMath.cgRGB255(80, 152, 240)),
                    (0.46, RetroHDMath.cgRGB255(238, 248, 255)),
                    (0.50, RetroHDMath.cgRGB255(200, 38, 32)),
                    (0.76, RetroHDMath.cgRGB255(242, 238, 216)),
                    (1, RetroHDMath.cgRGB255(56, 18, 20))
                ]) {
                    cg.drawLinearGradient(g, start: CGPoint(x: cx, y: cy - rad), end: CGPoint(x: cx, y: cy + rad), options: [])
                }
                if let sp = RetroHDMath.makeLinearGradient([(0, RetroHDMath.cgRGBA(1, 1, 1, 0.96)), (1, RetroHDMath.cgRGBA(1, 1, 1, 0))]) {
                    cg.drawRadialGradient(sp, startCenter: CGPoint(x: cx - rad * 0.34, y: cy - rad * 0.34), startRadius: 1, endCenter: CGPoint(x: cx - rad * 0.34, y: cy - rad * 0.34), endRadius: rad * 0.55, options: [.drawsBeforeStartLocation])
                }
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: palette)
        }
    }
}
