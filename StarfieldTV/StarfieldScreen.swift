import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
import IOKit.pwr_mgt
#endif

private struct FlatButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.78 : 1)
    }
}

private enum UIMetrics {
    #if os(tvOS)
    static let screenHPad: CGFloat = 72
    static let screenVPad: CGFloat = 48
    static let panelWidth: CGFloat = 660
    static let listHeight: CGFloat = 432
    static let titleBarHeight: CGFloat = 56
    static let titleFont: CGFloat = 24
    static let subtitleFont: CGFloat = 20
    static let rowFont: CGFloat = 23
    static let arrowFont: CGFloat = 19
    static let rowHeight: CGFloat = 48
    static let rowSpacing: CGFloat = 6
    static let sectionPadH: CGFloat = 24
    static let sectionPadV: CGFloat = 18
    static let legendFont: CGFloat = 17
    static let buttonFont: CGFloat = 22
    static let buttonMinWidth: CGFloat = 140
    static let buttonHeight: CGFloat = 48
    static let hudFont: CGFloat = 26
    static let hudBottomPad: CGFloat = 64
    static let introPromptFont: CGFloat = 26
    static let introBottomPad: CGFloat = 64
    static let introMaxW: CGFloat = 1080
    static let introMaxH: CGFloat = 340
    #elseif os(iOS)
    static let screenHPad: CGFloat = 16
    static let screenVPad: CGFloat = 16
    static let panelWidth: CGFloat = 356
    static let listHeight: CGFloat = 276
    static let titleBarHeight: CGFloat = 40
    static let titleFont: CGFloat = 15
    static let subtitleFont: CGFloat = 13
    static let rowFont: CGFloat = 15
    static let arrowFont: CGFloat = 13
    static let rowHeight: CGFloat = 36
    static let rowSpacing: CGFloat = 4
    static let sectionPadH: CGFloat = 14
    static let sectionPadV: CGFloat = 10
    static let legendFont: CGFloat = 11
    static let buttonFont: CGFloat = 14
    static let buttonMinWidth: CGFloat = 84
    static let buttonHeight: CGFloat = 36
    static let hudFont: CGFloat = 16
    static let hudBottomPad: CGFloat = 44
    static let introPromptFont: CGFloat = 14
    static let introBottomPad: CGFloat = 44
    static let introMaxW: CGFloat = 520
    static let introMaxH: CGFloat = 180
    #else
    static let screenHPad: CGFloat = 32
    static let screenVPad: CGFloat = 32
    static let panelWidth: CGFloat = 440
    static let listHeight: CGFloat = 288
    static let titleBarHeight: CGFloat = 40
    static let titleFont: CGFloat = 16
    static let subtitleFont: CGFloat = 14
    static let rowFont: CGFloat = 15
    static let arrowFont: CGFloat = 13
    static let rowHeight: CGFloat = 34
    static let rowSpacing: CGFloat = 4
    static let sectionPadH: CGFloat = 16
    static let sectionPadV: CGFloat = 12
    static let legendFont: CGFloat = 12
    static let buttonFont: CGFloat = 14
    static let buttonMinWidth: CGFloat = 92
    static let buttonHeight: CGFloat = 34
    static let hudFont: CGFloat = 16
    static let hudBottomPad: CGFloat = 36
    static let introPromptFont: CGFloat = 16
    static let introBottomPad: CGFloat = 36
    static let introMaxW: CGFloat = 680
    static let introMaxH: CGFloat = 220
    #endif
}

private final class DisplaySleepController {
    #if os(macOS)
    private var assertionID: IOPMAssertionID = 0
    private var isHeld = false

    deinit {
        setPreventSleep(false)
    }
    #endif

    func setPreventSleep(_ prevent: Bool) {
        #if canImport(UIKit)
        UIApplication.shared.isIdleTimerDisabled = prevent
        #elseif os(macOS)
        if prevent && !isHeld {
            let reason = "StarfieldTV active screensaver" as CFString
            let result = IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                reason,
                &assertionID
            )
            isHeld = (result == kIOReturnSuccess)
        } else if !prevent && isHeld {
            IOPMAssertionRelease(assertionID)
            assertionID = 0
            isHeld = false
        }
        #endif
    }
}

extension Notification.Name {
    static let starfieldStepNextMode = Notification.Name("StarfieldStepNextMode")
}

private struct AutoCycleKey: Equatable {
    let interval: AutoCycleInterval
    let active: Bool
}

private struct SleepTimerKey: Equatable {
    let option: SleepTimerOption
    let active: Bool
}

struct StarfieldScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage("screensaverPack") private var pack: ScreensaverPack = .featured
    @AppStorage("screensaverMode") private var mode: ScreensaverMode = .pipes3D
    @AppStorage("renderMode") private var renderMode: RenderMode = .hiDef
    @AppStorage("displayAspect") private var displayAspect: DisplayAspect = .fill
    @AppStorage("retroFilterMode") private var filterMode: RetroFilterMode = .off
    @AppStorage("starSpeedPreset") private var speed: StarSpeed = .normal
    @AppStorage("starDensity") private var density: StarDensity = .normal
    @AppStorage("displayPalette") private var palette: DisplayPalette = .ega
    @AppStorage("crtScanlines") private var scanlines = false
    @AppStorage("ambientSound") private var sound: AmbientSoundMode = .off
    @AppStorage("clockFormat") private var clockFormat: ClockFormat = .off
    @AppStorage("autoCycleInterval") private var autoCycle: AutoCycleInterval = .off
    @AppStorage("mazeTheme") private var mazeTheme: MazeThemeOption = .auto
    @AppStorage("mazeOverlay") private var mazeOverlay = false
    @AppStorage("pipeJoint") private var pipeJoint: PipeJointOption = .mixed
    @AppStorage("pipeSurface") private var pipeSurface: PipeSurfaceOption = .auto
    @AppStorage("toastDarkness") private var toastDarkness: ToastDarknessOption = .medium
    @AppStorage("textSpin") private var textSpin: TextSpinOption = .auto
    @AppStorage("textSurface") private var textSurface: TextSurfaceOption = .chrome
    @AppStorage("flurryPreset") private var flurryPreset: FlurryPresetOption = .classic

    private var saverOptions: SaverOptions {
        SaverOptions(
            mazeTheme: mazeTheme,
            mazeOverlay: mazeOverlay,
            pipeJoint: pipeJoint,
            pipeSurface: pipeSurface,
            toastDarkness: toastDarkness,
            textSpin: textSpin,
            textSurface: textSurface,
            flurryPreset: flurryPreset
        )
    }

    private var saverOptionsBinding: Binding<SaverOptions> {
        Binding(
            get: { saverOptions },
            set: { next in
                mazeTheme = next.mazeTheme
                mazeOverlay = next.mazeOverlay
                pipeJoint = next.pipeJoint
                pipeSurface = next.pipeSurface
                toastDarkness = next.toastDarkness
                textSpin = next.textSpin
                textSurface = next.textSurface
                flurryPreset = next.flurryPreset
            }
        )
    }

    @State private var sleepController = DisplaySleepController()
    @State private var sleepTimer: SleepTimerOption = .off
    @State private var sleepFadeOpacity: Double = 0
    @State private var sleepExpired = false
    @State private var transitionVeil: Double = 0
    @State private var paused = false
    @State private var showIntro: Bool = {
        #if DEBUG
        return !CommandLine.arguments.contains("-openSetup")
        #else
        return true
        #endif
    }()
    @State private var showControls: Bool = {
        #if DEBUG
        return CommandLine.arguments.contains("-openSetup")
        #else
        return false
        #endif
    }()
    @State private var saved = SettingsSnapshot()
    @State private var hudMessage: String?
    @State private var hudToken = 0
    @FocusState private var canvasFocused: Bool

    private var isSimulationPaused: Bool {
        paused || sleepExpired || scenePhase != .active
    }

    private var autoCycleKey: AutoCycleKey {
        AutoCycleKey(
            interval: autoCycle,
            active: scenePhase == .active && !paused && !sleepExpired && !showControls && !showIntro
        )
    }

    private var sleepTimerKey: SleepTimerKey {
        SleepTimerKey(
            option: sleepTimer,
            active: scenePhase == .active && !paused && !sleepExpired
        )
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            StarfieldView(
                speed: speed,
                paused: isSimulationPaused,
                reduceMotion: reduceMotion,
                mode: mode,
                density: density,
                palette: palette,
                scanlines: scanlines,
                clockFormat: clockFormat,
                renderMode: renderMode,
                displayAspect: displayAspect,
                filterMode: filterMode,
                saverOptions: saverOptions
            )
            .equatable()
            .ignoresSafeArea()

            if transitionVeil > 0.001 {
                Color.black
                    .opacity(transitionVeil)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            if sleepFadeOpacity > 0.001 {
                Color.black
                    .opacity(sleepFadeOpacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            if clockFormat != .off && !showIntro {
                #if os(iOS)
                RetroClockOverlay(format: clockFormat, palette: palette)
                    .transition(.opacity)
                #else
                RetroClockOverlay(format: clockFormat, palette: palette)
                    .ignoresSafeArea()
                    .transition(.opacity)
                #endif
            }

            if !showControls {
                #if os(iOS)
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) {
                        togglePlayback()
                    }
                    .onTapGesture(count: 1) {
                        if showIntro { showIntro = false }
                        openSettings()
                    }
                    .gesture(
                        DragGesture(minimumDistance: 44)
                            .onEnded { value in
                                let dx = value.translation.width
                                let dy = value.translation.height
                                if abs(dx) > abs(dy) {
                                    handleCanvasDirection(dx < 0 ? .right : .left)
                                } else {
                                    handleCanvasDirection(dy < 0 ? .up : .down)
                                }
                            }
                    )
                    .accessibilityLabel("Starfield screensaver. Tap for setup or swipe to switch.")
                #else
                Button {
                    if showIntro { showIntro = false }
                    openSettings()
                } label: {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(FlatButtonStyle())
                .focusEffectDisabled()
                .focused($canvasFocused)
                .defaultFocus($canvasFocused, true)
                .accessibilityLabel("Starfield screensaver. Press Select for setup.")
                #endif
            } else {
                #if os(macOS) || os(iOS)
                // Tapping or clicking outside the inspector accepts and closes Setup
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: acceptSettings)
                #endif
            }

            if showIntro {
                IntroOverlay(palette: palette)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            } else if showControls {
                HStack(spacing: 0) {
                    #if os(iOS)
                    ScrollView(.vertical, showsIndicators: false) {
                        SetupPanel(
                            pack: $pack,
                            mode: $mode,
                            renderMode: $renderMode,
                            displayAspect: $displayAspect,
                            filterMode: $filterMode,
                            saverOptions: saverOptionsBinding,
                            speed: $speed,
                            density: $density,
                            palette: $palette,
                            scanlines: $scanlines,
                            sound: $sound,
                            clockFormat: $clockFormat,
                            autoCycle: $autoCycle,
                            sleepTimer: $sleepTimer,
                            paused: $paused,
                            onReset: resetToDefaults,
                            onCancel: cancelSettings,
                            onDone: acceptSettings
                        )
                        .padding(.trailing, 8)
                        .padding(.bottom, 8)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    #else
                    SetupPanel(
                        pack: $pack,
                        mode: $mode,
                        renderMode: $renderMode,
                        displayAspect: $displayAspect,
                        filterMode: $filterMode,
                        saverOptions: saverOptionsBinding,
                        speed: $speed,
                        density: $density,
                        palette: $palette,
                        scanlines: $scanlines,
                        sound: $sound,
                        clockFormat: $clockFormat,
                        autoCycle: $autoCycle,
                        sleepTimer: $sleepTimer,
                        paused: $paused,
                        onReset: resetToDefaults,
                        onCancel: cancelSettings,
                        onDone: acceptSettings
                    )
                    #endif
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, UIMetrics.screenHPad)
                .padding(.vertical, UIMetrics.screenVPad)
                .transition(.opacity)
            } else if let hudMessage {
                VStack {
                    Spacer()
                    QuickStatusHUD(message: hudMessage, palette: palette)
                        .padding(.bottom, UIMetrics.hudBottomPad)
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }
        }
        .onAppear {
            if scanlines && filterMode == .off {
                filterMode = .crtTrinitron
                scanlines = false
            }
            #if DEBUG
            if showControls {
                saved = currentSnapshot()
            }
            #endif
            updateIdleState()
        }
        .onDisappear {
            sleepController.setPreventSleep(false)
            RetroAmbientAudio.shared.stop()
        }
        .onChange(of: paused) { _, _ in
            updateIdleState()
        }
        .onChange(of: sleepExpired) { _, _ in
            updateIdleState()
        }
        .onChange(of: sound) { _, _ in
            updateAudioState()
        }
        .onChange(of: mode) { _, _ in
            updateAudioState()
        }
        .onChange(of: scenePhase) { _, _ in
            updateIdleState()
        }
        .onChange(of: showControls) { _, visible in
            if !visible {
                canvasFocused = true
            }
            updateIdleState()
        }
        .onReceive(NotificationCenter.default.publisher(for: .starfieldStepNextMode)) { _ in
            wakeIfSleeping()
            stepModeWithCrossfade(by: 1)
            showHUD(mode.rawValue)
        }
        #if os(tvOS) || os(macOS)
        .onMoveCommand { direction in
            guard !showControls else { return }
            handleCanvasDirection(direction)
        }
        #endif
        #if os(iOS)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        #endif
        #if os(tvOS)
        .onPlayPauseCommand(perform: togglePlayback)
        .onExitCommand(perform: showControls ? cancelSettings : (showIntro ? dismissIntro : nil))
        #endif
        #if os(macOS)
        .onKeyPress(.space) {
            togglePlayback()
            return .handled
        }
        .onKeyPress(.escape) {
            if showControls {
                cancelSettings()
                return .handled
            } else if showIntro {
                dismissIntro()
                return .handled
            }
            return .ignored
        }
        .onKeyPress(.leftArrow) {
            guard !showControls else { return .ignored }
            handleCanvasDirection(.left)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            guard !showControls else { return .ignored }
            handleCanvasDirection(.right)
            return .handled
        }
        .onKeyPress(.upArrow) {
            guard !showControls else { return .ignored }
            handleCanvasDirection(.up)
            return .handled
        }
        .onKeyPress(.downArrow) {
            guard !showControls else { return .ignored }
            handleCanvasDirection(.down)
            return .handled
        }
        .onKeyPress("m") {
            guard !showControls, mode == .maze3D else { return .ignored }
            mazeOverlay.toggle()
            showHUD(mazeOverlay ? "Maze Map On" : "Maze Map Off")
            return .handled
        }
        .onKeyPress("4") {
            guard !showControls else { return .ignored }
            displayAspect = displayAspect.stepped(by: 1)
            showHUD("Aspect \(displayAspect.rawValue)")
            return .handled
        }
        #endif
        .task(id: showIntro) {
            guard showIntro else { return }
            try? await Task.sleep(for: .seconds(3.5))
            guard !Task.isCancelled else { return }
            dismissIntro()
        }
        .task(id: hudToken) {
            guard hudMessage != nil else { return }
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.22)) {
                hudMessage = nil
            }
        }
        .task(id: autoCycleKey) {
            guard autoCycleKey.active, let seconds = autoCycleKey.interval.seconds else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { return }
                stepModeWithCrossfade(by: 1)
            }
        }
        .task(id: sleepTimerKey) {
            guard sleepTimerKey.active, let totalSeconds = sleepTimerKey.option.seconds else { return }
            let leadWait = max(0, totalSeconds - 10)
            if leadWait > 0 {
                try? await Task.sleep(for: .seconds(leadWait))
                guard !Task.isCancelled else { return }
            }
            withAnimation(.linear(duration: 10.0)) {
                sleepFadeOpacity = 1.0
            }
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled else { return }
            sleepExpired = true
        }
        .preferredColorScheme(.dark)
    }

    #if os(iOS)
    private enum MoveCommandDirection {
        case left, right, up, down
    }
    #endif

    private func wakeIfSleeping() {
        if sleepExpired || sleepFadeOpacity > 0 {
            sleepExpired = false
            sleepTimer = .off
            withAnimation(.easeOut(duration: 0.2)) {
                sleepFadeOpacity = 0
            }
        }
    }

    private func stepModeWithCrossfade(by delta: Int) {
        if reduceMotion {
            mode = mode.stepped(by: delta, in: pack)
            return
        }
        withAnimation(.easeIn(duration: 0.14)) {
            transitionVeil = 0.92
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            mode = mode.stepped(by: delta, in: pack)
            withAnimation(.easeOut(duration: 0.22)) {
                transitionVeil = 0
            }
        }
    }

    private func handleCanvasDirection(_ direction: MoveCommandDirection) {
        wakeIfSleeping()
        if showIntro {
            withAnimation(.easeOut(duration: 0.2)) { showIntro = false }
        }
        switch direction {
        case .left:
            stepModeWithCrossfade(by: -1)
            showHUD(mode.stepped(by: -1, in: pack).rawValue)
        case .right:
            stepModeWithCrossfade(by: 1)
            showHUD(mode.stepped(by: 1, in: pack).rawValue)
        case .up:
            let next = speed.stepped(by: 1)
            if next != speed { speed = next }
            showHUD("Speed \(speed.label)")
        case .down:
            let next = speed.stepped(by: -1)
            if next != speed { speed = next }
            showHUD("Speed \(speed.label)")
        #if os(tvOS) || os(macOS)
        @unknown default:
            openSettings()
        #endif
        }
    }

    private func togglePlayback() {
        wakeIfSleeping()
        if showIntro {
            dismissIntro()
        } else {
            paused.toggle()
            if !showControls {
                showHUD(paused ? "Paused" : "Resumed")
            }
        }
    }

    private func currentSnapshot() -> SettingsSnapshot {
        SettingsSnapshot(
            pack: pack,
            mode: mode,
            renderMode: renderMode,
            displayAspect: displayAspect,
            filterMode: filterMode,
            speed: speed,
            density: density,
            palette: palette,
            scanlines: scanlines,
            sound: sound,
            clockFormat: clockFormat,
            autoCycle: autoCycle,
            sleepTimer: sleepTimer,
            saverOptions: saverOptions,
            paused: paused
        )
    }

    private func updateAudioState() {
        let activeAudio = (scenePhase == .active && !paused && !sleepExpired)
        RetroAmbientAudio.shared.update(enabled: sound == .ambient, mode: mode, active: activeAudio)
    }

    private func updateIdleState() {
        let activeUnpaused = (scenePhase == .active && !paused && !sleepExpired && !showControls)
        sleepController.setPreventSleep(activeUnpaused)
        updateAudioState()
        #if os(macOS)
        NSCursor.setHiddenUntilMouseMoves(activeUnpaused)
        #endif
    }

    private func showHUD(_ text: String) {
        hudToken += 1
        withAnimation(.easeOut(duration: 0.14)) {
            hudMessage = text
        }
    }

    private func dismissIntro() {
        withAnimation(.easeInOut(duration: 0.32)) { showIntro = false }
    }

    private func openSettings() {
        wakeIfSleeping()
        hudMessage = nil
        saved = currentSnapshot()
        withAnimation(.easeOut(duration: 0.16)) { showControls = true }
    }

    private func resetToDefaults() {
        pack = .featured
        mode = .pipes3D
        renderMode = .hiDef
        displayAspect = .fill
        filterMode = .off
        palette = .ega
        speed = .normal
        density = .normal
        scanlines = false
        sound = .off
        clockFormat = .off
        autoCycle = .off
        sleepTimer = .off
        sleepExpired = false
        sleepFadeOpacity = 0
        mazeTheme = .auto
        mazeOverlay = false
        pipeJoint = .mixed
        pipeSurface = .auto
        toastDarkness = .medium
        textSpin = .auto
        textSurface = .chrome
        flurryPreset = .classic
        paused = false
    }

    private func acceptSettings() {
        withAnimation(.easeOut(duration: 0.16)) { showControls = false }
    }

    private func cancelSettings() {
        pack = saved.pack
        mode = saved.mode
        renderMode = saved.renderMode
        displayAspect = saved.displayAspect
        filterMode = saved.filterMode
        speed = saved.speed
        density = saved.density
        palette = saved.palette
        scanlines = saved.scanlines
        sound = saved.sound
        clockFormat = saved.clockFormat
        autoCycle = saved.autoCycle
        sleepTimer = saved.sleepTimer
        mazeTheme = saved.saverOptions.mazeTheme
        mazeOverlay = saved.saverOptions.mazeOverlay
        pipeJoint = saved.saverOptions.pipeJoint
        pipeSurface = saved.saverOptions.pipeSurface
        toastDarkness = saved.saverOptions.toastDarkness
        textSpin = saved.saverOptions.textSpin
        textSurface = saved.saverOptions.textSurface
        flurryPreset = saved.saverOptions.flurryPreset
        paused = saved.paused
        withAnimation(.easeOut(duration: 0.16)) { showControls = false }
    }
}

private enum SetupTab: Hashable {
    case modes
    case settings
}

private enum SetupItem: Hashable {
    case tabModes
    case tabSettings
    case pack
    case modeRow(ScreensaverMode)
    case render
    case aspect
    case palette
    case speed
    case density
    case scanlines
    case saverOpt1
    case saverOpt2
    case sound
    case clock
    case autoCycle
    case sleepTimer
    case motion
    case done
    case cancel
    case reset

    static let settingsRows: [SetupItem] = [
        .render, .aspect, .palette, .speed, .density, .scanlines, .saverOpt1, .saverOpt2, .sound, .clock, .autoCycle, .sleepTimer, .motion
    ]
}

struct SetupPanel: View {
    @Binding var pack: ScreensaverPack
    @Binding var mode: ScreensaverMode
    @Binding var renderMode: RenderMode
    var displayAspect: Binding<DisplayAspect> = .constant(.fill)
    var filterMode: Binding<RetroFilterMode> = .constant(.off)
    var saverOptions: Binding<SaverOptions> = .constant(SaverOptions())
    @Binding var speed: StarSpeed
    @Binding var density: StarDensity
    @Binding var palette: DisplayPalette
    @Binding var scanlines: Bool
    @Binding var sound: AmbientSoundMode
    @Binding var clockFormat: ClockFormat
    @Binding var autoCycle: AutoCycleInterval
    @Binding var sleepTimer: SleepTimerOption
    @Binding var paused: Bool
    let onReset: () -> Void
    let onCancel: () -> Void
    let onDone: () -> Void

    @State private var tab: SetupTab = .modes
    @FocusState private var focus: SetupItem?
    @Namespace private var footerScope

    private var activeModes: [ScreensaverMode] {
        pack.modes
    }

    private var modePositionLabel: String {
        let pool = activeModes
        if let idx = pool.firstIndex(of: mode) {
            return "\(idx + 1)/\(pool.count)"
        }
        return "1/\(pool.count)"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Title Bar with live mode counter
            HStack {
                Text("STARFIELD.EXE")
                    .font(.system(size: UIMetrics.titleFont, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.titleBarText)
                Spacer()
                Text(modePositionLabel)
                    .font(.system(size: UIMetrics.subtitleFont, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.titleBarText.opacity(0.90))
            }
            .padding(.horizontal, UIMetrics.sectionPadH)
            .frame(height: UIMetrics.titleBarHeight)
            .background(palette.titleBarBackground)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.borderOuter).frame(height: 2)
            }

            // Tab switcher: Modes | Settings
            HStack(spacing: 8) {
                tabButton("Modes", target: .modes, item: .tabModes)
                tabButton("Settings", target: .settings, item: .tabSettings)
            }
            .padding(.horizontal, UIMetrics.sectionPadH)
            .padding(.top, UIMetrics.sectionPadV)
            .padding(.bottom, 8)
            #if os(tvOS)
            .focusSection()
            #endif

            Rectangle()
                .fill(palette.borderInner)
                .frame(height: 2)
                .padding(.horizontal, UIMetrics.sectionPadH)

            if tab == .modes {
                VStack(spacing: 10) {
                    stepperRow("Pack", value: pack.rawValue, item: .pack) { delta in
                        stepPack(by: delta)
                    }

                    ScrollViewReader { proxy in
                        ScrollView(.vertical, showsIndicators: true) {
                            VStack(spacing: 4) {
                                ForEach(Array(activeModes.enumerated()), id: \.element.id) { idx, itemMode in
                                    modeListRow(index: idx + 1, itemMode: itemMode)
                                        .id(itemMode)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .frame(height: UIMetrics.listHeight)
                        .onAppear {
                            proxy.scrollTo(mode, anchor: .center)
                        }
                        .onChange(of: mode) { _, newMode in
                            withAnimation(.easeOut(duration: 0.12)) {
                                proxy.scrollTo(newMode, anchor: .center)
                            }
                        }
                    }
                    #if os(tvOS)
                    .focusSection()
                    #endif
                }
                .padding(.horizontal, UIMetrics.sectionPadH)
                .padding(.vertical, UIMetrics.sectionPadV)
                #if os(tvOS) || os(macOS)
                .onMoveCommand { direction in
                    switch direction {
                    case .left:
                        stepPack(by: -1)
                    case .right:
                        stepPack(by: 1)
                    default:
                        break
                    }
                }
                #endif
            } else {
                VStack(spacing: UIMetrics.rowSpacing) {
                    stepperRow("Render", value: renderMode.rawValue, item: .render) { delta in
                        renderMode = renderMode.stepped(by: delta)
                    }
                    stepperRow("Aspect", value: displayAspect.wrappedValue.rawValue, item: .aspect) { delta in
                        displayAspect.wrappedValue = displayAspect.wrappedValue.stepped(by: delta)
                    }
                    stepperRow("Palette", value: palette.rawValue, item: .palette) { delta in
                        palette = palette.stepped(by: delta)
                    }
                    stepperRow("Speed", value: speed.label, item: .speed) { delta in
                        speed = speed.stepped(by: delta, wrap: true)
                    }
                    stepperRow("Density", value: density.rawValue, item: .density) { delta in
                        density = density.stepped(by: delta)
                    }
                    stepperRow("Filter", value: filterMode.wrappedValue.rawValue, item: .scanlines) { delta in
                        filterMode.wrappedValue = filterMode.wrappedValue.stepped(by: delta)
                        scanlines = filterMode.wrappedValue == .crtTrinitron
                    }
                    if mode == .maze3D {
                        stepperRow("Theme", value: saverOptions.wrappedValue.mazeTheme.rawValue, item: .saverOpt1) { delta in
                            saverOptions.wrappedValue.mazeTheme = saverOptions.wrappedValue.mazeTheme.stepped(by: delta)
                        }
                        stepperRow("Map", value: saverOptions.wrappedValue.mazeOverlay ? "On" : "Off", item: .saverOpt2) { _ in
                            saverOptions.wrappedValue.mazeOverlay.toggle()
                        }
                    } else if mode == .pipes3D {
                        stepperRow("Joints", value: saverOptions.wrappedValue.pipeJoint.rawValue, item: .saverOpt1) { delta in
                            saverOptions.wrappedValue.pipeJoint = saverOptions.wrappedValue.pipeJoint.stepped(by: delta)
                        }
                        stepperRow("Surface", value: saverOptions.wrappedValue.pipeSurface.rawValue, item: .saverOpt2) { delta in
                            saverOptions.wrappedValue.pipeSurface = saverOptions.wrappedValue.pipeSurface.stepped(by: delta)
                        }
                    } else if mode == .adToasters {
                        stepperRow("Toast", value: saverOptions.wrappedValue.toastDarkness.rawValue, item: .saverOpt1) { delta in
                            saverOptions.wrappedValue.toastDarkness = saverOptions.wrappedValue.toastDarkness.stepped(by: delta)
                        }
                    } else if mode == .text3D {
                        stepperRow("Motion", value: saverOptions.wrappedValue.textSpin.rawValue, item: .saverOpt1) { delta in
                            saverOptions.wrappedValue.textSpin = saverOptions.wrappedValue.textSpin.stepped(by: delta)
                        }
                        stepperRow("Surface", value: saverOptions.wrappedValue.textSurface.rawValue, item: .saverOpt2) { delta in
                            saverOptions.wrappedValue.textSurface = saverOptions.wrappedValue.textSurface.stepped(by: delta)
                        }
                    } else if mode == .osxFlurry {
                        stepperRow("Preset", value: saverOptions.wrappedValue.flurryPreset.rawValue, item: .saverOpt1) { delta in
                            saverOptions.wrappedValue.flurryPreset = saverOptions.wrappedValue.flurryPreset.stepped(by: delta)
                        }
                    }
                    stepperRow("Sound", value: sound.rawValue, item: .sound) { delta in
                        sound = sound.stepped(by: delta)
                    }
                    stepperRow("Clock", value: clockFormat.rawValue, item: .clock) { delta in
                        clockFormat = clockFormat.stepped(by: delta)
                    }
                    stepperRow("Auto-Cycle", value: autoCycle.rawValue, item: .autoCycle) { delta in
                        autoCycle = autoCycle.stepped(by: delta)
                    }
                    stepperRow("Sleep", value: sleepTimer.rawValue, item: .sleepTimer) { delta in
                        sleepTimer = sleepTimer.stepped(by: delta)
                    }
                    stepperRow("Motion", value: paused ? "Paused" : "Running", item: .motion) { _ in
                        paused.toggle()
                    }
                }
                .frame(minHeight: UIMetrics.listHeight + UIMetrics.rowHeight + 10, alignment: .top)
                .padding(.horizontal, UIMetrics.sectionPadH)
                .padding(.vertical, UIMetrics.sectionPadV)
                #if os(tvOS)
                .focusSection()
                #endif
                #if os(tvOS) || os(macOS)
                .onMoveCommand { direction in
                    switch direction {
                    case .left:
                        stepFocusedItem(by: -1)
                    case .right:
                        stepFocusedItem(by: 1)
                    default:
                        break
                    }
                }
                #endif
            }

            Rectangle()
                .fill(palette.borderInner)
                .frame(height: 2)
                .padding(.horizontal, UIMetrics.sectionPadH)

            VStack(alignment: .leading, spacing: 12) {
                #if os(tvOS)
                let legend = tab == .modes
                    ? "↑↓ preview  ·  Select view  ·  ◀▶ pack  ·  Menu revert"
                    : "◀▶ adjust  ·  Select view  ·  Menu revert"
                #elseif os(iOS)
                let legend = tab == .modes
                    ? "Tap mode to view  ·  ◀▶ switch pack"
                    : "◀▶ adjust  ·  Tap row or outside to view"
                #else
                let legend = tab == .modes
                    ? "↑↓ preview  ·  Click or Return view  ·  ◀▶ pack"
                    : "◀▶ adjust  ·  Click row or Return to view"
                #endif
                Text(legend)
                    .font(.system(size: UIMetrics.legendFont, weight: .regular, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)

                HStack(spacing: 12) {
                    actionButton("Done", item: .done, isDefault: true, action: onDone)
                        #if os(tvOS)
                        .prefersDefaultFocus(true, in: footerScope)
                        #endif
                    actionButton("Cancel", item: .cancel, action: onCancel)
                    Spacer(minLength: 0)
                    actionButton("Reset", item: .reset, action: onReset)
                }
                #if os(tvOS)
                .focusScope(footerScope)
                .focusSection()
                #endif
            }
            .padding(.horizontal, UIMetrics.sectionPadH)
            .padding(.vertical, UIMetrics.sectionPadV)
        }
        #if os(iOS)
        .frame(maxWidth: UIMetrics.panelWidth)
        #else
        .frame(width: UIMetrics.panelWidth)
        #endif
        .background(Color.black.opacity(0.92))
        .overlay(Rectangle().stroke(palette.borderOuter, lineWidth: 2))
        .overlay(Rectangle().stroke(palette.borderInner, lineWidth: 2).padding(6))
        .background(alignment: .topLeading) {
            Canvas { context, size in
                var shadow = Path()
                shadow.addRect(CGRect(x: size.width - 8, y: 8, width: 8, height: size.height - 8))
                shadow.addRect(CGRect(x: 8, y: size.height - 8, width: size.width - 16, height: 8))
                context.fill(shadow, with: .color(palette.borderInner.opacity(0.75)))
            }
            .padding(.trailing, -8)
            .padding(.bottom, -8)
            .allowsHitTesting(false)
        }
        .defaultFocus($focus, .modeRow(mode))
        .onChange(of: focus) { _, newFocus in
            // Live-preview focused screensaver as user scrolls the mode list on Apple TV / keyboard
            if case .modeRow(let focusedMode) = newFocus, mode != focusedMode {
                mode = focusedMode
            }
        }
        #if os(macOS)
        .onKeyPress(.leftArrow) {
            if tab == .modes {
                stepPack(by: -1)
                return .handled
            }
            guard let focus, SetupItem.settingsRows.contains(focus) else { return .ignored }
            stepFocusedItem(by: -1)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            if tab == .modes {
                stepPack(by: 1)
                return .handled
            }
            guard let focus, SetupItem.settingsRows.contains(focus) else { return .ignored }
            stepFocusedItem(by: 1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            if tab == .modes {
                mode = mode.stepped(by: 1, in: pack)
                focus = .modeRow(mode)
                return .handled
            }
            moveMacFocus(by: 1)
            return .handled
        }
        .onKeyPress(.upArrow) {
            if tab == .modes {
                mode = mode.stepped(by: -1, in: pack)
                focus = .modeRow(mode)
                return .handled
            }
            moveMacFocus(by: -1)
            return .handled
        }
        .onKeyPress(.return) {
            onDone()
            return .handled
        }
        #endif
    }

    private func stepPack(by delta: Int) {
        let next = pack.stepped(by: delta)
        pack = next
        if !next.modes.contains(mode), let first = next.modes.first {
            mode = first
        }
        if case .modeRow = focus {
            focus = .modeRow(mode)
        }
    }

    private var visibleSettingsRows: [SetupItem] {
        var rows: [SetupItem] = [.render, .aspect, .palette, .speed, .density, .scanlines]
        switch mode {
        case .maze3D, .pipes3D, .text3D:
            rows.append(contentsOf: [.saverOpt1, .saverOpt2])
        case .adToasters, .osxFlurry:
            rows.append(.saverOpt1)
        default:
            break
        }
        rows.append(contentsOf: [.sound, .clock, .autoCycle, .sleepTimer, .motion])
        return rows
    }

    #if os(macOS)
    private func moveMacFocus(by delta: Int) {
        let order: [SetupItem] = visibleSettingsRows + [.done, .cancel, .reset]
        guard let current = focus, let idx = order.firstIndex(of: current) else {
            focus = .render
            return
        }
        let next = min(max(idx + delta, 0), order.count - 1)
        focus = order[next]
    }
    #endif

    private func stepFocusedItem(by delta: Int) {
        switch focus {
        case .pack: stepPack(by: delta)
        case .render: renderMode = renderMode.stepped(by: delta)
        case .aspect: displayAspect.wrappedValue = displayAspect.wrappedValue.stepped(by: delta)
        case .palette: palette = palette.stepped(by: delta)
        case .speed: speed = speed.stepped(by: delta, wrap: true)
        case .density: density = density.stepped(by: delta)
        case .scanlines:
            filterMode.wrappedValue = filterMode.wrappedValue.stepped(by: delta)
            scanlines = filterMode.wrappedValue == .crtTrinitron
        case .saverOpt1:
            switch mode {
            case .maze3D: saverOptions.wrappedValue.mazeTheme = saverOptions.wrappedValue.mazeTheme.stepped(by: delta)
            case .pipes3D: saverOptions.wrappedValue.pipeJoint = saverOptions.wrappedValue.pipeJoint.stepped(by: delta)
            case .adToasters: saverOptions.wrappedValue.toastDarkness = saverOptions.wrappedValue.toastDarkness.stepped(by: delta)
            case .text3D: saverOptions.wrappedValue.textSpin = saverOptions.wrappedValue.textSpin.stepped(by: delta)
            case .osxFlurry: saverOptions.wrappedValue.flurryPreset = saverOptions.wrappedValue.flurryPreset.stepped(by: delta)
            default: break
            }
        case .saverOpt2:
            switch mode {
            case .maze3D: saverOptions.wrappedValue.mazeOverlay.toggle()
            case .pipes3D: saverOptions.wrappedValue.pipeSurface = saverOptions.wrappedValue.pipeSurface.stepped(by: delta)
            case .text3D: saverOptions.wrappedValue.textSurface = saverOptions.wrappedValue.textSurface.stepped(by: delta)
            default: break
            }
        case .sound: sound = sound.stepped(by: delta)
        case .clock: clockFormat = clockFormat.stepped(by: delta)
        case .autoCycle: autoCycle = autoCycle.stepped(by: delta)
        case .sleepTimer: sleepTimer = sleepTimer.stepped(by: delta)
        case .motion: paused.toggle()
        default: break
        }
    }

    private func tabButton(_ title: String, target: SetupTab, item: SetupItem) -> some View {
        let isActive = tab == target
        let isFocused = focus == item
        return Button {
            tab = target
            focus = item
        } label: {
            Text(title)
                .font(.system(size: UIMetrics.buttonFont, weight: isActive ? .bold : .medium, design: .monospaced))
                .foregroundStyle(isFocused ? palette.focusText : (isActive ? palette.accent : palette.secondaryText))
                .frame(maxWidth: .infinity, minHeight: UIMetrics.rowHeight)
                .background(isFocused ? palette.focusBackground : (isActive ? palette.borderInner.opacity(0.45) : Color.clear))
                .overlay(Rectangle().stroke(isFocused || isActive ? palette.borderOuter : palette.borderInner, lineWidth: isFocused ? 2 : 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(FlatButtonStyle())
        .focusEffectDisabled()
        .focused($focus, equals: item)
    }

    private func modeListRow(index: Int, itemMode: ScreensaverMode) -> some View {
        let item = SetupItem.modeRow(itemMode)
        let isFocused = focus == item
        let isActive = mode == itemMode
        return Button {
            mode = itemMode
            onDone()
        } label: {
            HStack(spacing: 10) {
                Text(String(format: "%02d", index))
                    .font(.system(size: UIMetrics.arrowFont, weight: .regular, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(isFocused ? palette.focusText.opacity(0.85) : palette.secondaryText)
                    .frame(width: UIMetrics.arrowFont * 2.1, alignment: .trailing)

                Text(itemMode.rawValue)
                    .font(.system(size: UIMetrics.rowFont, weight: (isFocused || isActive) ? .semibold : .regular, design: .monospaced))
                    .lineLimit(1)
                    .foregroundStyle(isFocused ? palette.focusText : (isActive ? palette.accent : palette.primaryText))

                Spacer(minLength: 8)

                if isActive {
                    Text("●")
                        .font(.system(size: UIMetrics.arrowFont, weight: .bold, design: .monospaced))
                        .foregroundStyle(isFocused ? palette.focusText : palette.accent)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: UIMetrics.rowHeight)
            .background(isFocused ? palette.focusBackground : (isActive ? palette.borderInner.opacity(0.28) : Color.clear))
            .overlay {
                if isFocused {
                    Rectangle().stroke(palette.borderOuter, lineWidth: 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(FlatButtonStyle())
        .focusEffectDisabled()
        .focused($focus, equals: item)
    }

    private func stepperRow(
        _ label: String,
        value: String,
        item: SetupItem,
        onStep: @escaping (Int) -> Void
    ) -> some View {
        let isFocused = focus == item
        #if os(tvOS)
        return Button {
            focus = item
            onDone()
        } label: {
            HStack(spacing: 12) {
                Text(label)
                    .font(.system(size: UIMetrics.rowFont, weight: .medium, design: .monospaced))
                    .foregroundStyle(isFocused ? palette.focusText : palette.primaryText)

                Spacer(minLength: 12)

                HStack(spacing: 6) {
                    Text(isFocused ? "◀" : " ")
                        .font(.system(size: UIMetrics.arrowFont, weight: .bold, design: .monospaced))
                        .foregroundStyle(isFocused ? palette.focusText : .clear)

                    Text(value)
                        .font(.system(size: UIMetrics.rowFont, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .lineLimit(1)
                        .foregroundStyle(isFocused ? palette.focusText : palette.accent)

                    Text(isFocused ? "▶" : " ")
                        .font(.system(size: UIMetrics.arrowFont, weight: .bold, design: .monospaced))
                        .foregroundStyle(isFocused ? palette.focusText : .clear)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: UIMetrics.rowHeight)
            .background(isFocused ? palette.focusBackground : Color.clear)
            .overlay {
                if isFocused {
                    Rectangle().stroke(palette.borderOuter, lineWidth: 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(FlatButtonStyle())
        .focusEffectDisabled()
        .focused($focus, equals: item)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onStep(1)
            case .decrement: onStep(-1)
            @unknown default: break
            }
        }
        #else
        return HStack(spacing: 8) {
            Button {
                focus = item
                onDone()
            } label: {
                HStack(spacing: 8) {
                    Text(label)
                        .font(.system(size: UIMetrics.rowFont, weight: .medium, design: .monospaced))
                        .foregroundStyle(isFocused ? palette.focusText : palette.primaryText)
                    Spacer(minLength: 8)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(FlatButtonStyle())
            .focusEffectDisabled()
            .focused($focus, equals: item)

            HStack(spacing: 4) {
                Button {
                    focus = item
                    onStep(-1)
                } label: {
                    Text("◀")
                        .font(.system(size: UIMetrics.arrowFont, weight: .bold, design: .monospaced))
                        .foregroundStyle(isFocused ? palette.focusText : palette.secondaryText)
                        .frame(width: 26, height: UIMetrics.rowHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(FlatButtonStyle())

                Button {
                    focus = item
                    onDone()
                } label: {
                    Text(value)
                        .font(.system(size: UIMetrics.rowFont, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .lineLimit(1)
                        .foregroundStyle(isFocused ? palette.focusText : palette.accent)
                        .contentShape(Rectangle())
                }
                .buttonStyle(FlatButtonStyle())

                Button {
                    focus = item
                    onStep(1)
                } label: {
                    Text("▶")
                        .font(.system(size: UIMetrics.arrowFont, weight: .bold, design: .monospaced))
                        .foregroundStyle(isFocused ? palette.focusText : palette.secondaryText)
                        .frame(width: 26, height: UIMetrics.rowHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(FlatButtonStyle())
            }
        }
        .padding(.horizontal, 12)
        .frame(height: UIMetrics.rowHeight)
        .background(isFocused ? palette.focusBackground : Color.clear)
        .overlay {
            if isFocused {
                Rectangle().stroke(palette.borderOuter, lineWidth: 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onStep(1)
            case .decrement: onStep(-1)
            @unknown default: break
            }
        }
        #endif
    }

    private func actionButton(
        _ title: String,
        item: SetupItem,
        isDefault: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        let isFocused = focus == item
        return Button {
            focus = item
            action()
        } label: {
            Text(title)
                .font(.system(size: UIMetrics.buttonFont, weight: isDefault ? .semibold : .medium, design: .monospaced))
                .foregroundStyle(isFocused ? palette.focusText : (isDefault ? palette.accent : palette.secondaryText))
                .frame(minWidth: UIMetrics.buttonMinWidth, minHeight: UIMetrics.buttonHeight)
                .padding(.horizontal, 12)
                .background(isFocused ? palette.focusBackground : Color.black)
                .overlay(Rectangle().stroke(isFocused ? palette.borderOuter : palette.borderInner, lineWidth: 2))
                .overlay {
                    if isDefault {
                        Rectangle()
                            .stroke(palette.borderOuter, lineWidth: 1)
                            .padding(-4)
                    }
                }
        }
        .buttonStyle(FlatButtonStyle())
        .focusEffectDisabled()
        .focused($focus, equals: item)
    }
}

private struct QuickStatusHUD: View {
    let message: String
    let palette: DisplayPalette

    var body: some View {
        Text(message)
            .font(.system(size: UIMetrics.hudFont, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(palette.accent)
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.88))
            .overlay(Rectangle().stroke(palette.borderOuter, lineWidth: 2))
            .overlay(Rectangle().stroke(palette.borderInner, lineWidth: 1).padding(4))
            .accessibilityLabel(message)
    }
}

private struct IntroOverlay: View {
    let palette: DisplayPalette

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            PixelWordmark(palette: palette)
                .frame(maxWidth: UIMetrics.introMaxW, maxHeight: UIMetrics.introMaxH)
            Spacer()
            #if os(tvOS)
            let prompt = "Press Select for setup  ·  Swipe to switch"
            #elseif os(iOS)
            let prompt = "Tap for setup  ·  Swipe to switch"
            #else
            let prompt = "Click or Return for setup  ·  Arrows to switch"
            #endif
            Text(prompt)
                .font(.system(size: UIMetrics.introPromptFont, weight: .medium, design: .monospaced))
                .foregroundStyle(palette.secondaryText)
                .padding(.bottom, UIMetrics.introBottomPad)
        }
        .padding(.horizontal, UIMetrics.screenHPad)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Starfield TV. Open setup or switch modes.")
    }
}

private struct PixelWordmark: View {
    let palette: DisplayPalette

    private static let glyphs: [Character: [String]] = [
        "S": [
            ".###.",
            "#...#",
            "#....",
            ".###.",
            "....#",
            "#...#",
            ".###."
        ],
        "T": [
            "#####",
            "..#..",
            "..#..",
            "..#..",
            "..#..",
            "..#..",
            "..#.."
        ],
        "A": [
            ".###.",
            "#...#",
            "#...#",
            "#####",
            "#...#",
            "#...#",
            "#...#"
        ],
        "R": [
            "####.",
            "#...#",
            "#...#",
            "####.",
            "#..#.",
            "#...#",
            "#...#"
        ],
        "F": [
            "#####",
            "#....",
            "#....",
            "####.",
            "#....",
            "#....",
            "#...."
        ],
        "I": [
            "#####",
            "..#..",
            "..#..",
            "..#..",
            "..#..",
            "..#..",
            "#####"
        ],
        "E": [
            "#####",
            "#....",
            "#....",
            "####.",
            "#....",
            "#....",
            "#####"
        ],
        "L": [
            "#....",
            "#....",
            "#....",
            "#....",
            "#....",
            "#....",
            "#####"
        ],
        "D": [
            "####.",
            "#...#",
            "#...#",
            "#...#",
            "#...#",
            "#...#",
            "####."
        ],
        "V": [
            "#...#",
            "#...#",
            "#...#",
            ".#.#.",
            ".#.#.",
            ".#.#.",
            "..#.."
        ]
    ]

    private static let wordmarkPath: Path = {
        var path = Path()

        func appendWord(_ word: String, yOffset: Int, totalCols: Int) {
            let wordCols = word.count * 6 - 1
            let xStart = (totalCols - wordCols) / 2
            for (index, ch) in word.enumerated() {
                guard let rows = glyphs[ch] else { continue }
                let gx = xStart + index * 6
                for (r, row) in rows.enumerated() {
                    for (c, bit) in row.enumerated() where bit == "#" {
                        path.addRect(CGRect(x: gx + c, y: yOffset + r, width: 1, height: 1))
                    }
                }
            }
        }

        let totalCols = 53 // "STARFIELD": 9 * 6 - 1
        appendWord("STARFIELD", yOffset: 0, totalCols: totalCols)
        appendWord("TV", yOffset: 10, totalCols: totalCols)
        return path
    }()

    var body: some View {
        Canvas { context, size in
            let cols: CGFloat = 53
            let rows: CGFloat = 17
            let cell = max(2, floor(min(size.width / cols, size.height / rows)))
            let ox = floor((size.width - cols * cell) / 2)
            let oy = floor((size.height - rows * cell) / 2)
            let shadowOffset = max(1, floor(cell * 0.5))

            var shadowContext = context
            shadowContext.translateBy(x: ox + shadowOffset, y: oy + shadowOffset)
            shadowContext.scaleBy(x: cell, y: cell)
            shadowContext.fill(Self.wordmarkPath, with: .color(palette.wordmarkShadow))

            var mainContext = context
            mainContext.translateBy(x: ox, y: oy)
            mainContext.scaleBy(x: cell, y: cell)
            mainContext.fill(Self.wordmarkPath, with: .color(palette.wordmarkPrimary))
        }
        .accessibilityLabel("Starfield TV")
    }
}
