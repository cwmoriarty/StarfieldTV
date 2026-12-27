import XCTest
import SwiftUI
@testable import StarfieldTV

final class StarfieldModelTests: XCTestCase {
    func testModeAndPaletteCyclicStepping() {
        XCTAssertEqual(ScreensaverMode.allCases.count, 150)
        XCTAssertEqual(ScreensaverPack.core.modes.count, 4)
        XCTAssertEqual(ScreensaverPack.win95GL.modes.count, 5)
        XCTAssertEqual(ScreensaverPack.classics.modes.count, 50)
        XCTAssertEqual(ScreensaverPack.plus98.modes.count, 17)
        XCTAssertEqual(ScreensaverPack.macOSPPC.modes.count, 15)
        XCTAssertEqual(ScreensaverPack.afterDark.modes.count, 11)
        XCTAssertEqual(ScreensaverPack.workstation.modes.count, 14)
        XCTAssertEqual(ScreensaverPack.retro8Bit.modes.count, 28)
        XCTAssertEqual(ScreensaverPack.demoscene.modes.count, 6)

        XCTAssertEqual(ScreensaverMode.starfield.stepped(by: -1, in: .core), .mystify)
        XCTAssertEqual(ScreensaverMode.mystify.stepped(by: 1, in: .core), .starfield)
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
                    pack: .constant(.all),
                    mode: .constant(.mystify),
                    renderMode: .constant(.hiDef),
                    speed: .constant(.normal),
                    density: .constant(.high),
                    palette: .constant(.ega),
                    scanlines: .constant(true),
                    clockFormat: .constant(.twelveHour),
                    autoCycle: .constant(.fiveMinutes),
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
    func testAll150ModesRenderWithoutError() {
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
                renderMode: .hiDef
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

        // Also verify pixel-accurate Original render path across flagship showcase modes
        for mode: ScreensaverMode in [.fishTank, .adToasters, .sierraCastaway, .maze3D, .citySkyline, .starfield] {
            let origView = StarfieldView(
                speed: .normal,
                paused: false,
                reduceMotion: false,
                mode: mode,
                density: .normal,
                palette: .ega,
                scanlines: false,
                clockFormat: .off,
                renderMode: .original
            )
            .frame(width: 480, height: 270)
            let renderer = ImageRenderer(content: origView)
            renderer.scale = 1.0
            XCTAssertNotNil(renderer.cgImage, "Failed to render Original mode \(mode.rawValue)")
        }
    }
}
