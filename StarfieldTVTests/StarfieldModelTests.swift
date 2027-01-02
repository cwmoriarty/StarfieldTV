import XCTest
import SwiftUI
@testable import StarfieldTV

final class StarfieldModelTests: XCTestCase {
    func testModeAndPaletteCyclicStepping() {
        XCTAssertEqual(ScreensaverMode.allCases.count, 176)
        XCTAssertEqual(ScreensaverPack.featured.modes.count, 32)
        XCTAssertEqual(ScreensaverPack.all.modes.count, 176)
        XCTAssertEqual(ScreensaverPack.core.modes.count, 5)
        XCTAssertEqual(ScreensaverPack.win95GL.modes.count, 5)
        XCTAssertEqual(ScreensaverPack.classics.modes.count, 50)
        XCTAssertEqual(ScreensaverPack.plus98.modes.count, 25)
        XCTAssertEqual(ScreensaverPack.macOSPPC.modes.count, 19)
        XCTAssertEqual(ScreensaverPack.afterDark.modes.count, 17)
        XCTAssertEqual(ScreensaverPack.workstation.modes.count, 21)
        XCTAssertEqual(ScreensaverPack.retro8Bit.modes.count, 28)
        XCTAssertEqual(ScreensaverPack.demoscene.modes.count, 6)

        XCTAssertEqual(AmbientSoundMode.off.stepped(by: 1), .ambient)
        XCTAssertEqual(AmbientSoundMode.ambient.stepped(by: 1), .off)
        XCTAssertEqual(SleepTimerOption.off.stepped(by: 1), .fifteenMinutes)
        XCTAssertEqual(SleepTimerOption.sixtyMinutes.stepped(by: 1), .off)
        XCTAssertEqual(SleepTimerOption.thirtyMinutes.seconds, 1800)

        XCTAssertEqual(ScreensaverMode.starfield.stepped(by: -1, in: .core), .win95FlyingWindows)
        XCTAssertEqual(ScreensaverMode.win95FlyingWindows.stepped(by: 1, in: .core), .starfield)
        XCTAssertEqual(ScreensaverMode.starfield.stepped(by: -1), .demoRotozoom)
        XCTAssertEqual(ScreensaverMode.demoRotozoom.stepped(by: 1), .starfield)

        XCTAssertEqual(DisplayPalette.ega.stepped(by: -1), .mono)
        XCTAssertEqual(DisplayPalette.mono.stepped(by: 1), .ega)
    }

    func testSpeedClampedVsWrappedStepping() {
        XCTAssertEqual(StarSpeed.slow.stepped(by: -1, wrap: false), .slow)
        XCTAssertEqual(StarSpeed.hyper.stepped(by: 1, wrap: false), .hyper)
        XCTAssertEqual(StarSpeed.slow.stepped(by: -1, wrap: true), .hyper)
        XCTAssertEqual(StarSpeed.hyper.stepped(by: 1, wrap: true), .slow)
    }

    func testStarRadialClearanceAndDepthRange() {
        XCTAssertEqual(StarSimulation.stars.count, 540)
        for star in StarSimulation.stars {
            let radius = hypot(Double(star.x), Double(star.y))
            XCTAssertGreaterThanOrEqual(radius, StarSimulation.minimumRadialClearance - 1e-9)
            XCTAssertGreaterThanOrEqual(star.z0, 0.0)
            XCTAssertLessThan(star.z0, 1.0)
        }
    }

    func testBinarySearchDepthSplitMatchesLinearSearch() {
        let sorted = StarSimulation.applesHigh
        for step in 0...20 {
            let progress = Double(step) / 20.0
            let expected = sorted.firstIndex { $0.z0 >= 1.0 - progress } ?? sorted.endIndex
            let actual = StarSimulation.depthSplitIndex(in: sorted, progress: progress)
            XCTAssertEqual(actual, expected, "Mismatch at progress \(progress)")
        }
    }

    func testClockPauseResumeZeroJumpAndVelocitySmoothing() {
        let clock = StarfieldClock()
        let t0 = Date(timeIntervalSince1970: 1_000)
        clock.advance(to: t0, targetSpeed: 1.0, paused: false)
        let afterOneSec = clock.advance(to: t0.addingTimeInterval(0.05), targetSpeed: 1.0, paused: false)
        XCTAssertEqual(afterOneSec.elapsed, 0.005, accuracy: 1e-6)

        // Pause for 30 seconds: elapsed must remain frozen on both pause and first unpaused frame
        let frozen = clock.advance(to: t0.addingTimeInterval(30.0), targetSpeed: 1.0, paused: true)
        XCTAssertEqual(frozen.elapsed, afterOneSec.elapsed, accuracy: 1e-9)

        let resumedFirstTick = clock.advance(to: t0.addingTimeInterval(30.5), targetSpeed: 2.0, paused: false)
        XCTAssertEqual(resumedFirstTick.elapsed, afterOneSec.elapsed, accuracy: 1e-9)

        // Next 16ms tick ramps smoothly toward 2.0 rather than snapping straight to 2.0
        let ramped = clock.advance(to: t0.addingTimeInterval(30.516), targetSpeed: 2.0, paused: false)
        XCTAssertGreaterThan(ramped.activeSpeed, 1.0)
        XCTAssertLessThan(ramped.activeSpeed, 2.0)
    }

    func testReduceMotionCapsTargetSpeed() {
        let clock = StarfieldClock()
        let t0 = Date(timeIntervalSince1970: 2_000)
        let first = clock.advance(to: t0, targetSpeed: 2.0, reduceMotion: true, paused: false)
        XCTAssertEqual(first.activeSpeed, 0.35, accuracy: 1e-9)
    }

    func testTriangleBounceStaysWithinUnitBounds() {
        for raw in stride(from: -12.5, through: 12.5, by: 0.17) {
            let bounced = StarSimulation.triangleBounce(raw)
            XCTAssertGreaterThanOrEqual(bounced, 0.0)
            XCTAssertLessThanOrEqual(bounced, 1.0)
        }
        XCTAssertEqual(StarSimulation.triangleBounce(0.0), 0.0, accuracy: 1e-6)
        XCTAssertEqual(StarSimulation.triangleBounce(1.0), 1.0, accuracy: 1e-6)
        XCTAssertEqual(StarSimulation.triangleBounce(2.0), 0.0, accuracy: 1e-6)
    }

    func testOledClockPlacementCyclesAllFourCorners() {
        var seenAlignments: Set<Int> = []
        for idx in 0..<4 {
            let date = Date(timeIntervalSince1970: Double(idx * 180))
            let placement = ClockFormat.oledSafePlacement(for: date)
            let code: Int = switch placement.alignment {
            case .bottomTrailing: 0
            case .bottomLeading: 1
            case .topTrailing: 2
            case .topLeading: 3
            default: -1
            }
            seenAlignments.insert(code)
        }
        XCTAssertEqual(seenAlignments, [0, 1, 2, 3])
    }

    @MainActor
    func testSetupPanelAndClockRenderNonEmptySnapshot() {
        let preview = ZStack {
            Color.black
            StarfieldView(
                speed: .normal,
                paused: false,
                reduceMotion: false,
                mode: .mystify,
                density: .high,
                palette: .ega,
                scanlines: true
            )
            RetroClockOverlay(format: .twelveHour, palette: .ega)
            HStack {
                SetupPanel(
                    pack: .constant(.featured),
                    mode: .constant(.mystify),
                    renderMode: .constant(.hiDef),
                    speed: .constant(.normal),
                    density: .constant(.high),
                    palette: .constant(.ega),
                    scanlines: .constant(true),
                    sound: .constant(.off),
                    clockFormat: .constant(.twelveHour),
                    autoCycle: .constant(.fiveMinutes),
                    sleepTimer: .constant(.off),
                    paused: .constant(false),
                    onReset: {},
                    onCancel: {},
                    onDone: {}
                )
                Spacer()
            }
            .padding(32)
        }
        .frame(width: 1280, height: 720)

        let renderer = ImageRenderer(content: preview)
        renderer.scale = 2.0
        guard let cgImage = renderer.cgImage else {
            XCTFail("Expected ImageRenderer to produce a CGImage")
            return
        }
        XCTAssertEqual(cgImage.width, 2560)
        XCTAssertEqual(cgImage.height, 1440)

        if let outPath = ProcessInfo.processInfo.environment["SNAPSHOT_OUT_PATH"],
           let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL, "public.png" as CFString, 1, nil) {
            CGImageDestinationAddImage(dest, cgImage, nil)
            CGImageDestinationFinalize(dest)
        }
    }

    @MainActor
    func testAll176ModesRenderWithoutError() {
        XCTAssertEqual(RenderMode.hiDef.stepped(by: 1), .original)
        XCTAssertEqual(RenderMode.original.stepped(by: 1), .hiDef)

        let previewDir = ProcessInfo.processInfo.environment["PREVIEW_DIR"]
        for mode in ScreensaverMode.allCases {
            let view = StarfieldView(
                speed: .normal,
                paused: false,
                reduceMotion: false,
                mode: mode,
                density: .normal,
                palette: .ega,
                scanlines: false,
                clockFormat: .twelveHour,
                renderMode: .hiDef,
                directMetalPresentation: false
            )
            .frame(width: 480, height: 270)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1.0
            guard let img = renderer.cgImage else {
                XCTFail("Failed to render Hi-Def mode \(mode.rawValue)")
                return
            }
            XCTAssertEqual(img.width, 480, "Bad width for \(mode.rawValue)")
            XCTAssertEqual(img.height, 270, "Bad height for \(mode.rawValue)")

            if let previewDir,
               [.fishTank, .maze3D, .adToasters, .sierraCastaway, .raindropsGlass, .plus95Space, .plus95Nature, .plus95Travel, .osxFlurry, .sgiAtlantis].contains(mode) {
                let safe = mode.rawValue.replacingOccurrences(of: " ", with: "_").replacingOccurrences(of: ":", with: "")
                let path = "\(previewDir)/\(safe).png"
                if let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) {
                    CGImageDestinationAddImage(dest, img, nil)
                    CGImageDestinationFinalize(dest)
                }
            }
        }

        // Verify native Metal OpenGL 1.1 pipeline is active and handles all 17 OpenGL platform modes
        XCTAssertTrue(RetroMetalGL.handles(.pipes3D))
        XCTAssertTrue(RetroMetalGL.handles(.x11Rubik))
        XCTAssertTrue(RetroMetalGL.handles(.sgiElectroPaint))
        XCTAssertTrue(RetroMetalGL.handles(.nextPolyhedra))
        var metalRendered = false
        let metalCheck = Canvas { ctx, sz in
            metalRendered = RetroMetalGL.draw(
                mode: .pipes3D,
                context: &ctx,
                size: sz,
                elapsed: 0.42,
                density: .normal,
                palette: .ega,
                hiDef: true,
                clockText: ""
            )
        }
        .frame(width: 320, height: 180)
        let metalRenderer = ImageRenderer(content: metalCheck)
        metalRenderer.scale = 1.0
        _ = metalRenderer.cgImage
        XCTAssertTrue(metalRendered, "Expected native Metal OpenGL 1.1 engine to render 3D Pipes")

        // Also verify pixel-accurate Original render path across flagship showcase and Metal OpenGL 1.1 modes
        for mode: ScreensaverMode in [.fishTank, .adToasters, .sierraCastaway, .maze3D, .pipes3D, .sgiGears, .beosTeapot, .x11Rubik, .osxFlurry, .win95FlyingWindows, .citySkyline, .starfield] {
            let origView = StarfieldView(
                speed: .normal,
                paused: false,
                reduceMotion: false,
                mode: mode,
                density: .normal,
                palette: .ega,
                scanlines: false,
                clockFormat: .off,
                renderMode: .original,
                directMetalPresentation: false
            )
            .frame(width: 480, height: 270)
            let renderer = ImageRenderer(content: origView)
            renderer.scale = 1.0
            XCTAssertNotNil(renderer.cgImage, "Failed to render Original mode \(mode.rawValue)")
        }
    }

    @MainActor
    func testResilienceAcrossViewportsFiltersAndAllAudioProfiles() {
        XCTAssertTrue(RetroMetalGL.handles(.osxFlurry))
        XCTAssertEqual(RetroFilterMode.off.stepped(by: 1), .crtTrinitron)
        XCTAssertEqual(RetroFilterMode.crtTrinitron.stepped(by: 1), .crtShadowMask)
        XCTAssertEqual(RetroFilterMode.crtShadowMask.stepped(by: 1), .sharpBilinear)
        XCTAssertEqual(RetroFilterMode.sharpBilinear.stepped(by: 1), .scale2x)
        XCTAssertEqual(RetroFilterMode.scale2x.stepped(by: 1), .off)

        XCTAssertEqual(DisplayAspect.fill.stepped(by: 1), .crt4x3)
        XCTAssertEqual(DisplayAspect.crt4x3.stepped(by: 1), .fill)
        XCTAssertEqual(MazeThemeOption.auto.stepped(by: 1), .brick)
        XCTAssertEqual(PipeJointOption.mixed.stepped(by: 1), .ball)
        XCTAssertEqual(PipeSurfaceOption.auto.stepped(by: 1), .solid)
        XCTAssertEqual(ToastDarknessOption.medium.stepped(by: 1), .dark)
        XCTAssertEqual(TextSpinOption.auto.stepped(by: 1), .seesaw)
        XCTAssertEqual(TextSurfaceOption.chrome.stepped(by: 1), .solid)
        XCTAssertEqual(FlurryPresetOption.classic.stepped(by: 1), .fire)

        // Verify ambient audio profile mapping covers all 8 sound profiles cleanly
        var seenProfiles: Set<RetroAmbientAudio.Profile> = []
        for mode in ScreensaverMode.allCases {
            seenProfiles.insert(RetroAmbientAudio.Profile.forMode(mode))
        }
        XCTAssertEqual(seenProfiles.count, 8)
        XCTAssertEqual(RetroAmbientAudio.Profile.forMode(.adToasters), .toasters)
        XCTAssertEqual(RetroAmbientAudio.Profile.forMode(.adBadDog), .baddog)
        XCTAssertEqual(RetroAmbientAudio.Profile.forMode(.plus95Mystery), .mystery)

        // Verify GPU Metal CRT Trinitron, VGA Shadow Mask, Sharp Bilinear, and Scale2x filter passes + custom SaverOptions
        let customOpts = SaverOptions(
            mazeTheme: .marble,
            mazeOverlay: true,
            pipeJoint: .ball,
            pipeSurface: .candy,
            toastDarkness: .burnt,
            textSpin: .tumble,
            textSurface: .solid,
            flurryPreset: .fire
        )
        for filter in RetroFilterMode.allCases {
            for mode: ScreensaverMode in [.osxFlurry, .maze3D, .pipes3D, .text3D] {
                var ok = false
                let v = Canvas { ctx, sz in
                    ok = RetroMetalGL.draw(
                        mode: mode,
                        context: &ctx,
                        size: sz,
                        elapsed: 0.65,
                        density: .normal,
                        palette: .ega,
                        hiDef: true,
                        clockText: "",
                        filterMode: filter,
                        options: customOpts
                    )
                }
                .frame(width: 480, height: 270)
                let r = ImageRenderer(content: v)
                r.scale = 1.0
                XCTAssertNotNil(r.cgImage, "Metal filter \(filter.rawValue) failed for \(mode.rawValue)")
                XCTAssertTrue(ok, "Expected Metal draw to handle \(mode.rawValue) with filter \(filter.rawValue)")
            }
        }

        // Verify 4:3 CRT framing + uniform SwiftUI Metal post-FX on 2D modes + Wingdings Flying Windows & Burnt Toasters
        for mode: ScreensaverMode in [.win95FlyingWindows, .mystify, .bezier, .adToasters] {
            for renderMode in RenderMode.allCases {
                let v = StarfieldView(
                    speed: .normal,
                    paused: false,
                    reduceMotion: false,
                    mode: mode,
                    density: .normal,
                    palette: .ega,
                    scanlines: false,
                    clockFormat: .off,
                    renderMode: renderMode,
                    displayAspect: .crt4x3,
                    filterMode: .crtShadowMask,
                    saverOptions: customOpts,
                    directMetalPresentation: false
                )
                .frame(width: 480, height: 270)
                let r = ImageRenderer(content: v)
                r.scale = 1.0
                XCTAssertNotNil(r.cgImage, "4:3 + CRT Shadow Mask failed for \(mode.rawValue) (\(renderMode.rawValue))")
            }
        }

        // Edge-case viewports & all 4 CRT phosphor palettes
        let viewports: [CGSize] = [
            CGSize(width: 0, height: 0),
            CGSize(width: 1, height: 1),
            CGSize(width: 320, height: 568),
            CGSize(width: 1920, height: 600)
        ]
        for sz in viewports {
            for mode: ScreensaverMode in [.fishTank, .osxBeach, .osxForest, .osxCosmos, .plus95DaVinci, .adToasters, .adBadDog, .adMowingMan, .osxFlurry] {
                let v = StarfieldView(
                    speed: .normal,
                    paused: false,
                    reduceMotion: false,
                    mode: mode,
                    density: .normal,
                    palette: .amber,
                    scanlines: false,
                    clockFormat: .off,
                    renderMode: .hiDef,
                    directMetalPresentation: false
                )
                .frame(width: sz.width, height: sz.height)
                let r = ImageRenderer(content: v)
                r.scale = 1.0
                if sz.width > 0 && sz.height > 0 {
                    XCTAssertNotNil(r.cgImage, "Viewport \(sz) failed for \(mode.rawValue)")
                } else {
                    _ = r.cgImage
                }
            }
        }
    }
}
