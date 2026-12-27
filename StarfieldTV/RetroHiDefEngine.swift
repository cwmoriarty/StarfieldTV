import CoreGraphics
import SwiftUI

/// Commercial-grade native CoreGraphics Hi-Def showcase renderers for StarfieldTV (tvOS, iOS, macOS).
/// Active ONLY when global `RenderMode` is `.hiDef`. `RenderMode.original` runs the vintage pixel-accurate modules untouched.
enum RetroHiDefEngine {
    static func draw(
        mode: ScreensaverMode,
        context: inout GraphicsContext,
        size: CGSize,
        elapsed: Double,
        density: StarDensity,
        palette: DisplayPalette
    ) -> Bool {
        switch mode {
        case .fishTank:
            RetroAquariumHD.draw(context: &context, size: size, elapsed: elapsed, density: density, palette: palette, isTropicalReef: false)
            return true
        case .adAquarium, .plus95Underwater:
            RetroAquariumHD.draw(context: &context, size: size, elapsed: elapsed, density: density, palette: palette, isTropicalReef: true)
            return true
        case .adToasters:
            drawToasters(&context, size, elapsed, density, palette)
            return true
        case .sierraCastaway:
            drawCastaway(&context, size, elapsed, palette)
            return true
        case .raindropsGlass:
            drawWindowRain(&context, size, elapsed, density, palette)
            return true
        case .citySkyline:
            drawSkyline(&context, size, elapsed, density, palette, isStarryNight: false)
            return true
        case .adStarryNight:
            drawSkyline(&context, size, elapsed, density, palette, isStarryNight: true)
            return true
        case .starfield:
            drawStarfield(&context, size, elapsed, density, palette, isWarp: false)
            return true
        case .warpDrive:
            drawStarfield(&context, size, elapsed, density, palette, isWarp: true)
            return true
        case .fireworks:
            drawFireworks(&context, size, elapsed, density, palette)
            return true
        case .flyingApples:
            drawFlyingApples(&context, size, elapsed, density, palette)
            return true
        case .mystify:
            drawMystify(&context, size, elapsed, palette)
            return true
        case .lightning:
            drawLightning(&context, size, elapsed, palette)
            return true
        case .snowfall:
            drawSnowfall(&context, size, elapsed, density, palette)
            return true
        case .rain, .adHardRain:
            drawStormRain(&context, size, elapsed, density, palette)
            return true
        case .plus95Space:
            drawPlusSpace(&context, size, elapsed, palette)
            return true
        case .plus95Nature:
            drawPlusNature(&context, size, elapsed, palette)
            return true
        case .plus95Golden:
            drawPlusGolden(&context, size, elapsed, palette)
            return true
        case .plus95InsidePC:
            drawPlusInsidePC(&context, size, elapsed, palette)
            return true
        case .plus95Travel:
            drawPlusTravel(&context, size, elapsed, palette)
            return true
        case .plus95Mystery:
            drawPlusMystery(&context, size, elapsed, palette)
            return true
        case .sgiAtlantis:
            drawAtlantis(&context, size, elapsed, palette)
            return true
        case .osxFlurry:
            drawFlurry(&context, size, elapsed, palette)
            return true
        case .adDaredevil:
            drawDaredevil(&context, size, elapsed, palette)
            return true
        default:
            return false
        }
    }

    // MARK: - Static Cached Backdrops (computed once, reused at 60 FPS)

    private static let cacheLock = NSLock()
    nonisolated(unsafe) private static var castawaySkyImg: CGImage?
    nonisolated(unsafe) private static var castawaySeaImg: CGImage?
    nonisolated(unsafe) private static var rainBokehImg: CGImage?
    nonisolated(unsafe) private static var stormBgImg: CGImage?
    nonisolated(unsafe) private static var hubbleBgImg: CGImage?
    nonisolated(unsafe) private static var alpineBgImg: CGImage?
    nonisolated(unsafe) private static var earthWords = [UInt32](repeating: 0, count: 180 * 180)

    // MARK: - 1. Hi-Def Flying Toasters

    private struct ToasterActor {
        let isToast: Bool
        let x0: Double
        let y0: Double
        let z: CGFloat
        let speed: Double
        let flapPhase: Double
        let flapFreq: Double
        let darkness: Double
    }

    private static let toasterCast: [ToasterActor] = {
        var r = RetroRNG(seed: 0xAF7E_2026)
        return (0..<16).map { i in
            ToasterActor(
                isToast: i % 3 == 2,
                x0: r.nextUnit(),
                y0: r.nextUnit(),
                z: CGFloat(0.42 + (Double(i) / 15.0) * 0.64),
                speed: 0.055 + r.nextUnit() * 0.045,
                flapPhase: r.nextUnit() * .pi * 2.0,
                flapFreq: 5.4 + r.nextUnit() * 1.8,
                darkness: 0.35 + r.nextUnit() * 0.45
            )
        }
    }()

    private static func drawFeatheredWing(_ cg: CGContext, sz: CGFloat, flapAngle: CGFloat, isBack: Bool) {
        cg.saveGState()
        cg.rotate(by: flapAngle)
        for f in stride(from: 6, through: 0, by: -1) {
            let frac = CGFloat(f) / 6.0
            let len = sz * (0.98 - frac * 0.34)
            let ang = -0.34 + frac * 0.60
            cg.saveGState()
            cg.rotate(by: ang)
            let p = CGMutablePath()
            p.move(to: .zero)
            p.addCurve(to: CGPoint(x: len, y: 0), control1: CGPoint(x: len * 0.35, y: -sz * 0.14), control2: CGPoint(x: len * 0.84, y: -sz * 0.12))
            p.addCurve(to: CGPoint(x: 0, y: sz * 0.04), control1: CGPoint(x: len * 0.82, y: sz * 0.14), control2: CGPoint(x: len * 0.32, y: sz * 0.12))
            p.closeSubpath()

            cg.saveGState()
            cg.addPath(p)
            cg.clip()
            let stops: [(CGFloat, CGColor)] = isBack
                ? [(0.0, RetroHDMath.cgRGB255(154, 166, 190)), (0.6, RetroHDMath.cgRGB255(207, 217, 234)), (1.0, RetroHDMath.cgRGB255(232, 238, 248))]
                : [(0.0, RetroHDMath.cgRGB255(216, 224, 239)), (0.45, RetroHDMath.cgRGB255(255, 255, 255)), (1.0, RetroHDMath.cgRGB255(238, 244, 255))]
            if let wg = RetroHDMath.makeLinearGradient(stops) {
                cg.drawLinearGradient(wg, start: CGPoint(x: 0, y: -sz * 0.1), end: CGPoint(x: len, y: sz * 0.08), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()

            cg.setStrokeColor(isBack ? RetroHDMath.cgRGB255(62, 74, 98, 0.45) : RetroHDMath.cgRGB255(110, 126, 154, 0.45))
            cg.setLineWidth(max(0.8, sz * 0.016))
            cg.addPath(p)
            cg.strokePath()
            cg.restoreGState()
        }
        cg.restoreGState()
    }

    private static func drawToasterBody(_ cg: CGContext, sz: CGFloat, flap: CGFloat) {
        cg.saveGState()
        cg.translateBy(x: sz * 0.10, y: -sz * 0.24)
        drawFeatheredWing(cg, sz: sz * 0.90, flapAngle: -0.58 + flap * 0.72, isBack: true)
        cg.restoreGState()

        let bw = sz * 1.18, bh = sz * 0.84
        let bx = -bw * 0.5, by = -bh * 0.45
        let rad = sz * 0.18
        let bodyRect = CGRect(x: bx, y: by, width: bw, height: bh)
        let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: rad, cornerHeight: rad, transform: nil)

        cg.saveGState()
        cg.addPath(bodyPath)
        cg.clip()
        if let chrome = RetroHDMath.makeLinearGradient([
            (0.0, RetroHDMath.cgRGB255(238, 246, 255)),
            (0.24, RetroHDMath.cgRGB255(146, 180, 219)),
            (0.46, RetroHDMath.cgRGB255(255, 255, 255)),
            (0.56, RetroHDMath.cgRGB255(58, 73, 98)),
            (0.74, RetroHDMath.cgRGB255(138, 156, 184)),
            (1.0, RetroHDMath.cgRGB255(36, 46, 64))
        ]) {
            cg.drawLinearGradient(chrome, start: CGPoint(x: bx, y: by), end: CGPoint(x: bx + bw * 0.7, y: by + bh), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()

        cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.68))
        cg.setLineWidth(max(1, sz * 0.024))
        cg.addPath(bodyPath)
        cg.strokePath()

        let topPath = CGPath(roundedRect: CGRect(x: bx + bw * 0.08, y: by + bh * 0.04, width: bw * 0.84, height: bh * 0.28), cornerWidth: rad * 0.55, cornerHeight: rad * 0.55, transform: nil)
        cg.saveGState()
        cg.addPath(topPath)
        cg.clip()
        if let td = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255, 255, 255)), (1.0, RetroHDMath.cgRGB255(123, 144, 173))]) {
            cg.drawLinearGradient(td, start: CGPoint(x: bx, y: by), end: CGPoint(x: bx, y: by + bh * 0.32), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()

        for s in 0..<2 {
            let sy = by + bh * (0.10 + CGFloat(s) * 0.11)
            cg.setFillColor(RetroHDMath.cgRGB255(22, 13, 10))
            cg.addPath(CGPath(roundedRect: CGRect(x: bx + bw * 0.18, y: sy, width: bw * 0.64, height: bh * 0.065), cornerWidth: sz * 0.03, cornerHeight: sz * 0.03, transform: nil))
            cg.fillPath()
            cg.setFillColor(RetroHDMath.cgRGB255(255, 118, 28, 0.72))
            cg.fill(CGRect(x: bx + bw * 0.23, y: sy + bh * 0.02, width: bw * 0.54, height: bh * 0.022))
        }

        cg.setFillColor(RetroHDMath.cgRGB255(28, 32, 40))
        cg.addPath(CGPath(roundedRect: CGRect(x: bx + bw * 0.06, y: by + bh * 0.82, width: bw * 0.88, height: bh * 0.16), cornerWidth: sz * 0.06, cornerHeight: sz * 0.06, transform: nil))
        cg.fillPath()
        cg.setFillColor(RetroHDMath.cgRGB255(16, 20, 28))
        cg.addPath(CGPath(roundedRect: CGRect(x: bx - bw * 0.08, y: by + bh * 0.44, width: bw * 0.16, height: bh * 0.12), cornerWidth: sz * 0.05, cornerHeight: sz * 0.05, transform: nil))
        cg.fillPath()

        cg.saveGState()
        cg.translateBy(x: sz * 0.02, y: -sz * 0.05)
        drawFeatheredWing(cg, sz: sz * 1.0, flapAngle: -0.45 + flap * 0.82, isBack: false)
        cg.restoreGState()
    }

    private static func drawToastSlice(_ cg: CGContext, sz: CGFloat, darkness: Double) {
        let w = sz * 0.80, h = sz * 0.86
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -w * 0.42, y: h * 0.48))
        p.addLine(to: CGPoint(x: -w * 0.46, y: -h * 0.18))
        p.addCurve(to: CGPoint(x: 0, y: -h * 0.48), control1: CGPoint(x: -w * 0.56, y: -h * 0.46), control2: CGPoint(x: -w * 0.18, y: -h * 0.54))
        p.addCurve(to: CGPoint(x: w * 0.46, y: -h * 0.18), control1: CGPoint(x: w * 0.18, y: -h * 0.54), control2: CGPoint(x: w * 0.56, y: -h * 0.46))
        p.addLine(to: CGPoint(x: w * 0.42, y: h * 0.48))
        p.closeSubpath()

        cg.setFillColor(RetroHDMath.cgRGB255(108, 57, 18))
        cg.addPath(p)
        cg.fillPath()

        cg.saveGState()
        cg.scaleBy(x: 0.86, y: 0.88)
        cg.addPath(p)
        cg.clip()
        let c0 = darkness > 0.6 ? RetroHDMath.cgRGB255(214, 148, 66) : RetroHDMath.cgRGB255(244, 201, 107)
        let c1 = darkness > 0.6 ? RetroHDMath.cgRGB255(168, 98, 36) : RetroHDMath.cgRGB255(212, 148, 62)
        if let g = RetroHDMath.makeLinearGradient([(0.0, c0), (0.65, c1), (1.0, RetroHDMath.cgRGB255(124, 66, 24))]) {
            cg.drawRadialGradient(g, startCenter: CGPoint(x: -w * 0.08, y: -h * 0.08), startRadius: w * 0.05, endCenter: .zero, endRadius: w * 0.72, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        cg.restoreGState()

        cg.setFillColor(RetroHDMath.cgRGB255(255, 224, 92, 0.42))
        cg.fillEllipse(in: CGRect(x: -w * 0.22, y: -h * 0.16, width: w * 0.48, height: h * 0.36))
        cg.saveGState()
        cg.rotate(by: 0.18)
        cg.setFillColor(RetroHDMath.cgRGB255(255, 241, 153))
        cg.fill(CGRect(x: -w * 0.12, y: -h * 0.10, width: w * 0.24, height: h * 0.20))
        cg.restoreGState()
    }

    private static func drawToasters(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let t = elapsed * 11.0
        let w = size.width, h = size.height, u = min(w, h)
        let dMul = density.scaleFactor

        ctx.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(2, 5, 17)), (0.6, RetroHDMath.cgRGB255(6, 14, 36)), (1.0, RetroHDMath.cgRGB255(11, 24, 54))]) {
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            var r = RetroRNG(seed: 0xAF7E_57A8)
            for i in 0..<95 {
                let sx = CGFloat(r.nextUnit()) * w, sy = CGFloat(r.nextUnit()) * h
                let tw = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * 2.2 + Double(i) * 1.7))
                let sr = CGFloat(0.7 + Double(i % 3) * 0.45)
                cg.setFillColor(RetroHDMath.cgRGB255(218, 234, 255, tw * 0.78))
                cg.fillEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
            }

            let count = max(7, min(toasterCast.count, Int(round(Double(toasterCast.count) * dMul))))
            for i in 0..<count {
                let item = toasterCast[i]
                let rawProg = (t * item.speed + item.x0).truncatingRemainder(dividingBy: 1.32)
                let prog = (rawProg < 0 ? rawProg + 1.32 : rawProg) - 0.16
                let px = CGFloat(1.0 - prog) * w
                let rawY = (item.y0 + prog * 0.68).truncatingRemainder(dividingBy: 1.26)
                let py = CGFloat((rawY < 0 ? rawY + 1.26 : rawY) - 0.13) * h
                let sz = u * (0.062 + item.z * 0.064)
                let bob = CGFloat(sin(t * item.flapFreq + item.flapPhase)) * sz * 0.08

                cg.saveGState()
                cg.translateBy(x: px, y: py + bob)
                if item.isToast {
                    cg.rotate(by: CGFloat(sin(t * 1.8 + item.flapPhase) * 0.16))
                    drawToastSlice(cg, sz: sz, darkness: item.darkness)
                } else {
                    drawToasterBody(cg, sz: sz, flap: CGFloat(sin(t * item.flapFreq + item.flapPhase)))
                }
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 2. Hi-Def Johnny Castaway

    private static func getCastawayImages() -> (CGImage, CGImage)? {
        cacheLock.lock()
        if let s = castawaySkyImg, let o = castawaySeaImg {
            cacheLock.unlock()
            return (s, o)
        }
        cacheLock.unlock()

        let rw = 560, rh = 315
        let skyH = Int(Double(rh) * 0.56)
        var sd = [UInt32](repeating: 0, count: rw * skyH)
        for y in 0..<skyH {
            let ny = Double(y) / Double(skyH)
            let horizonMix = pow(ny, 1.55)
            for x in 0..<rw {
                let nx = Double(x) / Double(rw)
                var R = 18.0 + horizonMix * 168.0
                var G = 94.0 + horizonMix * 134.0
                var B = 186.0 + horizonMix * 64.0

                let sunD = hypot((nx - 0.74) * (Double(rw) / Double(rh)), (ny - 0.34) * 0.56)
                let sunHalo = exp(-sunD * 3.8)
                let sunCore = exp(-sunD * 22.0)
                R += sunHalo * 88.0 + sunCore * 140.0
                G += sunHalo * 64.0 + sunCore * 130.0
                B += sunHalo * 22.0 + sunCore * 90.0

                let cloudEnv = RetroHDMath.smoothstep(0.06, 0.22, ny) * RetroHDMath.smoothstep(0.84, 0.50, ny)
                if cloudEnv > 0.01 {
                    let cx = nx * 4.4, cy = ny * 3.2
                    let base = RetroHDMath.fbm(cx + 2.1, cy + 1.3, octaves: 5)
                    let puff = RetroHDMath.fbm(cx * 2.1 - 4.0, cy * 2.1 + 0.7, octaves: 3)
                    let dens = RetroHDMath.smoothstep(0.50, 0.74, base * 0.76 + puff * 0.24) * cloudEnv
                    if dens > 0.01 {
                        let topLight = RetroHDMath.clamp(RetroHDMath.fbm(cx + 2.15, cy + 1.18, octaves: 4) - base + 0.56, 0.15, 1.0)
                        let warmSun = exp(-sunD * 2.4) * 0.35
                        let cR = 164.0 + topLight * 92.0 + warmSun * 55.0
                        let cG = 180.0 + topLight * 74.0 + warmSun * 35.0
                        let cB = 204.0 + topLight * 50.0 + warmSun * 12.0
                        let a = RetroHDMath.clamp(dens * 0.94, 0.0, 0.94)
                        R = R * (1 - a) + cR * a
                        G = G * (1 - a) + cG * a
                        B = B * (1 - a) + cB * a
                    }
                }
                sd[y * rw + x] = RetroPixelBuffer.rgba(Int(R), Int(G), Int(B))
            }
        }

        let seaH = rh - skyH
        var od = [UInt32](repeating: 0, count: rw * seaH)
        for y in 0..<seaH {
            let ny = Double(y) / Double(seaH)
            let persp = 1.0 / (0.08 + ny * 0.92)
            for x in 0..<rw {
                let nx = Double(x) / Double(rw)
                let wx = (nx - 0.5) * persp * 6.5
                let wy = persp * 2.8
                let slope = (RetroHDMath.fbm(wx * 1.4, wy * 3.8, octaves: 3) - 0.5) * 0.8 + (RetroHDMath.fbm(wx * 3.2 + 5.1, wy * 8.2, octaves: 2) - 0.5) * 0.5
                var R = 6.0 + (1 - ny) * 26.0 + slope * 18.0
                var G = 46.0 + (1 - ny) * 76.0 + slope * 32.0
                var B = 96.0 + (1 - ny) * 86.0 + slope * 38.0

                let lagD = hypot((nx - 0.50), (ny - 0.48) * 2.65)
                let lagNoise = (RetroHDMath.fbm(nx * 9.0, ny * 18.0, octaves: 3) - 0.5) * 0.04
                let lag = RetroHDMath.smoothstep(0.34, 0.16, lagD + lagNoise)
                if lag > 0.01 {
                    R = R * (1 - lag) + (38.0 + slope * 22.0) * lag
                    G = G * (1 - lag) + (192.0 + slope * 28.0) * lag
                    B = B * (1 - lag) + (198.0 + slope * 20.0) * lag
                }

                let ang = atan2((ny - 0.48) * 2.95, nx - 0.50)
                let coastWob = 0.88 + 0.18 * RetroHDMath.fbm(cos(ang) * 2.4 + 3.2, sin(ang) * 2.4 + 1.8, octaves: 3)
                let islD = hypot((nx - 0.50) / (0.205 * coastWob), (ny - 0.48) / (0.175 * coastWob))
                if islD < 1.12 {
                    let foamBand = RetroHDMath.smoothstep(1.12, 1.02, islD) * RetroHDMath.smoothstep(0.95, 1.01, islD)
                    if foamBand > 0.01 {
                        let fNoise = RetroHDMath.smoothstep(0.35, 0.72, RetroHDMath.fbm(nx * 36.0, ny * 48.0, octaves: 2))
                        let fa = foamBand * (0.42 + fNoise * 0.52)
                        R = R * (1 - fa) + 242.0 * fa
                        G = G * (1 - fa) + 250.0 * fa
                        B = B * (1 - fa) + 255.0 * fa
                    }
                    if islD < 1.0 {
                        let domeH = sqrt(max(0.0, 1.0 - islD * islD))
                        let grain = (RetroHDMath.hash2(x, y) - 0.5) * 14.0
                        let dune = RetroHDMath.fbm(nx * 24.0, ny * 38.0, octaves: 3) * 16.0
                        let sunSide = RetroHDMath.clamp(0.74 + (nx - 0.46) * 0.75 + domeH * 0.24, 0.48, 1.12)
                        let wet = RetroHDMath.smoothstep(0.82, 0.99, islD)
                        let sR = (242.0 * sunSide + dune + grain) * (1 - wet * 0.34)
                        let sG = (212.0 * sunSide + dune * 0.85 + grain * 0.9) * (1 - wet * 0.36)
                        let sB = (148.0 * sunSide + dune * 0.55 + grain * 0.7) * (1 - wet * 0.38)
                        let edgeA = RetroHDMath.smoothstep(1.0, 0.96, islD)
                        R = R * (1 - edgeA) + sR * edgeA
                        G = G * (1 - edgeA) + sG * edgeA
                        B = B * (1 - edgeA) + sB * edgeA
                    }
                }
                od[y * rw + x] = RetroPixelBuffer.rgba(Int(R), Int(G), Int(B))
            }
        }

        guard let sImg = RetroHDMath.makeImage(width: rw, height: skyH, words: sd, smooth: true),
              let oImg = RetroHDMath.makeImage(width: rw, height: seaH, words: od, smooth: true) else { return nil }
        cacheLock.lock()
        castawaySkyImg = sImg
        castawaySeaImg = oImg
        cacheLock.unlock()
        return (sImg, oImg)
    }

    private static func drawCastaway(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        guard let (skyImg, seaImg) = getCastawayImages() else { return }
        let t = elapsed * 10.0
        let w = size.width, h = size.height, u = min(w, h)
        let horizon = floor(h * 0.56)

        ctx.withCGContext { cg in
            RetroHDMath.drawImageTopDown(cg, skyImg, in: CGRect(x: 0, y: 0, width: w, height: horizon + 1), smooth: true)
            RetroHDMath.drawImageTopDown(cg, seaImg, in: CGRect(x: 0, y: horizon, width: w, height: h - horizon), smooth: true)

            // Sparkling wave-facet golden sun reflection glints
            let sunX = w * 0.74
            cg.saveGState()
            cg.setBlendMode(.screen)
            var gr = RetroRNG(seed: 0x51E2_2A93)
            for i in 0..<190 {
                let f = pow(gr.nextUnit(), 1.65)
                let gy = horizon + 2 + CGFloat(f) * (h - horizon - 6)
                let spread = u * CGFloat(0.03 + f * 0.24)
                let gx = sunX + CGFloat(gr.nextUnit() - 0.5) * spread * 2.0 + CGFloat(sin(t * 1.4 + Double(i))) * u * 0.009
                let tw = 0.5 + 0.5 * sin(t * (2.8 + Double(i % 5) * 0.55) + Double(i) * 2.1)
                if tw < 0.32 { continue }
                let spark = (tw - 0.32) / 0.68
                let gw = u * CGFloat(0.005 + f * 0.022) * CGFloat(0.5 + spark * 0.7)
                let gh = max(0.7, CGFloat((0.55 + f * 0.95) * spark))
                cg.setFillColor(RetroHDMath.cgRGB255(255, 244, 198, spark * spark * (0.64 - f * 0.24)))
                cg.fillEllipse(in: CGRect(x: gx - gw, y: gy - gh, width: gw * 2, height: gh * 2))
            }
            cg.restoreGState()

            // Circling shark fin with soft foamy wake
            let finX = w * 0.19 + CGFloat(cos(t * 0.42)) * w * 0.08
            let finY = horizon + (h - horizon) * CGFloat(0.34 + sin(t * 0.42) * 0.07)
            if let wakeG = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(218, 248, 255, 0.34)), (1.0, RetroHDMath.cgRGB255(218, 248, 255, 0.0))]) {
                cg.saveGState()
                cg.translateBy(x: finX - u * 0.015, y: finY + 1)
                cg.scaleBy(x: 1.0, y: 0.22)
                cg.drawRadialGradient(wakeG, startCenter: .zero, startRadius: 1, endCenter: .zero, endRadius: u * 0.045, options: [.drawsBeforeStartLocation])
                cg.restoreGState()
            }
            cg.setFillColor(RetroHDMath.cgRGB255(22, 42, 64))
            cg.beginPath()
            cg.move(to: CGPoint(x: finX - u * 0.016, y: finY))
            cg.addQuadCurve(to: CGPoint(x: finX + u * 0.012, y: finY - u * 0.030), control: CGPoint(x: finX - u * 0.002, y: finY - u * 0.036))
            cg.addQuadCurve(to: CGPoint(x: finX + u * 0.015, y: finY), control: CGPoint(x: finX + u * 0.006, y: finY - u * 0.010))
            cg.closePath()
            cg.fillPath()

            let ix = w * 0.50, iy = horizon + (h - horizon) * 0.48
            let irx = w * 0.195, iry = (h - horizon) * 0.155

            // Animated rhythmic surf wash
            let surfPhase = 0.5 + 0.5 * sin(t * 1.4)
            cg.setStrokeColor(RetroHDMath.cgRGB255(240, 252, 255, 0.22 + surfPhase * 0.18))
            cg.setLineWidth(max(1.5, u * 0.004))
            cg.strokeEllipse(in: CGRect(x: ix - irx * CGFloat(1.03 + surfPhase * 0.035), y: iy + iry * 0.05 - iry * CGFloat(1.05 + surfPhase * 0.045), width: irx * 2 * CGFloat(1.03 + surfPhase * 0.035), height: iry * 2 * CGFloat(1.05 + surfPhase * 0.045)))

            // Thatched palm-leaf shelter
            let hx = ix + irx * 0.36, hy = iy - iry * 0.18
            cg.setFillColor(RetroHDMath.cgRGB255(44, 30, 12, 0.28))
            cg.fillEllipse(in: CGRect(x: hx - u * 0.080, y: hy - u * 0.014, width: u * 0.136, height: u * 0.040))
            cg.setStrokeColor(RetroHDMath.cgRGB255(92, 57, 26))
            cg.setLineWidth(max(2.5, u * 0.0085))
            cg.setLineCap(.round)
            cg.move(to: CGPoint(x: hx - u * 0.044, y: hy)); cg.addLine(to: CGPoint(x: hx - u * 0.048, y: hy - u * 0.068))
            cg.move(to: CGPoint(x: hx + u * 0.038, y: hy + u * 0.004)); cg.addLine(to: CGPoint(x: hx + u * 0.036, y: hy - u * 0.052))
            cg.move(to: CGPoint(x: hx - u * 0.006, y: hy - u * 0.012)); cg.addLine(to: CGPoint(x: hx - u * 0.008, y: hy - u * 0.060))
            cg.strokePath()

            let roofP = CGMutablePath()
            roofP.move(to: CGPoint(x: hx - u * 0.072, y: hy - u * 0.070))
            roofP.addLine(to: CGPoint(x: hx + u * 0.062, y: hy - u * 0.050))
            roofP.addLine(to: CGPoint(x: hx + u * 0.050, y: hy - u * 0.026))
            roofP.addLine(to: CGPoint(x: hx - u * 0.058, y: hy - u * 0.042))
            roofP.closeSubpath()
            cg.saveGState()
            cg.addPath(roofP); cg.clip()
            if let rg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(226, 194, 114)), (0.55, RetroHDMath.cgRGB255(182, 136, 60)), (1.0, RetroHDMath.cgRGB255(110, 75, 28))]) {
                cg.drawLinearGradient(rg, start: CGPoint(x: hx, y: hy - u * 0.095), end: CGPoint(x: hx, y: hy - u * 0.025), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()

            // Campfire + warm glow + rising smoke
            let fx = ix + irx * 0.14, fy = iy + iry * 0.18
            let flick = CGFloat(0.86 + 0.14 * sin(t * 14.0))
            if let fg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255, 198, 72, 0.48)), (1.0, RetroHDMath.cgRGB255(255, 110, 20, 0.0))]) {
                cg.drawRadialGradient(fg, startCenter: CGPoint(x: fx, y: fy), startRadius: 1, endCenter: CGPoint(x: fx, y: fy), endRadius: u * 0.085 * flick, options: [.drawsBeforeStartLocation])
            }
            cg.setFillColor(RetroHDMath.cgRGB255(84, 76, 68))
            for st in 0..<7 {
                let a = (Double(st) / 7.0) * .pi * 2.0
                cg.fillEllipse(in: CGRect(x: fx + CGFloat(cos(a)) * u * 0.016 - u * 0.005, y: fy + CGFloat(sin(a)) * u * 0.007 - u * 0.0035, width: u * 0.010, height: u * 0.007))
            }
            cg.setFillColor(RetroHDMath.cgRGB255(255, 104, 20))
            cg.fillEllipse(in: CGRect(x: fx - u * 0.009, y: fy - u * 0.029 * flick, width: u * 0.018, height: u * 0.034 * flick))
            cg.setFillColor(RetroHDMath.cgRGB255(255, 242, 136))
            cg.fillEllipse(in: CGRect(x: fx - u * 0.0045, y: fy - u * 0.019 * flick, width: u * 0.009, height: u * 0.020 * flick))
            for s in 0..<6 {
                let sp = (t * 0.32 + Double(s) * 0.166).truncatingRemainder(dividingBy: 1.0)
                let sx = fx + CGFloat(sin(t * 1.8 + Double(s) * 1.4)) * u * 0.016 + CGFloat(sp) * u * 0.036
                let sy = fy - u * 0.024 - CGFloat(sp) * u * 0.14
                let sr = u * CGFloat(0.005 + sp * 0.018)
                cg.setFillColor(RetroHDMath.cgRGB255(232, 238, 246, (1.0 - sp) * 0.24))
                cg.fillEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
            }

            // Lush swaying coconut palm
            let sway = CGFloat(sin(t * 1.25)) * u * 0.016
            let pbx = ix - irx * 0.34, pby = iy - iry * 0.12
            let ptx = pbx - u * 0.048 + sway, pty = pby - u * 0.255
            cg.setFillColor(RetroHDMath.cgRGB255(44, 32, 12, 0.26))
            cg.fillEllipse(in: CGRect(x: pbx - u * 0.100, y: pby - u * 0.005, width: u * 0.136, height: u * 0.030))
            cg.setLineCap(.butt)
            for seg in 0..<18 {
                let f0 = CGFloat(seg) / 18.0, f1 = CGFloat(seg + 1) / 18.0
                let x0 = pbx + (ptx - pbx) * f0 - CGFloat(sin(Double(f0) * .pi)) * u * 0.032
                let y0 = pby + (pty - pby) * f0
                let x1 = pbx + (ptx - pbx) * f1 - CGFloat(sin(Double(f1) * .pi)) * u * 0.032
                let y1 = pby + (pty - pby) * f1
                cg.setStrokeColor(seg % 2 == 0 ? RetroHDMath.cgRGB255(142, 95, 54) : RetroHDMath.cgRGB255(112, 72, 38))
                cg.setLineWidth(u * (0.022 - f0 * 0.011))
                cg.move(to: CGPoint(x: x0, y: y0)); cg.addLine(to: CGPoint(x: x1, y: y1)); cg.strokePath()
            }
            cg.setFillColor(RetroHDMath.cgRGB255(94, 58, 26))
            for (cxo, cyo) in [(CGFloat(-0.009), CGFloat(0.010)), (0.009, 0.012), (0.0, 0.018)] {
                let cr = u * 0.0095
                cg.fillEllipse(in: CGRect(x: ptx + u * cxo - cr, y: pty + u * cyo - cr, width: cr * 2, height: cr * 2))
            }

            let frondSpecs: [(Double, CGFloat, Bool)] = [
                (-2.68, 0.148, true), (-2.18, 0.168, true), (-1.48, 0.155, true), (-0.78, 0.166, true),
                (-2.42, 0.162, false), (-1.78, 0.150, false), (-0.35, 0.168, false), (0.28, 0.158, false), (0.72, 0.138, false)
            ]
            for (fi, fs) in frondSpecs.enumerated() {
                let a = fs.0 + sin(t * 1.5 + Double(fi)) * 0.055
                let len = u * fs.1
                let cx2 = ptx + CGFloat(cos(a)) * len * 0.56
                let cy2 = pty + CGFloat(sin(a)) * len * 0.50 - u * 0.036
                let ex = ptx + CGFloat(cos(a)) * len
                let ey = pty + CGFloat(sin(a)) * len * 0.48 + u * 0.062
                cg.setStrokeColor(fs.2 ? RetroHDMath.cgRGB255(34, 112, 46) : RetroHDMath.cgRGB255(68, 168, 66))
                cg.setLineWidth(max(1.8, u * 0.0065))
                cg.setLineCap(.round)
                cg.move(to: CGPoint(x: ptx, y: pty))
                cg.addQuadCurve(to: CGPoint(x: ex, y: ey), control: CGPoint(x: cx2, y: cy2))
                cg.strokePath()
                for lf in 1...13 {
                    let u0 = CGFloat(lf) / 14.0, inv = 1.0 - u0
                    let lx = inv * inv * ptx + 2 * inv * u0 * cx2 + u0 * u0 * ex
                    let ly = inv * inv * pty + 2 * inv * u0 * cy2 + u0 * u0 * ey
                    let leafLen = u * CGFloat(0.012 + sin(Double(u0) * .pi) * 0.028)
                    let dirX = CGFloat(cos(a)) * 0.35
                    cg.setFillColor(fs.2 ? RetroHDMath.cgRGB255(30, 94, 38) : (u0 > 0.5 ? RetroHDMath.cgRGB255(92, 186, 74) : RetroHDMath.cgRGB255(50, 136, 54)))
                    cg.beginPath()
                    cg.move(to: CGPoint(x: lx - 1.2, y: ly))
                    cg.addQuadCurve(to: CGPoint(x: lx + dirX * leafLen, y: ly + leafLen), control: CGPoint(x: lx + dirX * leafLen * 0.6, y: ly + leafLen * 0.6))
                    cg.addQuadCurve(to: CGPoint(x: lx + 1.5, y: ly), control: CGPoint(x: lx + 1.5, y: ly + leafLen * 0.45))
                    cg.closePath()
                    cg.fillPath()
                }
            }

            // Articulated shaded Johnny Castaway
            let jx = ix - irx * 0.05 + CGFloat(sin(t * 0.55)) * irx * 0.24
            let jy = iy + iry * 0.06
            let jh = u * 0.072
            cg.setFillColor(RetroHDMath.cgRGB255(38, 28, 12, 0.32))
            cg.fillEllipse(in: CGRect(x: jx - jh * 0.26, y: jy + jh * 0.06, width: jh * 0.52, height: jh * 0.16))
            let step = CGFloat(sin(t * 4.5)) * jh * 0.12
            cg.setStrokeColor(RetroHDMath.cgRGB255(212, 152, 106))
            cg.setLineWidth(max(2, jh * 0.095))
            cg.setLineCap(.round)
            cg.move(to: CGPoint(x: jx - jh * 0.06, y: jy - jh * 0.22)); cg.addLine(to: CGPoint(x: jx - jh * 0.08 + step, y: jy + jh * 0.10))
            cg.move(to: CGPoint(x: jx + jh * 0.06, y: jy - jh * 0.22)); cg.addLine(to: CGPoint(x: jx + jh * 0.08 - step, y: jy + jh * 0.10))
            cg.strokePath()
            cg.setFillColor(RetroHDMath.cgRGB255(236, 234, 224))
            cg.fill(CGRect(x: jx - jh * 0.14, y: jy - jh * 0.34, width: jh * 0.28, height: jh * 0.16))
            cg.setFillColor(RetroHDMath.cgRGB255(200, 60, 52))
            cg.addPath(CGPath(roundedRect: CGRect(x: jx - jh * 0.15, y: jy - jh * 0.66, width: jh * 0.30, height: jh * 0.36), cornerWidth: jh * 0.06, cornerHeight: jh * 0.06, transform: nil))
            cg.fillPath()
            let wave = CGFloat(sin(t * 6.0) * 0.45)
            cg.setStrokeColor(RetroHDMath.cgRGB255(224, 162, 114))
            cg.move(to: CGPoint(x: jx - jh * 0.14, y: jy - jh * 0.58)); cg.addLine(to: CGPoint(x: jx - jh * 0.34, y: jy - jh * (0.82 + wave * 0.2)))
            cg.move(to: CGPoint(x: jx + jh * 0.14, y: jy - jh * 0.58)); cg.addLine(to: CGPoint(x: jx + jh * 0.34, y: jy - jh * (0.78 - wave * 0.2)))
            cg.strokePath()
            cg.setFillColor(RetroHDMath.cgRGB255(232, 172, 122))
            cg.fillEllipse(in: CGRect(x: jx - jh * 0.15, y: jy - jh * 0.95, width: jh * 0.30, height: jh * 0.30))
            cg.setFillColor(RetroHDMath.cgRGB255(224, 180, 68))
            cg.addArc(center: CGPoint(x: jx, y: jy - jh * 0.84), radius: jh * 0.15, startAngle: .pi, endAngle: 0, clockwise: false)
            cg.fillPath()

            // Soaring seagulls
            cg.setStrokeColor(RetroHDMath.cgRGB255(28, 42, 66, 0.72))
            cg.setLineWidth(max(1.2, u * 0.0024))
            for g in 0..<4 {
                let rawGx = (t * 0.036 + Double(g) * 0.24).truncatingRemainder(dividingBy: 1.2)
                let gx = CGFloat((rawGx < 0 ? rawGx + 1.2 : rawGx) - 0.1) * w
                let gy = horizon * CGFloat(0.24 + Double(g) * 0.11) + CGFloat(sin(t * 1.8 + Double(g))) * u * 0.015
                let wing = CGFloat(sin(t * 5.2 + Double(g) * 1.9)) * u * 0.012
                cg.move(to: CGPoint(x: gx - u * 0.020, y: gy - wing))
                cg.addQuadCurve(to: CGPoint(x: gx, y: gy), control: CGPoint(x: gx - u * 0.009, y: gy - u * 0.007))
                cg.addQuadCurve(to: CGPoint(x: gx + u * 0.020, y: gy - wing), control: CGPoint(x: gx + u * 0.009, y: gy - u * 0.007))
            }
            cg.strokePath()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 3. Hi-Def Window Rain

    private static func getRainBokehImage() -> CGImage? {
        cacheLock.lock()
        if let existing = rainBokehImg { cacheLock.unlock(); return existing }
        cacheLock.unlock()

        let rw = 640, rh = 360
        guard let cg = RetroHDMath.makeBitmapContext(width: rw, height: rh) else { return nil }
        cg.translateBy(x: 0, y: CGFloat(rh))
        cg.scaleBy(x: 1, y: -1)
        let w = CGFloat(rw), h = CGFloat(rh), u = min(w, h)
        if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(8, 18, 36)), (0.55, RetroHDMath.cgRGB255(17, 27, 48)), (1.0, RetroHDMath.cgRGB255(10, 14, 24))]) {
            cg.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        }
        let cols: [(Int, Int, Int)] = [(255,198,92),(255,114,72),(86,210,255),(255,240,188),(238,86,146),(98,232,184)]
        var r = RetroRNG(seed: 0x2A14_B0CE)
        for i in 0..<48 {
            let bx = CGFloat(r.nextUnit()) * w, by = h * CGFloat(0.12 + r.nextUnit() * 0.82)
            let br = u * CGFloat(0.022 + r.nextUnit() * 0.075)
            let c = cols[i % cols.count]
            let a = 0.14 + r.nextUnit() * 0.28
            if let g = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(c.0, c.1, c.2, a * 0.95)), (0.76, RetroHDMath.cgRGB255(c.0, c.1, c.2, a * 0.65)), (1.0, RetroHDMath.cgRGB255(c.0, c.1, c.2, 0.0))]) {
                cg.drawRadialGradient(g, startCenter: CGPoint(x: bx, y: by), startRadius: br * 0.1, endCenter: CGPoint(x: bx, y: by), endRadius: br, options: [.drawsBeforeStartLocation])
            }
        }
        guard let img = cg.makeImage() else { return nil }
        cacheLock.lock(); rainBokehImg = img; cacheLock.unlock()
        return img
    }

    private static func drawWindowRain(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        guard let bokeh = getRainBokehImage() else { return }
        let t = elapsed * 11.0
        let w = size.width, h = size.height, u = min(w, h), dMul = density.scaleFactor

        ctx.withCGContext { cg in
            RetroHDMath.drawImageTopDown(cg, bokeh, in: CGRect(origin: .zero, size: size), smooth: true)
            var r = RetroRNG(seed: 0x2A14_61A5)
            for _ in 0..<Int(round(90.0 * dMul)) {
                let bx = CGFloat(r.nextUnit()) * w, by = CGFloat(r.nextUnit()) * h
                let br = u * CGFloat(0.002 + r.nextUnit() * 0.0055)
                cg.setFillColor(RetroHDMath.cgRGB255(180, 215, 245, 0.24))
                cg.fillEllipse(in: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2))
                cg.setFillColor(RetroHDMath.cgRGBA(1, 1, 1, 0.55))
                let sr = br * 0.32
                cg.fillEllipse(in: CGRect(x: bx - br * 0.3 - sr, y: by - br * 0.3 - sr, width: sr * 2, height: sr * 2))
            }
            for i in 0..<Int(round(28.0 * dMul)) {
                let x0 = CGFloat(r.nextUnit()) * w
                let spd = 0.08 + r.nextUnit() * 0.14
                let rawProg = (t * spd + r.nextUnit()).truncatingRemainder(dividingBy: 1.15)
                let prog = rawProg < 0 ? rawProg + 1.15 : rawProg
                let y = CGFloat(prog) * h
                let wobble = CGFloat(sin(prog * 14.0 + Double(i) * 2.1)) * u * 0.009
                let x = x0 + wobble
                let rad = u * CGFloat(0.0065 + Double(i % 4) * 0.0028)

                let trLen = u * 0.18
                cg.setStrokeColor(RetroHDMath.cgRGB255(205, 232, 255, 0.22))
                cg.setLineWidth(rad * 0.85)
                cg.setLineCap(.round)
                cg.move(to: CGPoint(x: x0, y: y - trLen))
                cg.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x - wobble * 0.5, y: y - trLen * 0.45))
                cg.strokePath()

                cg.setFillColor(RetroHDMath.cgRGB255(6, 12, 22, 0.48))
                cg.fillEllipse(in: CGRect(x: x + 1 - rad * 0.95, y: y + 2 - rad * 1.25, width: rad * 1.90, height: rad * 2.50))
                cg.saveGState()
                cg.addEllipse(in: CGRect(x: x - rad * 0.92, y: y - rad * 1.22, width: rad * 1.84, height: rad * 2.44))
                cg.clip()
                if let dg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255, 226, 175, 0.65)), (0.65, RetroHDMath.cgRGB255(130, 185, 235, 0.32)), (1.0, RetroHDMath.cgRGB255(24, 38, 58, 0.55))]) {
                    cg.drawRadialGradient(dg, startCenter: CGPoint(x: x, y: y + rad * 0.35), startRadius: rad * 0.1, endCenter: CGPoint(x: x, y: y), endRadius: rad * 1.25, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }
                cg.restoreGState()
                let sr = rad * 0.26
                cg.setFillColor(RetroHDMath.cgRGBA(1, 1, 1, 0.88))
                cg.fillEllipse(in: CGRect(x: x - rad * 0.28 - sr, y: y - rad * 0.36 - sr, width: sr * 2, height: sr * 2))
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 4. Hi-Def City Skyline & Starry Night

    private static func drawSkyline(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ pal: DisplayPalette, isStarryNight: Bool) {
        let t = elapsed * 10.0
        let w = size.width, h = size.height, u = min(w, h), waterY = h * 0.78

        ctx.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([
                (0.0, RetroHDMath.cgRGB255(3, 6, 20)),
                (0.58, RetroHDMath.cgRGB255(13, 22, 54)),
                (1.0, isStarryNight ? RetroHDMath.cgRGB255(28, 38, 80) : RetroHDMath.cgRGB255(46, 36, 76))
            ]) {
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: waterY), options: [])
            }
            var r = RetroRNG(seed: isStarryNight ? 0x57A8_2026 : 0xC177_2026)
            for i in 0..<(density == .low ? 65 : 135) {
                let sx = CGFloat(r.nextUnit()) * w, sy = CGFloat(r.nextUnit()) * waterY * 0.78
                let tw = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * 2.5 + Double(i) * 1.9))
                let sr = CGFloat(0.6 + Double(i % 3) * 0.45)
                cg.setFillColor(RetroHDMath.cgRGB255(225, 238, 255, tw * 0.88))
                cg.fillEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
            }

            let mx = w * 0.82, my = waterY * 0.22, mr = u * 0.052
            if let mg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255, 248, 212, 0.38)), (1.0, RetroHDMath.cgRGB255(180, 200, 255, 0.0))]) {
                cg.drawRadialGradient(mg, startCenter: CGPoint(x: mx, y: my), startRadius: mr * 0.3, endCenter: CGPoint(x: mx, y: my), endRadius: mr * 3.6, options: [.drawsBeforeStartLocation])
            }
            cg.setFillColor(RetroHDMath.cgRGB255(255, 248, 220))
            cg.fillEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2))

            var br = RetroRNG(seed: 0xB1D6_1995)
            cg.setFillColor(RetroHDMath.cgRGB255(11, 17, 38))
            for i in 0..<24 {
                let bw = w * CGFloat(0.04 + br.nextUnit() * 0.045), bh = waterY * CGFloat(0.24 + br.nextUnit() * 0.36)
                cg.fill(CGRect(x: (CGFloat(i) / 23.0) * w - bw * 0.4, y: waterY - bh, width: bw, height: bh))
            }

            let count = 16, slotW = w / CGFloat(count)
            let litColors = [RetroHDMath.cgRGB255(255,226,138), RetroHDMath.cgRGB255(255,208,102), RetroHDMath.cgRGB255(255,244,204), RetroHDMath.cgRGB255(155,226,255), RetroHDMath.cgRGB255(255,186,102)]
            var blds: [(CGFloat, CGFloat)] = []
            for i in 0..<count {
                let bw = slotW * CGFloat(0.78 + br.nextUnit() * 0.30), bh = waterY * CGFloat(0.26 + br.nextUnit() * 0.48)
                let bx = CGFloat(i) * slotW + (slotW - bw) * 0.5, by = waterY - bh
                blds.append((bx, bw))
                cg.saveGState()
                cg.clip(to: CGRect(x: bx, y: by, width: bw, height: bh))
                if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(24, 34, 61)), (0.45, RetroHDMath.cgRGB255(13, 20, 40)), (1.0, RetroHDMath.cgRGB255(6, 9, 20))]) {
                    cg.drawLinearGradient(bg, start: CGPoint(x: bx, y: by), end: CGPoint(x: bx + bw, y: waterY), options: [])
                }
                cg.restoreGState()
                cg.setFillColor(RetroHDMath.cgRGB255(130, 168, 224, 0.26))
                cg.fill(CGRect(x: bx, y: by, width: bw, height: 1.5))

                if bh > waterY * 0.56 {
                    let spX = bx + bw * 0.5
                    cg.setStrokeColor(RetroHDMath.cgRGB255(72, 88, 120)); cg.setLineWidth(1.5)
                    cg.move(to: CGPoint(x: spX, y: by)); cg.addLine(to: CGPoint(x: spX, y: by - u * 0.065)); cg.strokePath()
                    let blink = 0.3 + 0.7 * (0.5 + 0.5 * sin(t * 3.8 + Double(i)))
                    if let lg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255, 68, 52, blink)), (1.0, RetroHDMath.cgRGB255(255, 40, 30, 0.0))]) {
                        cg.drawRadialGradient(lg, startCenter: CGPoint(x: spX, y: by - u * 0.065), startRadius: 0.5, endCenter: CGPoint(x: spX, y: by - u * 0.065), endRadius: u * 0.022, options: [.drawsBeforeStartLocation])
                    }
                }

                let wCols = max(3, Int(bw / max(7, u * 0.015)))
                let wRows = max(4, Int(bh / max(9, u * 0.020)))
                let padX = bw * 0.14, padY = bh * 0.06
                let cellW = (bw - padX * 2) / CGFloat(wCols), cellH = (bh - padY * 2) / CGFloat(wRows)
                for wr in 0..<wRows {
                    for wc in 0..<wCols {
                        let hashV = ((i * 73 + wr * 31 + wc * 17) ^ Int(t * 0.25 + Double(i + wr) * 0.7)) & 15
                        if hashV < 9 {
                            cg.setFillColor(litColors[(i + wr * 3 + wc) % litColors.count])
                            cg.fill(CGRect(x: bx + padX + CGFloat(wc) * cellW + 1, y: by + padY + CGFloat(wr) * cellH + 1, width: max(2, cellW * 0.62), height: max(2, cellH * 0.52)))
                        }
                    }
                }
            }

            if let wg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(11, 21, 48)), (1.0, RetroHDMath.cgRGB255(3, 6, 15))]) {
                cg.saveGState()
                cg.clip(to: CGRect(x: 0, y: waterY, width: w, height: h - waterY))
                cg.drawLinearGradient(wg, start: CGPoint(x: 0, y: waterY), end: CGPoint(x: 0, y: h), options: [])
                cg.restoreGState()
            }
            for (i, b) in blds.enumerated() {
                for strip in 0..<14 {
                    let sf = Double(strip) / 13.0
                    let ry = waterY + 3 + CGFloat(sf) * (h - waterY - 4)
                    let shift = CGFloat(sin(t * 2.4 + Double(strip) * 0.9 + Double(i))) * u * CGFloat(0.006 + sf * 0.014)
                    cg.setFillColor(RetroHDMath.cgRGB255(255, 214, 118, (1.0 - sf * 0.78) * 0.28))
                    cg.fill(CGRect(x: b.0 + b.1 * 0.16 + shift, y: ry, width: b.1 * 0.68, height: max(1.2, (h - waterY) / 28.0)))
                }
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 5. Hi-Def Starfield & Warp Drive

    private static let hdStars: [(CGFloat, CGFloat, Double, (Int, Int, Int), Double)] = {
        var r = RetroRNG(seed: 0x5EED_2026)
        let temps = [(182,214,255),(225,238,255),(255,255,255),(255,242,208),(255,216,168)]
        return (0..<620).map { i in
            var x = r.nextUnit() * 2 - 1, y = r.nextUnit() * 2 - 1
            if hypot(x, y) < 0.08 { let a = r.nextUnit() * .pi * 2; x = cos(a) * 0.1; y = sin(a) * 0.1 }
            return (CGFloat(x), CGFloat(y), r.nextUnit(), temps[i % temps.count], 0.7 + r.nextUnit() * 0.6)
        }
    }()

    private static func drawStarfield(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ pal: DisplayPalette, isWarp: Bool) {
        let w = size.width, h = size.height, u = min(w, h)
        let cx = w * 0.5, cy = h * 0.5, sx = w * 0.54, sy = h * 0.54
        let rawP = elapsed.truncatingRemainder(dividingBy: 1.0)
        let progress = rawP < 0 ? rawP + 1.0 : rawP
        let count = density == .low ? 240 : (density == .high ? 600 : 420)

        ctx.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(5, 9, 20)), (0.55, RetroHDMath.cgRGB255(2, 4, 10)), (1.0, RetroHDMath.cgRGB255(0, 1, 3))]) {
                cg.drawRadialGradient(bg, startCenter: CGPoint(x: cx, y: cy), startRadius: u * 0.05, endCenter: CGPoint(x: cx, y: cy), endRadius: max(w, h) * 0.8, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.saveGState()
            cg.setBlendMode(.plusLighter)
            let trail = isWarp ? 0.048 : 0.006
            for i in 0..<count {
                let st = hdStars[i]
                let rawZ = 1.0 - (st.2 + progress).truncatingRemainder(dividingBy: 1.0)
                let z = max(0.012, rawZ)
                let px = cx + (st.0 * sx) / CGFloat(z), py = cy + (st.1 * sy) / CGFloat(z)
                if px < -24 || px > w + 24 || py < -24 || py > h + 24 { continue }
                let bright = RetroHDMath.clamp(1.15 - z * 1.05, 0.08, 1.0)
                let (cr, cgC, cb) = st.3
                if isWarp {
                    let tz = min(1.0, rawZ + trail)
                    let tx = cx + (st.0 * sx) / CGFloat(tz), ty = cy + (st.1 * sy) / CGFloat(tz)
                    cg.setStrokeColor(RetroHDMath.cgRGB255(cr, cgC, cb, bright * 0.85))
                    cg.setLineWidth(max(1.0, CGFloat((1.0 - z) * 3.2 * st.4)))
                    cg.setLineCap(.round)
                    cg.move(to: CGPoint(x: tx, y: ty)); cg.addLine(to: CGPoint(x: px, y: py)); cg.strokePath()
                } else {
                    let rad = max(0.8, CGFloat((1.0 - z) * 2.8 * st.4) * (u / 720.0))
                    if z < 0.42, let halo = RetroHDMath.makeLinearGradient([
                        (0.0, RetroHDMath.cgRGBA(1, 1, 1, bright * 0.92)),
                        (0.35, RetroHDMath.cgRGB255(cr, cgC, cb, bright * 0.36)),
                        (1.0, RetroHDMath.cgRGB255(cr, cgC, cb, 0.0))
                    ]) {
                        cg.drawRadialGradient(halo, startCenter: CGPoint(x: px, y: py), startRadius: 0, endCenter: CGPoint(x: px, y: py), endRadius: rad * 3.6, options: [])
                    } else {
                        cg.setFillColor(RetroHDMath.cgRGB255(cr, cgC, cb, bright))
                        cg.fillEllipse(in: CGRect(x: px - rad, y: py - rad, width: rad * 2, height: rad * 2))
                    }
                }
            }
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 6. Hi-Def Fireworks

    private static func drawFireworks(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let t = elapsed * 11.0, w = size.width, h = size.height, u = min(w, h), waterY = h * 0.84
        let bursts = density == .low ? 4 : (density == .high ? 8 : 6)
        let sparks = density == .low ? 36 : 56

        ctx.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(2, 4, 13)), (0.75, RetroHDMath.cgRGB255(7, 12, 34)), (1.0, RetroHDMath.cgRGB255(15, 25, 56))]) {
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: waterY), options: [])
            }
            if let sea = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(8, 18, 40)), (1.0, RetroHDMath.cgRGB255(2, 5, 12))]) {
                cg.saveGState(); cg.clip(to: CGRect(x: 0, y: waterY, width: w, height: h - waterY))
                cg.drawLinearGradient(sea, start: CGPoint(x: 0, y: waterY), end: CGPoint(x: 0, y: h), options: [])
                cg.restoreGState()
            }

            cg.saveGState()
            cg.setBlendMode(.plusLighter)
            for b in 0..<bursts {
                let period = 2.4 + Double(b % 3) * 0.55
                let local = (t + Double(b) * 1.23).truncatingRemainder(dividingBy: period)
                let cycle = Int((t + Double(b) * 1.23) / period)
                var r = RetroRNG(seed: UInt64(bitPattern: Int64(cycle * 7919 + b * 271 + 1995)))
                let tx = CGFloat(0.14 + r.nextUnit() * 0.72) * w, ty = CGFloat(0.14 + r.nextUnit() * 0.40) * h
                let hue = floor(r.nextUnit() * 360.0)

                if local < 0.58 {
                    let f = CGFloat(local / 0.58)
                    let ry = waterY * (1 - f) + ty * f
                    cg.setStrokeColor(RetroHDMath.cgRGB255(255, 232, 168, 0.90))
                    cg.setLineWidth(max(2, u * 0.004))
                    cg.move(to: CGPoint(x: tx, y: ry + u * 0.08)); cg.addLine(to: CGPoint(x: tx, y: ry)); cg.strokePath()
                } else {
                    let age = local - 0.58, dur = period - 0.58, fade = RetroHDMath.clamp(1.0 - age / dur, 0, 1)
                    if age < 0.4, let fg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgHSLA(hue, 0.95, 0.80, (1 - age / 0.4) * 0.44)), (1.0, RetroHDMath.cgHSLA(hue, 0.95, 0.55, 0.0))]) {
                        cg.drawRadialGradient(fg, startCenter: CGPoint(x: tx, y: ty), startRadius: 0, endCenter: CGPoint(x: tx, y: ty), endRadius: u * 0.26, options: [])
                    }
                    if let refG = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgHSLA(hue, 0.95, 0.65, fade * 0.24)), (1.0, RetroHDMath.cgHSLA(hue, 0.95, 0.50, 0.0))]) {
                        cg.saveGState()
                        cg.translateBy(x: tx, y: waterY + (h - waterY) * 0.45)
                        cg.scaleBy(x: 1.0, y: ((h - waterY) * 0.42) / max(1, u * 0.22))
                        cg.drawRadialGradient(refG, startCenter: .zero, startRadius: 2, endCenter: .zero, endRadius: u * 0.22, options: [.drawsBeforeStartLocation])
                        cg.restoreGState()
                    }
                    cg.setLineCap(.round)
                    for s in 0..<sparks {
                        let ang = (Double(s) / Double(sparks)) * .pi * 2.0 + (r.nextUnit() - 0.5) * 0.16
                        let spd = (0.12 + r.nextUnit() * 0.22) * Double(u)
                        let drag = 1.0 - exp(-age * 2.1)
                        let prevAge = max(0.0, age - 0.09)
                        let prevDrag = 1.0 - exp(-prevAge * 2.1)
                        let sx = tx + CGFloat(cos(ang) * spd * drag), sy = ty + CGFloat(sin(ang) * spd * drag + age * age * Double(u) * 0.11)
                        let px = tx + CGFloat(cos(ang) * spd * prevDrag), py = ty + CGFloat(sin(ang) * spd * prevDrag + prevAge * prevAge * Double(u) * 0.11)
                        let spHue = (hue + Double((s % 3) * 24)).truncatingRemainder(dividingBy: 360.0)
                        cg.setStrokeColor(RetroHDMath.cgHSLA(spHue, 0.98, 0.58 + fade * 0.34, fade * 0.88))
                        cg.setLineWidth(max(1.3, CGFloat(1.2 + fade * 1.8) * (u / 720.0)))
                        cg.move(to: CGPoint(x: px, y: py)); cg.addLine(to: CGPoint(x: sx, y: sy)); cg.strokePath()
                        let sr = max(1.1, CGFloat(fade * 2.2))
                        cg.setFillColor(RetroHDMath.cgRGB255(255, 255, 240, fade * 0.95))
                        cg.fillEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
                    }
                }
            }
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 7. Hi-Def Flying Apples (glossy 3D rainbow glass Apple emblems)

    private static let hdApples: [(CGFloat, CGFloat, Double, CGFloat)] = {
        var r = RetroRNG(seed: 0xA991_E202)
        return (0..<64).map { _ in
            var x = r.nextUnit() * 2 - 1, y = r.nextUnit() * 2 - 1
            if hypot(x, y) < 0.14 { let a = r.nextUnit() * .pi * 2; x = cos(a) * 0.18; y = sin(a) * 0.18 }
            return (CGFloat(x), CGFloat(y), r.nextUnit(), CGFloat((r.nextUnit() - 0.5) * 0.4))
        }
    }()

    private static func applePath(_ s: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: -s * 0.52))
        p.addCurve(to: CGPoint(x: s * 0.70, y: -s * 0.04), control1: CGPoint(x: s * 0.30, y: -s * 0.68), control2: CGPoint(x: s * 0.72, y: -s * 0.44))
        p.addCurve(to: CGPoint(x: s * 0.68, y: s * 0.38), control1: CGPoint(x: s * 0.50, y: -s * 0.02), control2: CGPoint(x: s * 0.48, y: s * 0.32))
        p.addCurve(to: CGPoint(x: s * 0.16, y: s * 0.78), control1: CGPoint(x: s * 0.58, y: s * 0.70), control2: CGPoint(x: s * 0.36, y: s * 0.86))
        p.addCurve(to: CGPoint(x: -s * 0.16, y: s * 0.78), control1: CGPoint(x: s * 0.06, y: s * 0.74), control2: CGPoint(x: -s * 0.06, y: s * 0.74))
        p.addCurve(to: CGPoint(x: -s * 0.72, y: s * 0.18), control1: CGPoint(x: -s * 0.38, y: s * 0.86), control2: CGPoint(x: -s * 0.64, y: s * 0.64))
        p.addCurve(to: CGPoint(x: 0, y: -s * 0.52), control1: CGPoint(x: -s * 0.78, y: -s * 0.32), control2: CGPoint(x: -s * 0.44, y: -s * 0.68))
        p.closeSubpath()
        return p
    }

    private static func drawFlyingApples(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let w = size.width, h = size.height, u = min(w, h)
        let cx = w * 0.5, cy = h * 0.5, sx = w * 0.52, sy = h * 0.52
        let rawP = elapsed.truncatingRemainder(dividingBy: 1.0)
        let progress = rawP < 0 ? rawP + 1.0 : rawP
        let count = density == .low ? 24 : (density == .high ? 64 : 44)
        let stripes = [RetroHDMath.cgRGB255(97,187,70), RetroHDMath.cgRGB255(253,184,39), RetroHDMath.cgRGB255(245,130,31), RetroHDMath.cgRGB255(224,58,62), RetroHDMath.cgRGB255(150,61,151), RetroHDMath.cgRGB255(0,157,220)]

        var items: [(Int, Double)] = []
        items.reserveCapacity(count)
        for i in 0..<count {
            let z = max(0.04, 1.0 - (hdApples[i].2 + progress).truncatingRemainder(dividingBy: 1.0))
            items.append((i, z))
        }
        items.sort { $0.1 > $1.1 }

        ctx.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(11, 20, 44)), (0.55, RetroHDMath.cgRGB255(4, 8, 20)), (1.0, RetroHDMath.cgRGB255(1, 2, 8))]) {
                cg.drawRadialGradient(bg, startCenter: CGPoint(x: cx, y: cy), startRadius: 0, endCenter: CGPoint(x: cx, y: cy), endRadius: max(w, h) * 0.75, options: [.drawsAfterEndLocation])
            }
            for (idx, z) in items {
                let a = hdApples[idx]
                let p = CGFloat(1.0 / z)
                let px = cx + a.0 * sx * p, py = cy + a.1 * sy * p
                let rad = max(6, u * 0.036 * p)
                if px + rad * 1.5 < 0 || px - rad * 1.5 > w || py + rad * 1.5 < 0 || py - rad * 1.5 > h { continue }

                cg.saveGState()
                cg.setAlpha(CGFloat(RetroHDMath.clamp((1.0 - z) * 1.65, 0.08, 1.0)))
                cg.translateBy(x: px, y: py)
                cg.rotate(by: a.3 * CGFloat(1.0 - z))

                if let halo = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(180, 224, 255, 0.24)), (1.0, RetroHDMath.cgRGBA(0, 0, 0, 0))]) {
                    cg.drawRadialGradient(halo, startCenter: .zero, startRadius: rad * 0.2, endCenter: .zero, endRadius: rad * 1.35, options: [.drawsBeforeStartLocation])
                }
                cg.setFillColor(stripes[0])
                cg.beginPath()
                cg.move(to: CGPoint(x: rad * 0.04, y: -rad * 0.58))
                cg.addQuadCurve(to: CGPoint(x: rad * 0.40, y: -rad * 0.98), control: CGPoint(x: rad * 0.08, y: -rad * 0.96))
                cg.addQuadCurve(to: CGPoint(x: rad * 0.04, y: -rad * 0.58), control: CGPoint(x: rad * 0.36, y: -rad * 0.62))
                cg.fillPath()

                let ap = applePath(rad)
                cg.saveGState()
                cg.addPath(ap); cg.clip()
                let top = -rad * 0.65, bh = rad * 1.50
                for st in 0..<6 {
                    cg.setFillColor(stripes[st])
                    cg.fill(CGRect(x: -rad, y: top + (CGFloat(st) / 6.0) * bh, width: rad * 2, height: bh / 6.0 + 1))
                }
                if let gloss = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGBA(1, 1, 1, 0.52)), (0.35, RetroHDMath.cgRGBA(1, 1, 1, 0.12)), (0.70, RetroHDMath.cgRGBA(0, 0, 0, 0.06)), (1.0, RetroHDMath.cgRGBA(0, 0, 0, 0.45))]) {
                    cg.drawLinearGradient(gloss, start: CGPoint(x: -rad * 0.6, y: -rad * 0.7), end: CGPoint(x: rad * 0.5, y: rad * 0.8), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }
                cg.restoreGState()

                cg.setStrokeColor(RetroHDMath.cgRGBA(1, 1, 1, 0.36))
                cg.setLineWidth(max(0.8, rad * 0.04))
                cg.addPath(ap); cg.strokePath()
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 8. Hi-Def Mystify

    private static func drawMystify(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        let t = elapsed * 12.5, w = size.width, h = size.height, u = min(w, h)
        func bounce(_ v: Double) -> Double {
            let m = ((v.truncatingRemainder(dividingBy: 2.0)) + 2.0).truncatingRemainder(dividingBy: 2.0)
            return m > 1.0 ? 2.0 - m : m
        }
        let polys: [(Double, Double, [(Double, Double, Double, Double)])] = [
            (192, 14, [(0.13, 0.27, 0.31, 0.43), (0.71, 0.19, -0.37, 0.29), (0.83, 0.77, -0.27, -0.41), (0.22, 0.81, 0.41, -0.33)]),
            (318, 19, [(0.62, 0.12, -0.29, 0.44), (0.18, 0.64, 0.39, -0.28), (0.88, 0.42, -0.35, -0.31), (0.44, 0.88, 0.28, -0.37)])
        ]

        ctx.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(7, 11, 26)), (1.0, RetroHDMath.cgRGB255(1, 2, 7))]) {
                cg.drawRadialGradient(bg, startCenter: CGPoint(x: w * 0.5, y: h * 0.5), startRadius: 0, endCenter: CGPoint(x: w * 0.5, y: h * 0.5), endRadius: max(w, h) * 0.7, options: [.drawsAfterEndLocation])
            }
            cg.saveGState()
            cg.setBlendMode(.plusLighter)
            cg.setLineJoin(.round)
            for poly in polys {
                let baseHue = (poly.0 + t * poly.1).truncatingRemainder(dividingBy: 360.0)
                for tr in stride(from: 15, through: 0, by: -1) {
                    let tt = t - Double(tr) * 0.042
                    let f = 1.0 - Double(tr) / 16.0
                    let pts = poly.2.map { CGPoint(x: CGFloat(bounce($0.0 + tt * $0.2)) * w, y: CGFloat(bounce($0.1 + tt * $0.3)) * h) }
                    let hue = (baseHue + Double(tr) * 3.5).truncatingRemainder(dividingBy: 360.0)
                    let p = CGMutablePath()
                    p.addLines(between: pts); p.closeSubpath()

                    cg.setStrokeColor(RetroHDMath.cgHSLA(hue, 0.96, 0.62, f * f * 0.16))
                    cg.setLineWidth(max(4, u * 0.012 * CGFloat(f)))
                    cg.addPath(p); cg.strokePath()

                    cg.setStrokeColor(RetroHDMath.cgHSLA(hue, 1.0, 0.56 + f * 0.38, f * 0.86))
                    cg.setLineWidth(max(1.2, u * 0.0028 * CGFloat(0.4 + f * 0.8)))
                    cg.addPath(p); cg.strokePath()
                }
            }
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 9. Hi-Def Lightning Storm

    private static func getStormBackdrop() -> CGImage? {
        cacheLock.lock()
        if let img = stormBgImg { cacheLock.unlock(); return img }
        cacheLock.unlock()

        let rw = 520, rh = 292
        var words = [UInt32](repeating: 0, count: rw * rh)
        for y in 0..<rh {
            let ny = Double(y) / Double(rh)
            for x in 0..<rw {
                let nx = Double(x) / Double(rw)
                let cloud = RetroHDMath.fbm(nx * 4.8 + 1.3, ny * 3.8 + 0.5, octaves: 5)
                let ridge = RetroHDMath.ridgedFbm(nx * 7.5 + 3.2, ny * 6.0, octaves: 3)
                let cEnv = RetroHDMath.smoothstep(0.76, 0.14, ny)
                var R = 7.0 + cloud * 22.0 * cEnv + ridge * 10.0 * cEnv
                var G = 10.0 + cloud * 26.0 * cEnv + ridge * 14.0 * cEnv
                var B = 22.0 + cloud * 48.0 * cEnv + ridge * 24.0 * cEnv
                let m1 = 0.74 + (RetroHDMath.fbm(nx * 5.2 + 2.1, 0.8, octaves: 4) - 0.5) * 0.18
                let m2 = 0.83 + (RetroHDMath.fbm(nx * 8.4 + 6.7, 1.4, octaves: 3) - 0.5) * 0.12
                if ny > m1 { R = 8; G = 10; B = 18 }
                if ny > m2 { R = 4; G = 5; B = 10 }
                words[y * rw + x] = RetroPixelBuffer.rgba(Int(R), Int(G), Int(B))
            }
        }
        guard let img = RetroHDMath.makeImage(width: rw, height: rh, words: words, smooth: true) else { return nil }
        cacheLock.lock(); stormBgImg = img; cacheLock.unlock()
        return img
    }

    private static func drawLightning(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        guard let bg = getStormBackdrop() else { return }
        let t = elapsed * 11.5, w = size.width, h = size.height, u = min(w, h)

        ctx.withCGContext { cg in
            RetroHDMath.drawImageTopDown(cg, bg, in: CGRect(origin: .zero, size: size), smooth: true)
            cg.saveGState()
            cg.setBlendMode(.plusLighter)
            for b in 0..<2 {
                let period = 1.9 + Double(b) * 0.7
                let local = (t + Double(b) * 0.95).truncatingRemainder(dividingBy: period)
                let cycle = Int((t + Double(b) * 0.95) / period)
                if local > 0.95 { continue }
                let flicker = exp(-local * 2.2) * (0.72 + 0.28 * sin(local * 58.0))
                var r = RetroRNG(seed: UInt64(bitPattern: Int64(cycle * 9187 + b * 541 + 1995)))
                let bx0 = w * CGFloat(0.20 + r.nextUnit() * 0.60), by0 = h * CGFloat(0.04 + r.nextUnit() * 0.08)

                if let glow = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(205, 224, 255, flicker * 0.76)), (0.45, RetroHDMath.cgRGB255(116, 134, 240, flicker * 0.34)), (1.0, RetroHDMath.cgRGB255(40, 48, 120, 0.0))]) {
                    cg.drawRadialGradient(glow, startCenter: CGPoint(x: bx0, y: by0 + h * 0.14), startRadius: 4, endCenter: CGPoint(x: bx0, y: by0 + h * 0.20), endRadius: u * 0.72, options: [.drawsBeforeStartLocation])
                }

                func drawBolt(_ x: CGFloat, _ y: CGFloat, _ ang: Double, _ len: CGFloat, _ thick: CGFloat, _ depth: Int) {
                    guard depth > 0, len >= 14 else { return }
                    let steps = 8
                    var pts = [CGPoint(x: x, y: y)]
                    var cx = x, cy = y
                    for s in 1...steps {
                        let jitter = CGFloat(r.nextUnit() - 0.5) * len * 0.28
                        cx += CGFloat(cos(ang)) * (len / CGFloat(steps)) + CGFloat(cos(ang + 1.57)) * jitter
                        cy += CGFloat(sin(ang)) * (len / CGFloat(steps)) + CGFloat(sin(ang + 1.57)) * jitter
                        pts.append(CGPoint(x: cx, y: cy))
                        if depth > 1 && s > 2 && s < steps - 1 && r.nextUnit() > 0.58 {
                            drawBolt(cx, cy, ang + (r.nextUnit() > 0.5 ? 0.55 : -0.55) + (r.nextUnit() - 0.5) * 0.3, len * 0.56, thick * 0.55, depth - 1)
                        }
                    }
                    cg.setLineCap(.round); cg.setLineJoin(.round)
                    cg.setStrokeColor(RetroHDMath.cgRGB255(136, 174, 255, flicker * 0.42))
                    cg.setLineWidth(thick * 4.2); cg.addLines(between: pts); cg.strokePath()
                    cg.setStrokeColor(RetroHDMath.cgRGB255(240, 248, 255, flicker * 0.98))
                    cg.setLineWidth(max(1.2, thick)); cg.addLines(between: pts); cg.strokePath()
                }
                drawBolt(bx0, by0, .pi * 0.5 + (r.nextUnit() - 0.5) * 0.25, h * 0.78, max(2.6, u * 0.005), 3)
            }
            cg.restoreGState()

            cg.setStrokeColor(RetroHDMath.cgRGB255(182, 210, 244, 0.16))
            cg.setLineWidth(1)
            var rr = RetroRNG(seed: 0x5708A1)
            for _ in 0..<90 {
                let rx = CGFloat((rr.nextUnit() * Double(w) + t * 180.0).truncatingRemainder(dividingBy: Double(w + 60))) - 30
                let ry = CGFloat((rr.nextUnit() * Double(h) + t * 540.0).truncatingRemainder(dividingBy: Double(h + 60))) - 30
                cg.move(to: CGPoint(x: rx, y: ry)); cg.addLine(to: CGPoint(x: rx - 8, y: ry + 26))
            }
            cg.strokePath()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 10. Hi-Def Snowfall

    private static func drawSnowfall(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let t = elapsed * 8.5, w = size.width, h = size.height, u = min(w, h), dMul = density.scaleFactor

        ctx.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(5,11,28)), (0.50, RetroHDMath.cgRGB255(16,34,68)), (0.82, RetroHDMath.cgRGB255(28,52,90)), (1.0, RetroHDMath.cgRGB255(12,24,44))]) {
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            let mx = w * 0.76, my = h * 0.22
            if let mg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(232,244,255,0.78)), (0.25, RetroHDMath.cgRGB255(156,198,245,0.28)), (1.0, RetroHDMath.cgRGB255(60,100,160,0.0))]) {
                cg.drawRadialGradient(mg, startCenter: CGPoint(x: mx, y: my), startRadius: u * 0.015, endCenter: CGPoint(x: mx, y: my), endRadius: u * 0.34, options: [.drawsBeforeStartLocation])
            }

            cg.setFillColor(RetroHDMath.cgRGB255(22, 42, 74))
            cg.beginPath(); cg.move(to: CGPoint(x: 0, y: h))
            for x in 0...40 {
                let f = Double(x) / 40.0
                cg.addLine(to: CGPoint(x: CGFloat(f) * w, y: h * CGFloat(0.64 + sin(f * 5.2 + 1.1) * 0.06 + (RetroHDMath.fbm(f * 6.0, 1.5, octaves: 3) - 0.5) * 0.14)))
            }
            cg.addLine(to: CGPoint(x: w, y: h)); cg.closePath(); cg.fillPath()

            let hill = CGMutablePath()
            hill.move(to: CGPoint(x: 0, y: h))
            for x in 0...32 {
                let f = Double(x) / 32.0
                hill.addLine(to: CGPoint(x: CGFloat(f) * w, y: h * CGFloat(0.82 + sin(f * 4.4 + 0.5) * 0.035)))
            }
            hill.addLine(to: CGPoint(x: w, y: h)); hill.closeSubpath()
            cg.saveGState(); cg.addPath(hill); cg.clip()
            if let hg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(184,210,234)), (0.45, RetroHDMath.cgRGB255(124,158,194)), (1.0, RetroHDMath.cgRGB255(56,82,114))]) {
                cg.drawLinearGradient(hg, start: CGPoint(x: 0, y: h * 0.74), end: CGPoint(x: 0, y: h), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()

            var pr = RetroRNG(seed: 0x540F_2026)
            for i in 0..<24 {
                let tx = (CGFloat(i) / 23.0) * w + CGFloat(pr.nextUnit() - 0.5) * w * 0.03
                let th = h * CGFloat(0.14 + pr.nextUnit() * 0.18)
                let ty = h * CGFloat(0.85 + sin(Double(tx / w) * 4.4 + 0.5) * 0.03)
                let tw = th * 0.36
                let col = i % 3 == 0 ? RetroHDMath.cgRGB255(10, 24, 44) : RetroHDMath.cgRGB255(17, 36, 62)
                for tier in 0..<4 {
                    let yTop = ty - th * CGFloat(0.42 + Double(tier) * 0.20)
                    let yBot = ty - th * CGFloat(0.04 + Double(tier) * 0.18)
                    let wT = tw * CGFloat(1.0 - Double(tier) * 0.20)
                    cg.setFillColor(col)
                    cg.beginPath(); cg.move(to: CGPoint(x: tx, y: yTop)); cg.addLine(to: CGPoint(x: tx - wT, y: yBot)); cg.addLine(to: CGPoint(x: tx + wT, y: yBot)); cg.closePath(); cg.fillPath()
                    cg.setFillColor(RetroHDMath.cgRGB255(218, 236, 255, 0.34))
                    cg.beginPath(); cg.move(to: CGPoint(x: tx, y: yTop)); cg.addLine(to: CGPoint(x: tx - wT * 0.72, y: yTop + (yBot - yTop) * 0.38)); cg.addLine(to: CGPoint(x: tx + wT * 0.72, y: yTop + (yBot - yTop) * 0.38)); cg.closePath(); cg.fillPath()
                }
            }

            let cx = w * 0.34, cy = h * 0.81
            if let cgG = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,198,96,0.65)), (1.0, RetroHDMath.cgRGB255(255,150,40,0.0))]) {
                cg.drawRadialGradient(cgG, startCenter: CGPoint(x: cx, y: cy), startRadius: 2, endCenter: CGPoint(x: cx, y: cy), endRadius: u * 0.12, options: [.drawsBeforeStartLocation])
            }
            cg.setFillColor(RetroHDMath.cgRGB255(20, 26, 36)); cg.fill(CGRect(x: cx - u * 0.024, y: cy - u * 0.016, width: u * 0.048, height: u * 0.032))
            cg.setFillColor(RetroHDMath.cgRGB255(255, 214, 116))
            cg.fill(CGRect(x: cx - u * 0.012, y: cy - u * 0.008, width: u * 0.010, height: u * 0.011))
            cg.fill(CGRect(x: cx + u * 0.003, y: cy - u * 0.008, width: u * 0.010, height: u * 0.011))

            var sr = RetroRNG(seed: 0x540B_0CE4)
            let total = Int(round(180.0 * dMul))
            for i in 0..<total {
                let layer = Double(i) < Double(total) * 0.55 ? 0 : (Double(i) < Double(total) * 0.85 ? 1 : 2)
                let spd = layer == 0 ? 0.06 : (layer == 1 ? 0.11 : 0.19)
                let x0 = sr.nextUnit(), y0 = sr.nextUnit(), ph = sr.nextUnit() * .pi * 2.0
                let rawFx = (x0 + t * (0.02 + Double(layer) * 0.018) + sin(t * 1.1 + ph) * (0.014 + Double(layer) * 0.008)).truncatingRemainder(dividingBy: 1.08)
                let fx = (rawFx < 0 ? rawFx + 1.08 : rawFx) - 0.04
                let fy = (y0 + t * spd).truncatingRemainder(dividingBy: 1.08) - 0.04
                let rad = u * CGFloat(layer == 0 ? 0.0022 : (layer == 1 ? 0.0046 : 0.011))
                let px = CGFloat(fx) * w, py = CGFloat(fy) * h
                if layer == 2, let bg2 = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGBA(1,1,1,0.58)), (0.55, RetroHDMath.cgRGB255(220,238,255,0.28)), (1.0, RetroHDMath.cgRGB255(220,238,255,0.0))]) {
                    cg.drawRadialGradient(bg2, startCenter: CGPoint(x: px, y: py), startRadius: 0, endCenter: CGPoint(x: px, y: py), endRadius: rad, options: [])
                } else {
                    let rCl = max(1.0, rad)
                    cg.setFillColor(layer == 0 ? RetroHDMath.cgRGB255(204,226,250,0.54) : RetroHDMath.cgRGB255(244,250,255,0.86))
                    cg.fillEllipse(in: CGRect(x: px - rCl, y: py - rCl, width: rCl * 2, height: rCl * 2))
                }
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 11. Hi-Def Storm Rain / Hard Rain

    private static func drawStormRain(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ density: StarDensity, _ pal: DisplayPalette) {
        let t = elapsed * 12.5, w = size.width, h = size.height, u = min(w, h), dMul = density.scaleFactor

        ctx.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(5,12,24)), (0.45, RetroHDMath.cgRGB255(10,28,48)), (1.0, RetroHDMath.cgRGB255(4,13,24))]) {
                cg.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            for (px, py, rgb) in [(CGFloat(0.22), CGFloat(0.56), (255,186,84)), (0.54, 0.48, (84,196,245)), (0.80, 0.60, (245,112,148))] {
                if let g = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(rgb.0, rgb.1, rgb.2, 0.16)), (0.55, RetroHDMath.cgRGB255(rgb.0, rgb.1, rgb.2, 0.06)), (1.0, RetroHDMath.cgRGB255(rgb.0, rgb.1, rgb.2, 0.0))]) {
                    cg.saveGState(); cg.translateBy(x: w * px, y: h * py); cg.scaleBy(x: 1.0, y: 0.48)
                    cg.drawRadialGradient(g, startCenter: .zero, startRadius: 2, endCenter: .zero, endRadius: u * 0.42, options: [.drawsBeforeStartLocation])
                    cg.restoreGState()
                }
            }
            for i in 0..<Int(round(32.0 * dMul)) {
                let period = 1.6 + Double(i % 5) * 0.32
                let age = ((t + Double(i) * 0.41).truncatingRemainder(dividingBy: period)) / period
                let cycle = Int((t + Double(i) * 0.41) / period)
                var r = RetroRNG(seed: UInt64(bitPattern: Int64(cycle * 4099 + i * 193)))
                let rx = CGFloat(0.06 + r.nextUnit() * 0.88) * w
                let ry = CGFloat(0.28 + r.nextUnit() * 0.68) * h
                let persp = 0.4 + (Double(ry / h) - 0.25) * 0.85
                let maxR = u * CGFloat(0.045 + persp * 0.065)
                let fade = (1.0 - age) * (1.0 - age)
                for ring in 0..<2 {
                    let ra = RetroHDMath.clamp(age - Double(ring) * 0.18, 0, 1)
                    if ra <= 0.01 { continue }
                    let rad = CGFloat(ra) * maxR
                    cg.setStrokeColor(RetroHDMath.cgRGB255(182, 228, 255, fade * (ring == 0 ? 0.62 : 0.32)))
                    cg.setLineWidth(max(0.8, CGFloat((1.8 - ra) * persp)))
                    cg.strokeEllipse(in: CGRect(x: rx - rad, y: ry - rad * 0.34, width: rad * 2, height: rad * 0.68))
                }
                if age < 0.14 {
                    let sh = CGFloat((1.0 - age / 0.14) * persp) * u * 0.018
                    let sr = max(1.2, CGFloat(persp * 1.8))
                    cg.setFillColor(RetroHDMath.cgRGB255(232, 248, 255, 0.85))
                    cg.fillEllipse(in: CGRect(x: rx - sr, y: ry - sh - sr, width: sr * 2, height: sr * 2))
                }
            }
            var rr = RetroRNG(seed: 0x7A14_5708)
            cg.setStrokeColor(RetroHDMath.cgRGB255(188, 224, 255, 0.28))
            cg.setLineWidth(max(1, u * 0.0016))
            for _ in 0..<Int(round(130.0 * dMul)) {
                let span = Double(w + 80)
                let rawX = (rr.nextUnit() * Double(w) - t * 140.0).truncatingRemainder(dividingBy: span)
                let rx = CGFloat(rawX < 0 ? rawX + span : rawX) - 40
                let ry = CGFloat((rr.nextUnit() * Double(h) + t * 680.0).truncatingRemainder(dividingBy: Double(h + 80))) - 40
                cg.move(to: CGPoint(x: rx, y: ry)); cg.addLine(to: CGPoint(x: rx - 9, y: ry + 34))
            }
            cg.strokePath()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 12. Hi-Def Plus! 95 Space (Hubble Nebula + 3D Phong Saturn & Cassini Rings)

    private static func getHubbleBackdrop() -> CGImage? {
        cacheLock.lock()
        if let img = hubbleBgImg { cacheLock.unlock(); return img }
        cacheLock.unlock()

        let rw = 540, rh = 304
        var words = [UInt32](repeating: 0, count: rw * rh)
        for y in 0..<rh {
            let ny = Double(y) / Double(rh)
            for x in 0..<rw {
                let nx = Double(x) / Double(rw)
                let wx = nx * 3.4 + RetroHDMath.fbm(nx * 2.5, ny * 2.5, octaves: 3) * 0.9
                let wy = ny * 3.4 + RetroHDMath.fbm(nx * 2.5 + 4.1, ny * 2.5 + 2.3, octaves: 3) * 0.9
                let neb1 = RetroHDMath.smoothstep(0.36, 0.80, RetroHDMath.fbm(wx, wy, octaves: 5))
                let neb2 = RetroHDMath.smoothstep(0.42, 0.84, RetroHDMath.ridgedFbm(wx * 1.4 + 2.0, wy * 1.4, octaves: 4))
                let diag = exp(-pow((ny - 0.58 + (nx - 0.5) * 0.45) * 2.5, 2.0))
                let R = 3.0 + neb1 * 62.0 * diag + neb2 * 96.0 * diag
                let G = 5.0 + neb1 * 48.0 * diag + neb2 * 38.0 * diag
                let B = 14.0 + neb1 * 112.0 * diag + neb2 * 82.0 * diag
                words[y * rw + x] = RetroPixelBuffer.rgba(Int(R), Int(G), Int(B))
            }
        }
        guard let base = RetroHDMath.makeImage(width: rw, height: rh, words: words, smooth: true),
              let cg = RetroHDMath.makeBitmapContext(width: rw, height: rh) else { return nil }
        cg.translateBy(x: 0, y: CGFloat(rh)); cg.scaleBy(x: 1, y: -1)
        RetroHDMath.drawImageTopDown(cg, base, in: CGRect(x: 0, y: 0, width: rw, height: rh), smooth: false)
        var r = RetroRNG(seed: 0x910595)
        let cols = [RetroHDMath.cgRGB255(255,255,255), RetroHDMath.cgRGB255(204,224,255), RetroHDMath.cgRGB255(255,232,194), RetroHDMath.cgRGB255(168,204,255), RetroHDMath.cgRGB255(255,208,168)]
        for i in 0..<240 {
            cg.setAlpha(CGFloat(0.35 + r.nextUnit() * 0.65))
            cg.setFillColor(cols[i % cols.count])
            let sx = CGFloat(r.nextUnit()) * CGFloat(rw), sy = CGFloat(r.nextUnit()) * CGFloat(rh)
            let sr = CGFloat(0.5 + pow(r.nextUnit(), 3.0) * 1.8)
            cg.fillEllipse(in: CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2))
        }
        guard let img = cg.makeImage() else { return nil }
        cacheLock.lock(); hubbleBgImg = img; cacheLock.unlock()
        return img
    }

    private static func drawPlusSpace(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        guard let bg = getHubbleBackdrop() else { return }
        let t = elapsed * 6.5, w = size.width, h = size.height, u = min(w, h)
        let px = w * 0.54 + CGFloat(sin(t * 0.25)) * w * 0.03
        let py = h * 0.48 + CGFloat(cos(t * 0.20)) * h * 0.025
        let pr = u * 0.175
        let tilt: CGFloat = -0.34

        ctx.withCGContext { cg in
            RetroHDMath.drawImageTopDown(cg, bg, in: CGRect(origin: .zero, size: size), smooth: true)

            func drawRingHalf(isFront: Bool) {
                cg.saveGState()
                cg.translateBy(x: px, y: py); cg.rotate(by: tilt); cg.scaleBy(x: 1, y: 0.30)
                let start: CGFloat = isFront ? 0 : .pi
                let end: CGFloat = isFront ? .pi : .pi * 2
                let bands: [(CGFloat, CGFloat, CGColor)] = [
                    (pr * 1.44, pr * 0.16, RetroHDMath.cgRGB255(182, 162, 128, 0.46)),
                    (pr * 1.66, pr * 0.22, RetroHDMath.cgRGB255(232, 212, 168, 0.78)),
                    (pr * 1.94, pr * 0.14, RetroHDMath.cgRGB255(198, 178, 140, 0.62)),
                    (pr * 2.12, pr * 0.08, RetroHDMath.cgRGB255(154, 140, 118, 0.34))
                ]
                for b in bands {
                    cg.setStrokeColor(b.2); cg.setLineWidth(b.1)
                    cg.addArc(center: .zero, radius: b.0, startAngle: start, endAngle: end, clockwise: false)
                    cg.strokePath()
                }
                cg.restoreGState()
            }

            drawRingHalf(isFront: false)

            cg.saveGState()
            cg.addEllipse(in: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2))
            cg.clip()
            cg.saveGState()
            cg.translateBy(x: px, y: py); cg.rotate(by: tilt)
            if let bandG = RetroHDMath.makeLinearGradient([
                (0.0, RetroHDMath.cgRGB255(124,114,88)), (0.18, RetroHDMath.cgRGB255(212,192,148)),
                (0.32, RetroHDMath.cgRGB255(232,214,168)), (0.46, RetroHDMath.cgRGB255(194,162,112)),
                (0.58, RetroHDMath.cgRGB255(240,223,186)), (0.76, RetroHDMath.cgRGB255(180,150,104)),
                (1.0, RetroHDMath.cgRGB255(108,93,70))
            ]) {
                cg.drawLinearGradient(bandG, start: CGPoint(x: 0, y: -pr), end: CGPoint(x: 0, y: pr), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()
            if let lit = RetroHDMath.makeLinearGradient([
                (0.0, RetroHDMath.cgRGB255(255,250,232,0.24)), (0.55, RetroHDMath.cgRGBA(0,0,0,0.06)),
                (0.84, RetroHDMath.cgRGB255(4,6,16,0.72)), (1.0, RetroHDMath.cgRGB255(2,4,12,0.94))
            ]) {
                cg.drawRadialGradient(lit, startCenter: CGPoint(x: px - pr * 0.36, y: py - pr * 0.34), startRadius: pr * 0.1, endCenter: CGPoint(x: px, y: py), endRadius: pr * 1.15, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()

            drawRingHalf(isFront: true)

            for m in 0..<3 {
                let ang = t * (0.45 + Double(m) * 0.22) + Double(m) * 2.3
                let mx = px + CGFloat(cos(ang)) * pr * CGFloat(2.5 + Double(m) * 0.45)
                let my = py + CGFloat(sin(ang)) * pr * CGFloat(0.65 + Double(m) * 0.18)
                let mr = u * CGFloat(0.011 - Double(m) * 0.002)
                cg.saveGState()
                cg.addEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2)); cg.clip()
                if let mg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(238,244,252)), (0.7, RetroHDMath.cgRGB255(138,156,180)), (1.0, RetroHDMath.cgRGB255(24,32,48))]) {
                    cg.drawRadialGradient(mg, startCenter: CGPoint(x: mx - mr * 0.3, y: my - mr * 0.3), startRadius: 0, endCenter: CGPoint(x: mx, y: my), endRadius: mr, options: [.drawsAfterEndLocation])
                }
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 13. Hi-Def Plus! 95 Nature (FBM Alpine Alpenglow & Mirror Lake)

    private static func getAlpineBackdrop() -> CGImage? {
        cacheLock.lock()
        if let img = alpineBgImg { cacheLock.unlock(); return img }
        cacheLock.unlock()

        let rw = 560, rh = 315
        let lakeY = Int(Double(rh) * 0.62)
        var words = [UInt32](repeating: 0, count: rw * rh)
        var mFar = [Double](repeating: 0, count: rw)
        var mMid = [Double](repeating: 0, count: rw)
        var mNear = [Double](repeating: 0, count: rw)
        for x in 0..<rw {
            let nx = Double(x) / Double(rw)
            mFar[x] = 0.22 + (1.0 - RetroHDMath.ridgedFbm(nx * 3.8 + 1.4, 0.7, octaves: 5)) * 0.34
            mMid[x] = 0.34 + (1.0 - RetroHDMath.ridgedFbm(nx * 5.2 + 5.1, 1.8, octaves: 4)) * 0.26
            mNear[x] = 0.50 + (RetroHDMath.fbm(nx * 9.0 + 2.2, 3.1, octaves: 3) - 0.5) * 0.14
        }

        for y in 0..<lakeY {
            let ny = Double(y) / Double(lakeY)
            let fy = Double(y) / Double(rh)
            for x in 0..<rw {
                let nx = Double(x) / Double(rw)
                var R = 28.0 + pow(ny, 1.2) * 212.0
                var G = 44.0 + pow(ny, 1.45) * 116.0
                var B = 104.0 + sin(ny * .pi) * 58.0
                let sunD = hypot((nx - 0.32) * (Double(rw) / Double(rh)), (ny - 0.76) * 0.62)
                let sg = exp(-sunD * 3.2)
                R += sg * 92.0; G += sg * 54.0; B += sg * 12.0

                let cl = RetroHDMath.smoothstep(0.52, 0.76, RetroHDMath.fbm(nx * 4.5 + 1.0, ny * 5.2, octaves: 4)) * RetroHDMath.smoothstep(0.85, 0.20, ny)
                if cl > 0.01 {
                    R = R * (1 - cl * 0.6) + 252.0 * cl * 0.6
                    G = G * (1 - cl * 0.6) + 188.0 * cl * 0.6
                    B = B * (1 - cl * 0.6) + 158.0 * cl * 0.6
                }
                if fy > mFar[x] {
                    let slope = (mFar[min(rw - 1, x + 1)] - mFar[max(0, x - 1)]) * Double(rw) * 0.5
                    let lit = RetroHDMath.clamp(0.55 - slope * 0.85, 0.12, 1.0)
                    let snow = RetroHDMath.smoothstep(0.46, 0.32, fy + (RetroHDMath.fbm(nx * 18.0, fy * 18.0, octaves: 3) - 0.5) * 0.08)
                    R = (68.0 + snow * 172.0) * (0.45 + lit * 0.65) + lit * 44.0
                    G = (66.0 + snow * 142.0) * (0.42 + lit * 0.58) + lit * 16.0
                    B = (94.0 + snow * 128.0) * (0.50 + lit * 0.50)
                }
                if fy > mMid[x] {
                    let tex = 0.78 + 0.22 * RetroHDMath.fbm(nx * 24.0, fy * 24.0, octaves: 2)
                    R = 36.0 * tex; G = 40.0 * tex; B = 64.0 * tex
                }
                if fy > mNear[x] {
                    let pine = (RetroHDMath.hash2(x, Int(fy * 60.0)) - 0.5) * 14.0
                    R = 14.0 + pine * 0.4; G = 24.0 + pine * 0.6; B = 32.0 + pine * 0.5
                }
                words[y * rw + x] = RetroPixelBuffer.rgba(Int(R), Int(G), Int(B))
            }
        }
        for y in lakeY..<rh {
            let dy = y - lakeY
            let srcY = max(0, min(lakeY - 1, lakeY - 1 - Int(round(Double(dy) * 1.15))))
            let f = Double(dy) / Double(max(1, rh - lakeY))
            for x in 0..<rw {
                let wob = Int(round(sin(Double(dy) * 0.55 + Double(x) * 0.08) * (1.0 + f * 3.5)))
                let sx = max(0, min(rw - 1, x + wob))
                let (sr, sg, sb) = RetroPixelBuffer.unpackRGB(words[srcY * rw + sx])
                let dim = 0.72 - f * 0.24
                words[y * rw + x] = RetroPixelBuffer.rgba(Int(Double(sr) * dim * 0.92), Int(Double(sg) * dim * 0.96), Int(Double(sb) * dim * 1.08 + 8))
            }
        }
        guard let img = RetroHDMath.makeImage(width: rw, height: rh, words: words, smooth: true) else { return nil }
        cacheLock.lock(); alpineBgImg = img; cacheLock.unlock()
        return img
    }

    private static func drawPlusNature(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        guard let bg = getAlpineBackdrop() else { return }
        let t = elapsed * 8.0, w = size.width, h = size.height, u = min(w, h), lakeY = h * 0.62

        ctx.withCGContext { cg in
            RetroHDMath.drawImageTopDown(cg, bg, in: CGRect(origin: .zero, size: size), smooth: true)
            cg.saveGState(); cg.setBlendMode(.screen)
            for i in 0..<28 {
                let f = Double(i) / 27.0
                let ry = lakeY + 4 + CGFloat(pow(f, 1.35)) * (h - lakeY - 8)
                let rx = w * 0.32 + CGFloat(sin(t * 1.4 + Double(i) * 1.3)) * u * 0.06
                let rw = u * CGFloat((0.04 + f * 0.16) * (0.7 + 0.3 * sin(t * 2.1 + Double(i))))
                cg.setFillColor(RetroHDMath.cgRGB255(255, 206, 134, 0.22 * (1.0 - f * 0.55)))
                cg.fill(CGRect(x: rx - rw * 0.5, y: ry, width: rw, height: max(1.0, CGFloat(f * 2.2))))
            }
            cg.restoreGState()

            cg.setStrokeColor(RetroHDMath.cgRGB255(38, 28, 42, 0.72))
            cg.setLineWidth(max(1.2, u * 0.0022))
            for b in 0..<6 {
                let rawBx = (t * 0.045 + 0.18 - Double(b) * 0.025).truncatingRemainder(dividingBy: 1.2)
                let bx = CGFloat((rawBx < 0 ? rawBx + 1.2 : rawBx)) * w - w * 0.1
                let by = h * CGFloat(0.24 + abs(Double(b) - 2.5) * 0.022) + CGFloat(sin(t * 2.0 + Double(b))) * u * 0.008
                let wg = CGFloat(sin(t * 6.0 + Double(b) * 1.3)) * u * 0.009
                cg.move(to: CGPoint(x: bx - u * 0.014, y: by - wg))
                cg.addQuadCurve(to: CGPoint(x: bx + u * 0.014, y: by - wg), control: CGPoint(x: bx, y: by - u * 0.005))
            }
            cg.strokePath()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 14. Hi-Def Plus! 95 Golden Era

    private static func drawPlusGolden(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        let t = elapsed * 9.0, w = size.width, h = size.height, u = min(w, h)
        let cx = w * 0.5, cy = h * 0.86

        ctx.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(8,7,10)), (0.58, RetroHDMath.cgRGB255(27,20,16)), (1.0, RetroHDMath.cgRGB255(44,30,14))]) {
                cg.drawLinearGradient(bg, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            cg.saveGState(); cg.setBlendMode(.screen)
            for i in 0..<24 {
                let a = -.pi + (Double(i) / 23.0) * .pi + sin(t * 0.3) * 0.03
                let p = CGMutablePath()
                p.move(to: CGPoint(x: cx, y: cy))
                p.addLine(to: CGPoint(x: cx + CGFloat(cos(a - 0.025)) * w, y: cy + CGFloat(sin(a - 0.025)) * w))
                p.addLine(to: CGPoint(x: cx + CGFloat(cos(a + 0.025)) * w, y: cy + CGFloat(sin(a + 0.025)) * w))
                p.closeSubpath()
                cg.setFillColor(RetroHDMath.cgRGB255(255, 206, 92, 0.12))
                cg.addPath(p); cg.fillPath()
            }
            for s in 0..<4 {
                let sx = w * CGFloat(0.14 + Double(s) * 0.24)
                let ang = -.pi * 0.5 + sin(t * (0.7 + Double(s) * 0.18) + Double(s) * 1.9) * 0.52
                let len = max(w, h) * 1.15
                let p = CGMutablePath()
                p.move(to: CGPoint(x: sx - u * 0.014, y: h)); p.addLine(to: CGPoint(x: sx + u * 0.014, y: h))
                p.addLine(to: CGPoint(x: sx + CGFloat(cos(ang + 0.065)) * len, y: h + CGFloat(sin(ang + 0.065)) * len))
                p.addLine(to: CGPoint(x: sx + CGFloat(cos(ang - 0.065)) * len, y: h + CGFloat(sin(ang - 0.065)) * len))
                p.closeSubpath()
                cg.saveGState(); cg.addPath(p); cg.clip()
                if let sg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,232,158,0.36)), (0.6, RetroHDMath.cgRGB255(240,192,92,0.10)), (1.0, RetroHDMath.cgRGB255(240,192,92,0.0))]) {
                    cg.drawLinearGradient(sg, start: CGPoint(x: sx, y: h), end: CGPoint(x: sx + CGFloat(cos(ang)) * len, y: h + CGFloat(sin(ang)) * len), options: [])
                }
                cg.restoreGState()
            }
            cg.restoreGState()

            let towers: [(CGFloat, CGFloat, CGFloat, Bool)] = [
                (0.08, 0.11, 0.42, false), (0.21, 0.12, 0.56, false), (0.35, 0.10, 0.48, false),
                (0.50, 0.14, 0.76, true),  (0.66, 0.11, 0.54, false), (0.79, 0.12, 0.60, false), (0.92, 0.10, 0.44, false)
            ]
            for tw in towers {
                let tx = tw.0 * w, bw = tw.1 * w, bh = tw.2 * h, top = h - bh
                cg.setFillColor(RetroHDMath.cgRGB255(18, 14, 11))
                cg.fill(CGRect(x: tx - bw * 0.5, y: top + bh * 0.12, width: bw, height: bh * 0.88))
                cg.fill(CGRect(x: tx - bw * 0.34, y: top + bh * 0.04, width: bw * 0.68, height: bh * 0.10))
                cg.setStrokeColor(RetroHDMath.cgRGB255(232, 186, 86, 0.56)); cg.setLineWidth(1.4)
                cg.stroke(CGRect(x: tx - bw * 0.5, y: top + bh * 0.12, width: bw, height: bh * 0.88))
                if tw.3 {
                    for arch in 0..<4 {
                        let aw = bw * CGFloat(0.34 - Double(arch) * 0.065), ay = top + bh * CGFloat(0.04 - Double(arch) * 0.045)
                        cg.setFillColor(RetroHDMath.cgRGB255(28, 21, 15)); cg.setStrokeColor(RetroHDMath.cgRGB255(240, 200, 104)); cg.setLineWidth(1.6)
                        cg.addArc(center: CGPoint(x: tx, y: ay), radius: aw, startAngle: .pi, endAngle: 0, clockwise: false); cg.closePath(); cg.drawPath(using: .fillStroke)
                    }
                    cg.setStrokeColor(RetroHDMath.cgRGB255(255, 226, 146)); cg.setLineWidth(2.4)
                    cg.move(to: CGPoint(x: tx, y: top - bh * 0.10)); cg.addLine(to: CGPoint(x: tx, y: top - bh * 0.24)); cg.strokePath()
                }
                cg.setFillColor(RetroHDMath.cgRGB255(255, 220, 128, 0.72))
                for c in -2...2 {
                    for r in 0..<10 {
                        if ((c * 13 + r * 7 + Int(tw.0 * 50)) & 3) == 0 { continue }
                        cg.fill(CGRect(x: tx + CGFloat(c) * bw * 0.16 - 2, y: top + bh * 0.17 + CGFloat(r) * bh * 0.075, width: max(2, bw * 0.05), height: max(3, bh * 0.042)))
                    }
                }
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 15. Hi-Def Plus! 95 Inside PC

    private static func drawPlusInsidePC(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        let t = elapsed * 12.0, w = size.width, h = size.height, u = min(w, h)
        let grid = max(20, floor(u * 0.036))

        ctx.withCGContext { cg in
            if let pcb = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(18,92,62)), (0.55, RetroHDMath.cgRGB255(8,60,40)), (1.0, RetroHDMath.cgRGB255(4,28,20))]) {
                cg.drawRadialGradient(pcb, startCenter: CGPoint(x: w * 0.48, y: h * 0.44), startRadius: u * 0.05, endCenter: CGPoint(x: w * 0.5, y: h * 0.5), endRadius: max(w, h) * 0.72, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            for i in 0..<26 {
                let y0 = (CGFloat(i) / 25.0) * h
                let bendX = w * CGFloat(0.22 + Double(i % 5) * 0.14)
                let dy: CGFloat = i % 2 == 1 ? grid : -grid
                cg.setStrokeColor(RetroHDMath.cgRGB255(56, 168, 108, 0.34)); cg.setLineWidth(1.4)
                cg.move(to: CGPoint(x: 0, y: y0)); cg.addLine(to: CGPoint(x: bendX, y: y0)); cg.addLine(to: CGPoint(x: bendX + grid, y: y0 + dy)); cg.addLine(to: CGPoint(x: w, y: y0 + dy)); cg.strokePath()
                cg.setFillColor(RetroHDMath.cgRGB255(230, 186, 76)); cg.fillEllipse(in: CGRect(x: bendX - 3, y: y0 - 3, width: 6, height: 6))
                cg.setFillColor(RetroHDMath.cgRGB255(4, 28, 20)); cg.fillEllipse(in: CGRect(x: bendX - 1.3, y: y0 - 1.3, width: 2.6, height: 2.6))

                let prog = (t * (0.28 + Double(i % 4) * 0.08) + Double(i) * 0.19).truncatingRemainder(dividingBy: 1.0)
                let px = CGFloat(prog) * w
                let py: CGFloat = px < bendX ? y0 : (px < bendX + grid ? y0 + ((px - bendX) / grid) * dy : y0 + dy)
                if let pg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(182,255,224,0.95)), (0.4, RetroHDMath.cgRGB255(82,240,178,0.42)), (1.0, RetroHDMath.cgRGB255(82,240,178,0.0))]) {
                    cg.drawRadialGradient(pg, startCenter: CGPoint(x: px, y: py), startRadius: 0, endCenter: CGPoint(x: px, y: py), endRadius: u * 0.020, options: [])
                }
            }

            let cx = w * 0.50, cy = h * 0.50, sz = u * 0.34
            cg.setFillColor(RetroHDMath.cgRGB255(0, 8, 6, 0.56))
            cg.addPath(CGPath(roundedRect: CGRect(x: cx - sz * 0.5 + 8, y: cy - sz * 0.5 + 10, width: sz, height: sz), cornerWidth: 8, cornerHeight: 8, transform: nil)); cg.fillPath()
            cg.setFillColor(RetroHDMath.cgRGB255(242, 202, 88))
            for p in 0..<16 {
                let f = (CGFloat(p) + 0.5) / 16.0 - 0.5
                cg.fill(CGRect(x: cx + f * sz * 0.88 - 2, y: cy - sz * 0.55, width: 4, height: sz * 1.10))
                cg.fill(CGRect(x: cx - sz * 0.55, y: cy + f * sz * 0.88 - 2, width: sz * 1.10, height: 4))
            }
            let cerRect = CGRect(x: cx - sz * 0.5, y: cy - sz * 0.5, width: sz, height: sz)
            let cerPath = CGPath(roundedRect: cerRect, cornerWidth: 6, cornerHeight: 6, transform: nil)
            cg.saveGState(); cg.addPath(cerPath); cg.clip()
            if let cer = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(70,66,74)), (0.5, RetroHDMath.cgRGB255(40,38,46)), (1.0, RetroHDMath.cgRGB255(22,20,26))]) {
                cg.drawLinearGradient(cer, start: CGPoint(x: cx - sz * 0.5, y: cy - sz * 0.5), end: CGPoint(x: cx + sz * 0.5, y: cy + sz * 0.5), options: [])
            }
            cg.restoreGState()
            cg.setStrokeColor(RetroHDMath.cgRGB255(216, 176, 72)); cg.setLineWidth(2.4); cg.addPath(cerPath); cg.strokePath()

            let cap = sz * 0.52
            let capPath = CGPath(roundedRect: CGRect(x: cx - cap * 0.5, y: cy - cap * 0.5, width: cap, height: cap), cornerWidth: 4, cornerHeight: 4, transform: nil)
            cg.saveGState(); cg.addPath(capPath); cg.clip()
            if let goldG = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,240,168)), (0.4, RetroHDMath.cgRGB255(230,180,60)), (0.75, RetroHDMath.cgRGB255(184,130,28)), (1.0, RetroHDMath.cgRGB255(242,207,104))]) {
                cg.drawLinearGradient(goldG, start: CGPoint(x: cx - cap * 0.5, y: cy - cap * 0.5), end: CGPoint(x: cx + cap * 0.5, y: cy + cap * 0.5), options: [])
            }
            cg.restoreGState()

            // Crisp engraved 5x7 pixel wordmark "PENTIUM" centered cleanly inside gold CPU lid
            let label = "PENTIUM"
            let cell = max(1.0, cap / 50.0)
            let totalW = CGFloat(label.count * 6 - 1) * cell
            let lx0 = cx - totalW * 0.5, ly0 = cy - cell * 3.5
            cg.setFillColor(RetroHDMath.cgRGB255(44, 32, 8))
            for (ci, ch) in label.enumerated() {
                if let rows = RetroFont5x7.glyphs[ch] {
                    for (r, bits) in rows.enumerated() {
                        for b in 0..<5 where ((bits >> (4 - b)) & 1) == 1 {
                            cg.fill(CGRect(x: lx0 + CGFloat(ci * 6 + b) * cell, y: ly0 + CGFloat(r) * cell, width: cell * 0.9, height: cell * 0.9))
                        }
                    }
                }
            }

            for (kx, ky) in [(CGFloat(0.18), CGFloat(0.24)), (0.24, 0.24), (0.78, 0.74), (0.84, 0.74)] {
                let cr = u * 0.032
                cg.setFillColor(RetroHDMath.cgRGBA(0, 0, 0, 0.45)); cg.fillEllipse(in: CGRect(x: w * kx + 4 - cr, y: h * ky + 5 - cr, width: cr * 2, height: cr * 2))
                cg.saveGState(); cg.addEllipse(in: CGRect(x: w * kx - cr, y: h * ky - cr, width: cr * 2, height: cr * 2)); cg.clip()
                if let cgG = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(238,244,250)), (0.55, RetroHDMath.cgRGB255(140,160,184)), (1.0, RetroHDMath.cgRGB255(42,52,68))]) {
                    cg.drawRadialGradient(cgG, startCenter: CGPoint(x: w * kx - cr * 0.3, y: h * ky - cr * 0.3), startRadius: 1, endCenter: CGPoint(x: w * kx, y: h * ky), endRadius: cr, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 16. Hi-Def Plus! 95 Travel (Live 3D Phong Earth Globe with Clouds & Rayleigh Rim)

    private static func drawPlusTravel(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        let t = elapsed * 4.5, w = size.width, h = size.height, u = min(w, h)
        let gSize = 180
        let half = Double(gSize) * 0.5
        let lx = -0.58, ly = -0.34, lz = 0.74
        let hLen = sqrt(lx * lx + ly * ly + (lz + 1.0) * (lz + 1.0))

        cacheLock.lock()
        for y in 0..<gSize {
            let ny = (Double(y) - half) / (half * 0.96)
            for x in 0..<gSize {
                let nx = (Double(x) - half) / (half * 0.96)
                let r2 = nx * nx + ny * ny
                if r2 >= 1.0 { earthWords[y * gSize + x] = 0; continue }
                let nz = sqrt(1.0 - r2)
                let lon = atan2(nx, nz) + t * 0.55
                let lat = asin(RetroHDMath.clamp(ny, -1.0, 1.0))
                let ndl = max(0.05, nx * lx + ny * ly + nz * lz)

                let cx = cos(lon) * cos(lat) * 2.1 + 3.2
                let cy = sin(lon) * cos(lat) * 2.1 + 1.4
                let cz = sin(lat) * 2.4
                let land = RetroHDMath.fbm(cx + cz * 0.7, cy - cz * 0.5, octaves: 4)
                let isPolar = abs(lat) > 1.18 + (land - 0.5) * 0.22

                var R: Double, G: Double, B: Double
                if isPolar {
                    R = 236; G = 244; B = 252
                } else if land > 0.52 {
                    let elev = RetroHDMath.clamp((land - 0.52) / 0.30, 0, 1)
                    let arid = RetroHDMath.smoothstep(0.18, 0.55, abs(lat) < 0.55 ? RetroHDMath.fbm(cx * 2.1, cy * 2.1, octaves: 2) : 0.0)
                    R = 54 + arid * 124 + elev * 72
                    G = 128 + arid * 42 + elev * 52
                    B = 52 + arid * 36 + elev * 40
                } else {
                    let shallow = RetroHDMath.smoothstep(0.45, 0.52, land)
                    R = 12 + shallow * 26; G = 66 + shallow * 82; B = 148 + shallow * 58
                    let spec = pow(max(0.0, (nx * lx + ny * ly + nz * (lz + 1.0)) / hLen), 24.0) * 0.75
                    R += spec * 200; G += spec * 215; B += spec * 240
                }
                let cl = RetroHDMath.smoothstep(0.56, 0.78, RetroHDMath.fbm(cx * 1.8 + t * 0.14, cy * 1.8 + cz * 1.4, octaves: 3))
                R = R * (1 - cl * 0.85) + 248 * cl * 0.85
                G = G * (1 - cl * 0.85) + 250 * cl * 0.85
                B = B * (1 - cl * 0.85) + 255 * cl * 0.85

                let rim = pow(1.0 - nz, 2.8) * max(0.18, ndl)
                R = R * ndl + rim * 76; G = G * ndl + rim * 168; B = B * ndl + rim * 255
                let aa = RetroHDMath.smoothstep(1.0, 0.96, r2)
                earthWords[y * gSize + x] = RetroPixelBuffer.rgba(Int(R * aa), Int(G * aa), Int(B * aa), Int(aa * 255.0))
            }
        }
        let earthImg = RetroHDMath.makeImage(width: gSize, height: gSize, words: earthWords, smooth: true)
        cacheLock.unlock()

        ctx.withCGContext { cg in
            if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(8,26,56)), (0.45, RetroHDMath.cgRGB255(3,8,22)), (1.0, RetroHDMath.cgRGB255(0,1,5))]) {
                cg.drawRadialGradient(bg, startCenter: CGPoint(x: w * 0.5, y: h * 0.5), startRadius: u * 0.22, endCenter: CGPoint(x: w * 0.5, y: h * 0.5), endRadius: max(w, h) * 0.8, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            var sr = RetroRNG(seed: 0x78A7E1)
            for _ in 0..<140 {
                cg.setFillColor(RetroHDMath.cgRGB255(220, 236, 255, 0.3 + sr.nextUnit() * 0.65))
                cg.fill(CGRect(x: CGFloat(sr.nextUnit()) * w, y: CGFloat(sr.nextUnit()) * h, width: 1.4, height: 1.4))
            }

            let cx = w * 0.5, cy = h * 0.5, rad = u * 0.34
            if let aura = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(72,168,255,0.44)), (1.0, RetroHDMath.cgRGB255(40,110,255,0.0))]) {
                cg.drawRadialGradient(aura, startCenter: CGPoint(x: cx - rad * 0.15, y: cy - rad * 0.12), startRadius: rad * 0.88, endCenter: CGPoint(x: cx, y: cy), endRadius: rad * 1.24, options: [.drawsBeforeStartLocation])
            }
            if let earthImg {
                RetroHDMath.drawImageTopDown(cg, earthImg, in: CGRect(x: cx - rad, y: cy - rad, width: rad * 2, height: rad * 2), smooth: true)
            }
            cg.saveGState()
            cg.translateBy(x: cx, y: cy); cg.rotate(by: -0.32)
            cg.setStrokeColor(RetroHDMath.cgRGB255(255, 218, 122, 0.52)); cg.setLineWidth(max(1.2, u * 0.0024)); cg.setLineDash(phase: 0, lengths: [6, 6])
            cg.strokeEllipse(in: CGRect(x: -rad * 1.18, y: -rad * 0.42, width: rad * 2.36, height: rad * 0.84))
            cg.setLineDash(phase: 0, lengths: [])
            let pa = t * 1.1
            let jx = CGFloat(cos(pa)) * rad * 1.18, jy = CGFloat(sin(pa)) * rad * 0.42
            let jr = max(2.5, u * 0.006)
            cg.setFillColor(RetroHDMath.cgRGB255(255, 244, 194))
            cg.fillEllipse(in: CGRect(x: jx - jr, y: jy - jr, width: jr * 2, height: jr * 2))
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 17. Hi-Def Plus! 95 Mystery

    private static func drawPlusMystery(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        let t = elapsed * 8.5, w = size.width, h = size.height, u = min(w, h)
        let modT = t.truncatingRemainder(dividingBy: 6.2)
        let flash = modT < 0.22 ? (1.0 - modT / 0.22) * 0.42 : 0.0

        ctx.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([
                (0.0, flash > 0.1 ? RetroHDMath.cgRGB255(43,42,70) : RetroHDMath.cgRGB255(7,7,18)),
                (0.55, flash > 0.1 ? RetroHDMath.cgRGB255(60,50,88) : RetroHDMath.cgRGB255(21,18,40)),
                (1.0, RetroHDMath.cgRGB255(10,8,20))
            ]) {
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            let mx = w * 0.72, my = h * 0.24, mr = u * 0.088
            if let mg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,240,198,0.72)), (0.35, RetroHDMath.cgRGB255(176,152,208,0.22)), (1.0, RetroHDMath.cgRGB255(80,68,120,0.0))]) {
                cg.drawRadialGradient(mg, startCenter: CGPoint(x: mx, y: my), startRadius: mr * 0.2, endCenter: CGPoint(x: mx, y: my), endRadius: mr * 3.8, options: [.drawsBeforeStartLocation])
            }
            cg.setFillColor(RetroHDMath.cgRGB255(255, 244, 212)); cg.fillEllipse(in: CGRect(x: mx - mr, y: my - mr, width: mr * 2, height: mr * 2))

            let hx = w * 0.44, hy = h * 0.74
            cg.setFillColor(RetroHDMath.cgRGB255(8, 7, 16))
            cg.beginPath(); cg.move(to: CGPoint(x: 0, y: h)); cg.addQuadCurve(to: CGPoint(x: w, y: h * 0.82), control: CGPoint(x: w * 0.44, y: h * 0.58)); cg.addLine(to: CGPoint(x: w, y: h)); cg.closePath(); cg.fillPath()

            let mw = u * 0.34, mh = u * 0.24
            cg.setFillColor(RetroHDMath.cgRGB255(14, 12, 24)); cg.fill(CGRect(x: hx - mw * 0.5, y: hy - mh, width: mw, height: mh))
            cg.beginPath()
            cg.move(to: CGPoint(x: hx - mw * 0.58, y: hy - mh)); cg.addLine(to: CGPoint(x: hx - mw * 0.28, y: hy - mh * 1.48)); cg.addLine(to: CGPoint(x: hx, y: hy - mh))
            cg.move(to: CGPoint(x: hx - mw * 0.14, y: hy - mh)); cg.addLine(to: CGPoint(x: hx, y: hy - mh * 1.88)); cg.addLine(to: CGPoint(x: hx + mw * 0.14, y: hy - mh))
            cg.move(to: CGPoint(x: hx, y: hy - mh)); cg.addLine(to: CGPoint(x: hx + mw * 0.32, y: hy - mh * 1.44)); cg.addLine(to: CGPoint(x: hx + mw * 0.58, y: hy - mh))
            cg.fillPath()

            let flick = 0.82 + 0.18 * sin(t * 7.5)
            for (wx, wy) in [(CGFloat(-0.32), CGFloat(-0.68)), (-0.14, -0.68), (0.14, -0.68), (0.32, -0.68), (-0.28, -0.32), (0.28, -0.32), (0, -1.24)] {
                let px = hx + wx * mw, py = hy + wy * mh
                if let wg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,192,68,0.55 * flick)), (1.0, RetroHDMath.cgRGB255(255,132,24,0.0))]) {
                    cg.drawRadialGradient(wg, startCenter: CGPoint(x: px, y: py), startRadius: 1, endCenter: CGPoint(x: px, y: py), endRadius: u * 0.048, options: [.drawsBeforeStartLocation])
                }
                cg.setFillColor(RetroHDMath.cgRGB255(255, 207, 88)); cg.fill(CGRect(x: px - u * 0.010, y: py - u * 0.015, width: u * 0.020, height: u * 0.030))
            }

            cg.setFillColor(RetroHDMath.cgRGB255(8, 6, 14))
            for b in 0..<7 {
                let bx = CGFloat(((t * 0.08 + Double(b) * 0.15).truncatingRemainder(dividingBy: 1.2)) - 0.1) * w
                let by = h * CGFloat(0.18 + Double(b % 3) * 0.10) + CGFloat(sin(t * 3.0 + Double(b))) * u * 0.024
                let fl = CGFloat(sin(t * 12.0 + Double(b) * 1.7)) * u * 0.012
                cg.beginPath()
                cg.move(to: CGPoint(x: bx, y: by)); cg.addQuadCurve(to: CGPoint(x: bx - u * 0.024, y: by + fl * 0.4), control: CGPoint(x: bx - u * 0.014, y: by - fl - u * 0.008))
                cg.addLine(to: CGPoint(x: bx, y: by + u * 0.005)); cg.addLine(to: CGPoint(x: bx + u * 0.024, y: by + fl * 0.4))
                cg.addQuadCurve(to: CGPoint(x: bx, y: by), control: CGPoint(x: bx + u * 0.014, y: by - fl - u * 0.008)); cg.fillPath()
            }

            for f in 0..<6 {
                let rawFx = (t * 0.025 * (f % 2 == 1 ? 1.0 : -1.0) + Double(f) * 0.22).truncatingRemainder(dividingBy: 1.4)
                let fx = CGFloat(rawFx < 0 ? rawFx + 1.4 : rawFx) * w - w * 0.2
                let fy = h * CGFloat(0.78 + Double(f % 3) * 0.07)
                if let fg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(164,174,212,0.24)), (0.55, RetroHDMath.cgRGB255(136,148,192,0.09)), (1.0, RetroHDMath.cgRGB255(120,130,178,0.0))]) {
                    cg.saveGState(); cg.translateBy(x: fx, y: fy); cg.scaleBy(x: 1.0, y: 0.28)
                    cg.drawRadialGradient(fg, startCenter: .zero, startRadius: u * 0.02, endCenter: .zero, endRadius: u * 0.38, options: [.drawsBeforeStartLocation])
                    cg.restoreGState()
                }
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 18. Hi-Def SGI Atlantis

    private static func drawAtlantis(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        let t = elapsed * 8.5, w = size.width, h = size.height, u = min(w, h)
        ctx.withCGContext { cg in
            if let ocean = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(18,132,186)), (0.40, RetroHDMath.cgRGB255(7,74,126)), (1.0, RetroHDMath.cgRGB255(2,24,52))]) {
                cg.drawLinearGradient(ocean, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
            cg.saveGState(); cg.setBlendMode(.screen)
            for i in 0..<6 {
                let bx = w * CGFloat(0.12 + Double(i) * 0.16) + CGFloat(sin(t * 0.4 + Double(i) * 1.5)) * w * 0.04
                let bw = w * 0.15
                cg.saveGState()
                cg.translateBy(x: bx, y: 0); cg.concatenate(CGAffineTransform(a: 1, b: 0, c: 0.16, d: 1, tx: 0, ty: 0))
                cg.clip(to: CGRect(x: -bw * 0.5, y: 0, width: bw, height: h * 1.05))
                if let g = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(110,232,255,0.0)), (0.5, RetroHDMath.cgRGB255(160,245,255,0.12)), (1.0, RetroHDMath.cgRGB255(110,232,255,0.0))]) {
                    cg.drawLinearGradient(g, start: CGPoint(x: -bw * 0.5, y: 0), end: CGPoint(x: bw * 0.5, y: 0), options: [])
                }
                cg.restoreGState()
            }
            cg.restoreGState()
            if let abyss = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(2,22,48,0.0)), (1.0, RetroHDMath.cgRGB255(2,18,42,0.88))]) {
                cg.drawLinearGradient(abyss, start: CGPoint(x: 0, y: h * 0.45), end: CGPoint(x: 0, y: h), options: [])
            }

            let wx = CGFloat(((t * 0.045 + 0.48).truncatingRemainder(dividingBy: 1.5)) - 0.25) * w
            let wy = h * 0.46 + CGFloat(sin(t * 0.55)) * h * 0.05
            let wl = u * 0.58, tb = CGFloat(sin(t * 1.4)) * wl * 0.06
            cg.saveGState(); cg.translateBy(x: wx, y: wy)
            let wp = CGMutablePath()
            wp.move(to: CGPoint(x: wl * 0.48, y: 0))
            wp.addCurve(to: CGPoint(x: -wl * 0.46, y: tb), control1: CGPoint(x: wl * 0.30, y: -wl * 0.15), control2: CGPoint(x: -wl * 0.10, y: -wl * 0.16))
            wp.addLine(to: CGPoint(x: -wl * 0.60, y: -wl * 0.10 + tb * 1.4)); wp.addLine(to: CGPoint(x: -wl * 0.52, y: tb * 1.1)); wp.addLine(to: CGPoint(x: -wl * 0.60, y: wl * 0.10 + tb * 1.4)); wp.addLine(to: CGPoint(x: -wl * 0.46, y: tb + wl * 0.02))
            wp.addCurve(to: CGPoint(x: wl * 0.48, y: 0), control1: CGPoint(x: -wl * 0.10, y: wl * 0.14), control2: CGPoint(x: wl * 0.28, y: wl * 0.16))
            wp.closeSubpath()
            cg.saveGState(); cg.addPath(wp); cg.clip()
            if let wg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(36,86,124)), (0.55, RetroHDMath.cgRGB255(18,52,84)), (1.0, RetroHDMath.cgRGB255(84,130,156))]) {
                cg.drawLinearGradient(wg, start: CGPoint(x: 0, y: -wl * 0.18), end: CGPoint(x: 0, y: wl * 0.18), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            cg.restoreGState()
            cg.setFillColor(RetroHDMath.cgRGB255(24, 66, 102))
            cg.beginPath(); cg.move(to: CGPoint(x: wl * 0.14, y: wl * 0.08)); cg.addQuadCurve(to: CGPoint(x: -wl * 0.14, y: wl * 0.22), control: CGPoint(x: wl * 0.04, y: wl * 0.24)); cg.addQuadCurve(to: CGPoint(x: wl * 0.04, y: wl * 0.06), control: CGPoint(x: 0, y: wl * 0.12)); cg.closePath(); cg.fillPath()
            cg.restoreGState()

            for s in 0..<4 {
                let dir: CGFloat = s % 2 == 0 ? 1 : -1
                let prog = ((t * (0.07 + Double(s) * 0.015) + Double(s) * 0.28).truncatingRemainder(dividingBy: 1.4)) - 0.2
                let sx = CGFloat(dir > 0 ? prog : 1.0 - prog) * w
                let sy = h * CGFloat(0.24 + Double(s) * 0.18) + CGFloat(sin(t * 1.1 + Double(s) * 2.0)) * h * 0.04
                let sl = u * CGFloat(0.14 + Double(s % 2) * 0.07), wag = CGFloat(sin(t * 4.2 + Double(s) * 1.8)) * sl * 0.08
                cg.saveGState(); cg.translateBy(x: sx, y: sy); cg.scaleBy(x: dir, y: 1)
                let sp = CGMutablePath()
                sp.move(to: CGPoint(x: sl * 0.50, y: 0))
                sp.addCurve(to: CGPoint(x: -sl * 0.48, y: wag), control1: CGPoint(x: sl * 0.26, y: -sl * 0.14), control2: CGPoint(x: -sl * 0.16, y: -sl * 0.12))
                sp.addLine(to: CGPoint(x: -sl * 0.64, y: -sl * 0.18 + wag)); sp.addLine(to: CGPoint(x: -sl * 0.54, y: wag)); sp.addLine(to: CGPoint(x: -sl * 0.60, y: sl * 0.12 + wag)); sp.addLine(to: CGPoint(x: -sl * 0.48, y: wag + sl * 0.02))
                sp.addCurve(to: CGPoint(x: sl * 0.50, y: 0), control1: CGPoint(x: -sl * 0.14, y: sl * 0.10), control2: CGPoint(x: sl * 0.26, y: sl * 0.12))
                sp.closeSubpath()
                cg.saveGState(); cg.addPath(sp); cg.clip()
                if let sg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(76,114,140)), (0.55, RetroHDMath.cgRGB255(116,152,176)), (1.0, RetroHDMath.cgRGB255(207,224,236))]) {
                    cg.drawLinearGradient(sg, start: CGPoint(x: 0, y: -sl * 0.14), end: CGPoint(x: 0, y: sl * 0.14), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                }
                cg.restoreGState()
                cg.setFillColor(RetroHDMath.cgRGB255(60, 96, 120))
                cg.beginPath(); cg.move(to: CGPoint(x: sl * 0.10, y: -sl * 0.09)); cg.addQuadCurve(to: CGPoint(x: -sl * 0.08, y: -sl * 0.08), control: CGPoint(x: sl * 0.02, y: -sl * 0.28)); cg.closePath(); cg.fillPath()
                cg.restoreGState()
            }
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 19. Hi-Def OS X Flurry

    private static func drawFlurry(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        let t = elapsed * 9.5, w = size.width, h = size.height, u = min(w, h)
        let cx = w * 0.5 + CGFloat(sin(t * 0.55)) * u * 0.08
        let cy = h * 0.5 + CGFloat(cos(t * 0.47)) * u * 0.06

        ctx.withCGContext { cg in
            cg.setFillColor(RetroHDMath.cgRGBA(0, 0, 0, 1)); cg.fill(CGRect(origin: .zero, size: size))
            cg.saveGState(); cg.setBlendMode(.plusLighter)
            if let core = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,250,255,0.92)), (0.28, RetroHDMath.cgHSLA(t * 28.0, 0.95, 0.65, 0.42)), (1.0, RetroHDMath.cgRGBA(0,0,0,0))]) {
                cg.drawRadialGradient(core, startCenter: CGPoint(x: cx, y: cy), startRadius: 0, endCenter: CGPoint(x: cx, y: cy), endRadius: u * 0.16, options: [])
            }
            let streams = 7
            for s in 0..<streams {
                let baseHue = (Double(s) * 48.0 + t * 24.0).truncatingRemainder(dividingBy: 360.0)
                let baseAng = (Double(s) / Double(streams)) * .pi * 2.0 + sin(t * 0.65 + Double(s)) * 0.65
                for p in 0..<44 {
                    let age = Double(p) / 43.0
                    let pt = t - age * 0.85
                    let swirl = baseAng + sin(pt * 1.45 + Double(s) * 1.7 + age * 2.8) * 1.15 + age * 1.65
                    let rad = age * Double(u) * 0.48 * (0.75 + 0.25 * sin(pt * 1.1 + Double(s)))
                    let px = cx + CGFloat(cos(swirl) * rad)
                    let py = cy + CGFloat(sin(swirl) * rad * 0.84)
                    let puffR = u * CGFloat(0.014 + sin(age * .pi) * 0.062 + age * 0.025)
                    let alpha = pow(1.0 - age, 1.35) * 0.28
                    let hue = (baseHue + age * 72.0).truncatingRemainder(dividingBy: 360.0)
                    if let g = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgHSLA(hue, 1.0, 0.84 - age * 0.28, alpha * 1.5)), (0.45, RetroHDMath.cgHSLA(hue, 0.96, 0.56, alpha)), (1.0, RetroHDMath.cgHSLA(hue, 0.92, 0.38, 0.0))]) {
                        cg.drawRadialGradient(g, startCenter: CGPoint(x: px, y: py), startRadius: 0, endCenter: CGPoint(x: px, y: py), endRadius: puffR, options: [])
                    }
                }
            }
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }

    // MARK: - 20. Hi-Def Daredevil Dan

    private static func drawDaredevil(_ ctx: inout GraphicsContext, _ size: CGSize, _ elapsed: Double, _ pal: DisplayPalette) {
        let t = elapsed * 9.5, w = size.width, h = size.height, u = min(w, h), groundY = h * 0.80
        ctx.withCGContext { cg in
            if let sky = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(4,8,24)), (0.65, RetroHDMath.cgRGB255(16,27,58)), (1.0, RetroHDMath.cgRGB255(36,44,76))]) {
                cg.drawLinearGradient(sky, start: .zero, end: CGPoint(x: 0, y: groundY), options: [])
            }
            cg.saveGState(); cg.setBlendMode(.screen)
            for s in 0..<3 {
                let sx = w * CGFloat(0.16 + Double(s) * 0.34)
                let ang = -.pi * 0.5 + sin(t * (0.9 + Double(s) * 0.3) + Double(s) * 2.0) * 0.45
                let p = CGMutablePath()
                p.move(to: CGPoint(x: sx - 8, y: groundY)); p.addLine(to: CGPoint(x: sx + 8, y: groundY))
                p.addLine(to: CGPoint(x: sx + CGFloat(cos(ang + 0.08)) * h * 1.1, y: groundY + CGFloat(sin(ang + 0.08)) * h * 1.1))
                p.addLine(to: CGPoint(x: sx + CGFloat(cos(ang - 0.08)) * h * 1.1, y: groundY + CGFloat(sin(ang - 0.08)) * h * 1.1))
                p.closeSubpath()
                cg.saveGState(); cg.addPath(p); cg.clip()
                if let g = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,246,198,0.24)), (1.0, RetroHDMath.cgRGB255(200,224,255,0.0))]) {
                    cg.drawLinearGradient(g, start: CGPoint(x: sx, y: groundY), end: CGPoint(x: sx + CGFloat(cos(ang)) * h, y: groundY + CGFloat(sin(ang)) * h), options: [])
                }
                cg.restoreGState()
            }
            cg.restoreGState()

            if let dirt = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(58,46,34)), (1.0, RetroHDMath.cgRGB255(24,18,12))]) {
                cg.saveGState(); cg.clip(to: CGRect(x: 0, y: groundY, width: w, height: h - groundY))
                cg.drawLinearGradient(dirt, start: CGPoint(x: 0, y: groundY), end: CGPoint(x: 0, y: h), options: [])
                cg.restoreGState()
            }

            cg.setFillColor(RetroHDMath.cgRGB255(110, 76, 42))
            cg.beginPath(); cg.move(to: CGPoint(x: w * 0.14, y: groundY)); cg.addLine(to: CGPoint(x: w * 0.28, y: groundY - u * 0.11)); cg.addLine(to: CGPoint(x: w * 0.28, y: groundY)); cg.closePath(); cg.fillPath()
            cg.beginPath(); cg.move(to: CGPoint(x: w * 0.72, y: groundY)); cg.addLine(to: CGPoint(x: w * 0.72, y: groundY - u * 0.11)); cg.addLine(to: CGPoint(x: w * 0.86, y: groundY)); cg.closePath(); cg.fillPath()

            for b in 0..<4 {
                let bx = w * CGFloat(0.33 + Double(b) * 0.092), bw = w * 0.078, bh = u * 0.095
                let bp = CGPath(roundedRect: CGRect(x: bx, y: groundY - bh, width: bw, height: bh * 0.84), cornerWidth: 5, cornerHeight: 5, transform: nil)
                cg.saveGState(); cg.addPath(bp); cg.clip()
                if let bg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,212,50)), (0.7, RetroHDMath.cgRGB255(226,162,18)), (1.0, RetroHDMath.cgRGB255(140,92,8))]) {
                    cg.drawLinearGradient(bg, start: CGPoint(x: bx, y: groundY - bh), end: CGPoint(x: bx, y: groundY), options: [])
                }
                cg.restoreGState()
                cg.setFillColor(RetroHDMath.cgRGB255(24, 40, 60)); cg.fill(CGRect(x: bx + bw * 0.10, y: groundY - bh * 0.84, width: bw * 0.80, height: bh * 0.28))
                cg.setFillColor(RetroHDMath.cgRGB255(20, 20, 24))
                let wr = u * 0.015
                cg.fillEllipse(in: CGRect(x: bx + bw * 0.22 - wr, y: groundY - bh * 0.12 - wr, width: wr * 2, height: wr * 2))
                cg.fillEllipse(in: CGRect(x: bx + bw * 0.78 - wr, y: groundY - bh * 0.12 - wr, width: wr * 2, height: wr * 2))
            }

            let fx = w * 0.50, fy = groundY - u * 0.26, fr = u * 0.105
            cg.saveGState(); cg.setBlendMode(.plusLighter)
            if let fg = RetroHDMath.makeLinearGradient([(0.0, RetroHDMath.cgRGB255(255,168,36,0.0)), (0.58, RetroHDMath.cgRGB255(255,112,20,0.52)), (1.0, RetroHDMath.cgRGB255(255,48,8,0.0))]) {
                cg.drawRadialGradient(fg, startCenter: CGPoint(x: fx, y: fy), startRadius: fr * 0.55, endCenter: CGPoint(x: fx, y: fy), endRadius: fr * 1.55, options: [.drawsBeforeStartLocation])
            }
            for a in 0..<28 {
                let ang = (Double(a) / 28.0) * .pi * 2.0
                let fl = CGFloat(0.7 + 0.3 * sin(t * 15.0 + Double(a) * 2.1))
                let px = fx + CGFloat(cos(ang)) * fr * 0.44, py = fy + CGFloat(sin(ang)) * fr - fl * u * 0.014
                let r2 = u * 0.014 * fl
                cg.setFillColor(a % 2 == 1 ? RetroHDMath.cgRGB255(255,224,92,0.85) : RetroHDMath.cgRGB255(255,92,18,0.85))
                cg.fillEllipse(in: CGRect(x: px - r2, y: py - r2, width: r2 * 2, height: r2 * 2))
            }
            cg.restoreGState()

            let prog = (t * 0.42).truncatingRemainder(dividingBy: 1.0)
            let jx = w * CGFloat(0.08 + prog * 0.84)
            let arc = sin(RetroHDMath.clamp((prog - 0.16) / 0.68, 0, 1) * .pi)
            let jy = groundY - u * 0.025 - CGFloat(arc) * u * 0.26
            let pitch: CGFloat = prog > 0.16 && prog < 0.84 ? CGFloat(-cos(((prog - 0.16) / 0.68) * .pi) * 0.48) : 0
            cg.saveGState(); cg.translateBy(x: jx, y: jy); cg.rotate(by: pitch)
            cg.setFillColor(RetroHDMath.cgRGB255(255, 228, 178, 0.34))
            cg.fillEllipse(in: CGRect(x: -u * 0.084, y: 0, width: u * 0.072, height: u * 0.016))
            cg.setFillColor(RetroHDMath.cgRGB255(22, 24, 30)); cg.setStrokeColor(RetroHDMath.cgRGB255(188, 200, 216)); cg.setLineWidth(2)
            for wx in [-u * 0.026, u * 0.026] {
                let wr = u * 0.016
                cg.addEllipse(in: CGRect(x: wx - wr, y: -wr, width: wr * 2, height: wr * 2)); cg.drawPath(using: .fillStroke)
            }
            cg.setFillColor(RetroHDMath.cgRGB255(224, 40, 40)); cg.fill(CGRect(x: -u * 0.024, y: -u * 0.018, width: u * 0.048, height: u * 0.014))
            cg.setFillColor(RetroHDMath.cgRGB255(242, 244, 250)); cg.fill(CGRect(x: -u * 0.010, y: -u * 0.044, width: u * 0.018, height: u * 0.026))
            let hr = u * 0.011
            cg.setFillColor(RetroHDMath.cgRGB255(255, 255, 255)); cg.fillEllipse(in: CGRect(x: u * 0.004 - hr, y: -u * 0.052 - hr, width: hr * 2, height: hr * 2))
            cg.restoreGState()
            RetroHDMath.applyPaletteOverlay(cg, size: size, palette: pal)
        }
    }
}
