import SwiftUI
import CoreGraphics

struct StarfieldView: View, Equatable {
    let speed: StarSpeed
    let paused: Bool
    let reduceMotion: Bool
    let mode: ScreensaverMode
    let density: StarDensity
    let palette: DisplayPalette
    let scanlines: Bool
    var clockFormat: ClockFormat = .off
    var renderMode: RenderMode = .hiDef
    var displayAspect: DisplayAspect = .fill
    var filterMode: RetroFilterMode = .off
    var saverOptions: SaverOptions = SaverOptions()
    var directMetalPresentation: Bool = true

    @State private var clock = StarfieldClock()

    private var effectiveFilter: RetroFilterMode {
        (filterMode == .off && scanlines) ? .crtTrinitron : filterMode
    }

    static func == (lhs: StarfieldView, rhs: StarfieldView) -> Bool {
        lhs.speed == rhs.speed &&
        lhs.paused == rhs.paused &&
        lhs.reduceMotion == rhs.reduceMotion &&
        lhs.mode == rhs.mode &&
        lhs.density == rhs.density &&
        lhs.palette == rhs.palette &&
        lhs.scanlines == rhs.scanlines &&
        lhs.clockFormat == rhs.clockFormat &&
        lhs.renderMode == rhs.renderMode &&
        lhs.displayAspect == rhs.displayAspect &&
        lhs.filterMode == rhs.filterMode &&
        lhs.saverOptions == rhs.saverOptions &&
        lhs.directMetalPresentation == rhs.directMetalPresentation
    }

    private static let scanlineTile = Image(size: CGSize(width: 1, height: 4)) { context in
        context.fill(Path(CGRect(x: 0, y: 2, width: 1, height: 2)), with: .color(.black.opacity(0.36)))
    }

    // Pre-baked 16x18 nearest-neighbor CGImage per palette (rows flipped for CGContext's Y-axis)
    private static let appleImages: [DisplayPalette: CGImage] = {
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
        let width = 16
        let height = mask.count
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue

        let rainbowStripes: [(UInt8, UInt8, UInt8)] = [
            (97, 187, 70),   // Green
            (253, 184, 39),  // Yellow
            (245, 130, 31),  // Orange
            (224, 58, 62),   // Red
            (150, 61, 151),  // Purple
            (0, 157, 220)    // Blue
        ]

        var dict: [DisplayPalette: CGImage] = [:]
        for pal in DisplayPalette.allCases {
            let quads = pal.appleQuadrantsRGBA
            var pixels = [UInt8](repeating: 0, count: width * height * 4)

            for (srcRow, line) in mask.enumerated() {
                let dstRow = (height - 1) - srcRow
                for (col, ch) in line.enumerated() where ch == "#" {
                    let rgba: (UInt8, UInt8, UInt8)
                    if pal == .ega {
                        if srcRow < 4 {
                            rgba = rainbowStripes[0]
                        } else {
                            let stripe = min(rainbowStripes.count - 1, (srcRow - 4) * rainbowStripes.count / max(1, height - 4))
                            rgba = rainbowStripes[stripe]
                        }
                    } else {
                        let qIndex = (srcRow < 9 ? 0 : 2) + (col < 8 ? 0 : 1)
                        rgba = quads[qIndex]
                    }
                    let offset = (dstRow * width + col) * 4
                    pixels[offset] = rgba.0
                    pixels[offset + 1] = rgba.1
                    pixels[offset + 2] = rgba.2
                    pixels[offset + 3] = 255
                }
            }

            if let provider = CGDataProvider(data: Data(pixels) as CFData),
               let image = CGImage(
                   width: width,
                   height: height,
                   bitsPerComponent: 8,
                   bitsPerPixel: 32,
                   bytesPerRow: width * 4,
                   space: colorSpace,
                   bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
                   provider: provider,
                   decode: nil,
                   shouldInterpolate: false,
                   intent: .defaultIntent
               ) {
                dict[pal] = image
            }
        }
        return dict
    }()

    var body: some View {
        let usesMetalDirect = directMetalPresentation && RetroMetalGL.handles(mode) && RetroMetalGL.isAvailable
        let activeFilter = effectiveFilter
        let stage = ZStack {
            Color.black
            Group {
                if usesMetalDirect {
                    RetroMetalView(
                        mode: mode,
                        speed: speed,
                        paused: paused,
                        reduceMotion: reduceMotion,
                        density: density,
                        palette: palette,
                        clockFormat: clockFormat,
                        renderMode: renderMode,
                        filterMode: activeFilter,
                        saverOptions: saverOptions
                    )
                } else {
                    GeometryReader { proxy in
                        TimelineView(.animation(paused: paused)) { timeline in
                            Canvas { context, size in
                                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))

                                let tick = clock.advance(
                                    to: timeline.date,
                                    targetSpeed: speed.multiplier,
                                    reduceMotion: reduceMotion,
                                    paused: paused
                                )
                                let progress = tick.elapsed.truncatingRemainder(dividingBy: 1)
                                let isHiDef = renderMode == .hiDef
                                let clockText = clockFormat == .off ? "" : clockFormat.formatted(date: timeline.date)
                                // Native Apple Metal OpenGL 1.1 offscreen fallback (used by ImageRenderer snapshot tests)
                                if RetroMetalGL.draw(
                                    mode: mode,
                                    context: &context,
                                    size: size,
                                    elapsed: tick.elapsed,
                                    density: density,
                                    palette: palette,
                                    hiDef: isHiDef,
                                    clockText: clockText,
                                    filterMode: activeFilter,
                                    options: saverOptions
                                ) {
                                    return
                                }
                                if isHiDef,
                                   RetroHiDefEngine.draw(
                                       mode: mode,
                                       context: &context,
                                       size: size,
                                       elapsed: tick.elapsed,
                                       density: density,
                                       palette: palette,
                                       saverOptions: saverOptions
                                   ) {
                                    return
                                }

                                RetroRenderStyle.withHiDef(isHiDef) {
                                    if !isHiDef && Self.usesDirectVectorOriginal(mode) {
                                        let lowW: CGFloat = 320
                                        let lowH: CGFloat = max(180, round(lowW * size.height / max(1, size.width)))
                                        let lowSize = CGSize(width: lowW, height: lowH)
                                        let lowImg = Image(size: lowSize) { offCtx in
                                            offCtx.fill(Path(CGRect(origin: .zero, size: lowSize)), with: .color(.black))
                                            drawLegacyMode(
                                                into: &offCtx,
                                                size: lowSize,
                                                tick: tick,
                                                progress: progress,
                                                date: timeline.date,
                                                hiDef: false
                                            )
                                        }
                                        .interpolation(.none)
                                        context.draw(lowImg, in: CGRect(origin: .zero, size: size))
                                    } else {
                                        drawLegacyMode(
                                            into: &context,
                                            size: size,
                                            tick: tick,
                                            progress: progress,
                                            date: timeline.date,
                                            hiDef: isHiDef
                                        )
                                    }
                                }
                            }
                        }
                        .layerEffect(
                            ShaderLibrary.bundle(StarfieldBundleToken.bundle).retroPostFX(
                                .float2(Float(max(1, proxy.size.width)), Float(max(1, proxy.size.height))),
                                .float(activeFilter.shaderCode),
                                .float(renderMode == .hiDef ? 1.0 : 0.0)
                            ),
                            maxSampleOffset: CGSize(width: 2, height: 2),
                            isEnabled: !RetroMetalGL.handles(mode) && activeFilter != .off
                        )
                    }
                }
            }
            .aspectRatio(displayAspect == .crt4x3 ? (4.0 / 3.0) : nil, contentMode: .fit)
        }
        return stage
    }

    /// Direct SwiftUI vector/3D modes that do not already render via `RetroPixelBuffer`
    /// get quantized through a crisp 400p nearest-neighbor VGA surface in `Original` mode
    /// while rendering at full native 1080p/4K anti-aliased resolution in `Hi-Def`.
    private static func usesDirectVectorOriginal(_ mode: ScreensaverMode) -> Bool {
        switch mode {
        case .starfield, .warpDrive, .mystify, .win95FlyingWindows,
             .pipes3D, .flowerBox3D, .flyingObjects3D, .text3D,
             .bezier, .marquee, .moire, .kaleidoscope, .gameOfLife, .fireworks, .lissajous,
             .rain, .snowfall, .lightning, .spirograph, .radar, .bouncingClock, .rasterBars,
             .ribbons, .spiral, .swirl, .waves, .checkerboard, .gridFlight, .starburst,
             .sierpinski, .dragonCurve, .fractalTree, .kochSnowflake, .hopalong, .lorenz,
             .rossler, .harmonograph, .pendulumWave, .orbits, .helix, .cubeField, .citySkyline,
             .raindropsGlass, .bounceBall, .breakout, .pong, .snake, .langtonsAnt, .circuit,
             .sonar, .tvStatic, .demoStateOfTheArt,
             .plus95Sports, .win98Channels, .plus98Architecture, .plus98Baseball,
             .plus98Cityscape, .plus98Jazz, .plus98RockNRoll, .plus98WorldTraveler,
             .osxMosaic, .osxShiftingTiles, .osxMessage, .osxReflections,
             .adGlobe, .adWorms, .adSatori, .adNocturnes, .adHallOfMirrors, .adRay:
            return true
        default:
            return false
        }
    }

    private func drawLegacyMode(
        into context: inout GraphicsContext,
        size: CGSize,
        tick: (elapsed: Double, activeSpeed: Double),
        progress: Double,
        date: Date,
        hiDef: Bool
    ) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let scaleX = size.width * 0.52
        let scaleY = size.height * 0.52

        switch mode {
        case .flyingApples:
            guard let cgImage = Self.appleImages[palette] else { break }
            let apples = switch density {
            case .low: StarSimulation.applesLow
            case .normal: StarSimulation.applesNormal
            case .high: StarSimulation.applesHigh
            }
            let split = StarSimulation.depthSplitIndex(in: apples, progress: progress)
            context.withCGContext { cg in
                cg.interpolationQuality = .none
                cg.setShouldAntialias(false)
                drawApples(apples[split...], image: cgImage, progress: progress, center: center, scaleX: scaleX, scaleY: scaleY, size: size, into: cg)
                drawApples(apples[..<split], image: cgImage, progress: progress, center: center, scaleX: scaleX, scaleY: scaleY, size: size, into: cg)
                cg.setAlpha(1.0)
            }

        case .warpDrive:
            drawWarpField(
                progress: progress,
                activeSpeed: tick.activeSpeed,
                center: center,
                scaleX: scaleX,
                scaleY: scaleY,
                size: size,
                into: &context
            )

        case .mystify:
            drawMystify(elapsed: tick.elapsed, size: size, into: &context)

        case .starfield:
            drawStarfield(progress: progress, center: center, scaleX: scaleX, scaleY: scaleY, size: size, into: &context)

        case .pipes3D, .maze3D, .flowerBox3D, .flyingObjects3D, .text3D,
             .sgiGears, .sgiAtlantis, .sgiHypercube, .sgiElectroPaint, .nextSwirl,
             .nextPolyhedra, .beosTeapot, .x11Sproingies, .x11GLPlanet,
             .x11Rubik, .x11Moebius, .x11Superquadrics, .osxFlurry:
            // All 18 OpenGL 1.1 / Flurry GPU modes render directly via RetroMetalGL above
            break

        case .bezier, .marquee, .fishTank, .moire, .kaleidoscope, .gameOfLife,
             .plasma, .fireworks, .tunnel3D, .lissajous, .fire, .rain,
             .snowfall, .lightning, .spirograph, .radar, .bouncingClock,
             .rasterBars, .ribbons, .spiral, .swirl, .waves, .checkerboard,
             .gridFlight, .starburst:
            let clockText = clockFormat == .off ? "" : clockFormat.formatted(date: date)
            RetroClassicsA.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette, clockText: clockText)

        case .metaballs, .julia, .mandelbrot, .sierpinski, .dragonCurve,
             .fractalTree, .kochSnowflake, .hopalong, .lorenz, .rossler,
             .harmonograph, .pendulumWave, .orbits, .helix, .cubeField,
             .citySkyline, .raindropsGlass, .bounceBall, .breakout, .pong,
             .snake, .langtonsAnt, .circuit, .sonar, .tvStatic:
            RetroClassicsB.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette)

        case .plus95Golden, .plus95DaVinci, .plus95Science, .plus95Mystery, .plus95Nature,
             .plus95InsidePC, .plus95Space, .plus95Underwater, .plus95Danger, .plus95Sixties,
             .plus95Jungle, .plus95Travel, .win98Flag, .win98Leaves, .win98Geometry,
             .win98Organic, .win98SciFi:
            RetroPlus98.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette)

        case .osxSpectrum, .osxArabesque, .osxShell, .osxRSS,
             .osxComputerName, .osxWordOfTheDay, .osxITunes, .osxAbstract, .osxCosmos,
             .osxBeach, .osxForest, .osxNaturePatterns, .osxPaperShadow, .osxFloatingApple:
            RetroMacOSPPC.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette)

        case .adToasters, .sierraCastaway, .adDaredevil, .adHardRain, .adStarryNight,
             .adMowingMan, .adSpotlight, .adStringArt, .adLunatic, .adBadDog, .adAquarium:
            RetroAfterDark.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette, toastDarkness: saverOptions.toastDarkness)

        case .x11Boids, .x11Substrate, .x11Truchet, .x11Penrose, .x11Pyro,
             .x11Rorschach, .x11Coral, .x11GLMatrix, .x11Voronoi:
            RetroWorkstation.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette)

        case .c64TenPrint, .c64Basic, .c64Rasters, .c64Dycp, .c64Sprites,
             .amigaGuru, .amigaVectorBalls, .amigaGlenz, .amigaTwister, .amigaBobs,
             .stTunnel, .stPalette, .stCubes, .stWave, .zxTapeLoader,
             .zxAttrClash, .zxElite, .bbcTeletext, .acornSolid, .acornMandel,
             .x68kCybergrid, .x68kStarlanes, .pc98Sunset, .pc98Kanji, .msxSprites,
             .msxCity, .a2Hgr, .a2Lores:
            RetroComputers.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette)

        case .demoSecondReality, .demoStateOfTheArt, .demoElevated, .demoFr08,
             .demoCopperMaster, .demoRotozoom:
            RetroDemoscene.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette)

        case .win95FlyingWindows, .plus95Sports, .win98Channels, .plus98Architecture,
             .plus98Baseball, .plus98Cityscape, .plus98Jazz, .plus98RockNRoll,
             .plus98WorldTraveler, .osxMosaic, .osxShiftingTiles, .osxMessage,
             .osxReflections, .adGlobe, .adWorms, .adSatori, .adNocturnes,
             .adHallOfMirrors, .adRay:
            let clockText = clockFormat == .off ? "" : clockFormat.formatted(date: date)
            RetroPlatformComplete.draw(mode: mode, context: &context, size: size, elapsed: tick.elapsed, density: density, palette: palette, hiDef: hiDef, clockText: clockText)
        }
    }

    private func drawStarfield(
        progress: Double,
        center: CGPoint,
        scaleX: CGFloat,
        scaleY: CGFloat,
        size: CGSize,
        into context: inout GraphicsContext
    ) {
        var horizonPath = Path()
        var farPath = Path()
        var midPath = Path()
        var nearPath = Path()

        for star in StarSimulation.stars.prefix(density.starCount) {
            let travel = (star.z0 + progress).truncatingRemainder(dividingBy: 1)
            let z = max(0.01, 1.0 - travel)
            let perspective = 1.0 / z
            let px = floor(center.x + star.x * scaleX * perspective)
            let py = floor(center.y + star.y * scaleY * perspective)

            guard px >= -6, px <= size.width + 6,
                  py >= -6, py <= size.height + 6 else { continue }

            if z > 0.88 {
                horizonPath.addRect(CGRect(x: px, y: py, width: 1, height: 1))
            } else if z > 0.68 {
                farPath.addRect(CGRect(x: px, y: py, width: 2, height: 2))
            } else if z > 0.36 {
                midPath.addRect(CGRect(x: px, y: py, width: 3, height: 3))
            } else {
                let pxSize: CGFloat = z < 0.16 ? 6 : 4
                nearPath.addRect(CGRect(x: px, y: py, width: pxSize, height: pxSize))
            }
        }

        context.fill(horizonPath, with: .color(palette.starHorizon))
        context.fill(farPath, with: .color(palette.starFar))
        context.fill(midPath, with: .color(palette.starMid))
        context.fill(nearPath, with: .color(palette.starNear))
    }

    private func drawWarpField(
        progress: Double,
        activeSpeed: Double,
        center: CGPoint,
        scaleX: CGFloat,
        scaleY: CGFloat,
        size: CGSize,
        into context: inout GraphicsContext
    ) {
        var horizonPath = Path()
        var farPath = Path()
        var midPath = Path()
        var nearPath = Path()
        let trailDepth = 0.020 + activeSpeed * 0.020

        for star in StarSimulation.stars.prefix(density.starCount) {
            let travel = (star.z0 + progress).truncatingRemainder(dividingBy: 1)
            let rawZ = 1.0 - travel
            let z = max(0.005, rawZ)
            let tailZ = min(1.0, rawZ + trailDepth)

            let headP = 1.0 / z
            let tailP = 1.0 / max(0.005, tailZ)
            let hx = floor(center.x + star.x * scaleX * headP)
            let hy = floor(center.y + star.y * scaleY * headP)
            let tx = floor(center.x + star.x * scaleX * tailP)
            let ty = floor(center.y + star.y * scaleY * tailP)

            guard max(hx, tx) >= -8, min(hx, tx) <= size.width + 8,
                  max(hy, ty) >= -8, min(hy, ty) <= size.height + 8 else { continue }

            if z > 0.88 {
                horizonPath.move(to: CGPoint(x: tx, y: ty))
                horizonPath.addLine(to: CGPoint(x: hx, y: hy))
            } else if z > 0.68 {
                farPath.move(to: CGPoint(x: tx, y: ty))
                farPath.addLine(to: CGPoint(x: hx, y: hy))
            } else if z > 0.36 {
                midPath.move(to: CGPoint(x: tx, y: ty))
                midPath.addLine(to: CGPoint(x: hx, y: hy))
            } else {
                nearPath.move(to: CGPoint(x: tx, y: ty))
                nearPath.addLine(to: CGPoint(x: hx, y: hy))
            }
        }

        context.stroke(horizonPath, with: .color(palette.starHorizon), style: StrokeStyle(lineWidth: 1.5, lineCap: .butt))
        context.stroke(farPath, with: .color(palette.starFar), style: StrokeStyle(lineWidth: 2, lineCap: .butt))
        context.stroke(midPath, with: .color(palette.starMid), style: StrokeStyle(lineWidth: 3, lineCap: .butt))
        context.stroke(nearPath, with: .color(palette.starNear), style: StrokeStyle(lineWidth: 4, lineCap: .butt))
    }

    private func drawApples(
        _ slice: ArraySlice<Star>,
        image: CGImage,
        progress: Double,
        center: CGPoint,
        scaleX: CGFloat,
        scaleY: CGFloat,
        size: CGSize,
        into cg: CGContext
    ) {
        var currentAlpha: CGFloat = 1.0
        cg.setAlpha(1.0)

        for star in slice {
            let travel = (star.z0 + progress).truncatingRemainder(dividingBy: 1)
            let z = max(0.012, 1.0 - travel)
            let perspective = 1.0 / z
            let px = center.x + star.x * scaleX * perspective
            let py = center.y + star.y * scaleY * perspective

            let scale = 0.14 + perspective * 0.78
            let w = max(6, round(16 * scale))
            let h = max(7, round(18 * scale))
            let rect = CGRect(
                x: round(px - w * 0.5),
                y: round(py - h * 0.5),
                width: w,
                height: h
            )
            guard rect.maxX >= 0, rect.minX <= size.width,
                  rect.maxY >= 0, rect.minY <= size.height else { continue }

            let alpha = StarSimulation.horizonAlpha(forZ: z)
            if alpha != currentAlpha {
                currentAlpha = alpha
                cg.setAlpha(alpha)
            }
            cg.draw(image, in: rect)
        }
    }

    private func drawMystify(
        elapsed: Double,
        size: CGSize,
        into context: inout GraphicsContext
    ) {
        // Authentic Win95 ssmyst.scr: crisp 1px discrete ring-buffer wireframe echoes with smooth RGB color morphing
        let trails = palette.mystifyTrails
        let inset: CGFloat = 12
        let usableW = max(1, size.width - inset * 2)
        let usableH = max(1, size.height - inset * 2)
        let echoCount = 7
        let echoSpacing = 0.022
        let lineW: CGFloat = renderMode == .hiDef ? 1.5 : 1.0

        for polyIndex in 0..<density.mystifyPolygonCount {
            let vertices = StarSimulation.mystifyPolygons[polyIndex]
            var ringPath = Path()
            for echo in 0..<echoCount {
                let sampleTime = elapsed - Double(echo) * echoSpacing
                for (vIndex, v) in vertices.enumerated() {
                    let pt = CGPoint(
                        x: round(inset + StarSimulation.triangleBounce(v.x0 + sampleTime * v.vx) * usableW) + 0.5,
                        y: round(inset + StarSimulation.triangleBounce(v.y0 + sampleTime * v.vy) * usableH) + 0.5
                    )
                    if vIndex == 0 {
                        ringPath.move(to: pt)
                    } else {
                        ringPath.addLine(to: pt)
                    }
                }
                ringPath.closeSubpath()
            }

            let strokeCol: Color = palette == .ega
                ? Color(hue: (elapsed * 0.12 + Double(polyIndex) * 0.41).truncatingRemainder(dividingBy: 1.0), saturation: 0.92, brightness: 0.98)
                : trails[polyIndex % trails.count].lead
            context.stroke(ringPath, with: .color(strokeCol), style: StrokeStyle(lineWidth: lineW, lineJoin: .miter))
        }
    }
}

struct RetroClockOverlay: View {
    let format: ClockFormat
    let palette: DisplayPalette

    #if os(tvOS)
    private let fontSize: CGFloat = 36
    private let edgeHPad: CGFloat = 80
    private let edgeVPad: CGFloat = 56
    #else
    private let fontSize: CGFloat = 20
    private let edgeHPad: CGFloat = 32
    private let edgeVPad: CGFloat = 24
    #endif

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { timeline in
            let placement = ClockFormat.oledSafePlacement(for: timeline.date)
            ZStack(alignment: placement.alignment) {
                Color.clear
                Text(format.formatted(date: timeline.date))
                    .font(.system(size: fontSize, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText.opacity(0.82))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.68))
                    .overlay(Rectangle().stroke(palette.borderInner, lineWidth: 1))
                    .offset(placement.offset)
                    .padding(.horizontal, edgeHPad)
                    .padding(.vertical, edgeVPad)
            }
            .allowsHitTesting(false)
            .accessibilityLabel("Current time \(format.formatted(date: timeline.date))")
        }
    }
}
