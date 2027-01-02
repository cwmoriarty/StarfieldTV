import AppKit
import ScreenSaver
import SwiftUI

private let saverModuleID = "com.cwm.StarfieldSaver"

@MainActor
final class StarfieldSaverPreferences: ObservableObject {
    @Published var pack: ScreensaverPack = .featured { didSet { persistIfReady() } }
    @Published var mode: ScreensaverMode = .starfield { didSet { persistIfReady() } }
    @Published var renderMode: RenderMode = .hiDef { didSet { persistIfReady() } }
    @Published var displayAspect: DisplayAspect = .fill { didSet { persistIfReady() } }
    @Published var filterMode: RetroFilterMode = .off { didSet { persistIfReady() } }
    @Published var palette: DisplayPalette = .ega { didSet { persistIfReady() } }
    @Published var speed: StarSpeed = .normal { didSet { persistIfReady() } }
    @Published var density: StarDensity = .normal { didSet { persistIfReady() } }
    @Published var clockFormat: ClockFormat = .off { didSet { persistIfReady() } }
    @Published var mazeTheme: MazeThemeOption = .auto { didSet { persistIfReady() } }
    @Published var mazeOverlay: Bool = false { didSet { persistIfReady() } }
    @Published var pipeJoint: PipeJointOption = .mixed { didSet { persistIfReady() } }
    @Published var pipeSurface: PipeSurfaceOption = .auto { didSet { persistIfReady() } }
    @Published var toastDarkness: ToastDarknessOption = .medium { didSet { persistIfReady() } }
    @Published var textSpin: TextSpinOption = .auto { didSet { persistIfReady() } }
    @Published var textSurface: TextSurfaceOption = .chrome { didSet { persistIfReady() } }
    @Published var flurryPreset: FlurryPresetOption = .classic { didSet { persistIfReady() } }
    @Published var isAnimating: Bool = true

    private let defaults: ScreenSaverDefaults?
    private var suppressPersist = false

    init() {
        self.defaults = ScreenSaverDefaults(forModuleWithName: saverModuleID)
        reload()
    }

    var saverOptions: SaverOptions {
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

    private func persistIfReady() {
        guard !suppressPersist else { return }
        save()
    }

    func reload() {
        guard let d = defaults else { return }
        suppressPersist = true
        defer { suppressPersist = false }
        if let raw = d.string(forKey: "pack"), let v = ScreensaverPack(rawValue: raw) { pack = v }
        if let raw = d.string(forKey: "mode"), let v = ScreensaverMode(rawValue: raw) { mode = v }
        if let raw = d.string(forKey: "renderMode"), let v = RenderMode(rawValue: raw) { renderMode = v }
        if let raw = d.string(forKey: "displayAspect"), let v = DisplayAspect(rawValue: raw) { displayAspect = v }
        if let raw = d.string(forKey: "filterMode"), let v = RetroFilterMode(rawValue: raw) { filterMode = v }
        if let raw = d.string(forKey: "palette"), let v = DisplayPalette(rawValue: raw) { palette = v }
        if let raw = d.string(forKey: "speed"), let v = StarSpeed(rawValue: raw) { speed = v }
        if let raw = d.string(forKey: "density"), let v = StarDensity(rawValue: raw) { density = v }
        if let raw = d.string(forKey: "clockFormat"), let v = ClockFormat(rawValue: raw) { clockFormat = v }
        if let raw = d.string(forKey: "mazeTheme"), let v = MazeThemeOption(rawValue: raw) { mazeTheme = v }
        mazeOverlay = d.bool(forKey: "mazeOverlay")
        if let raw = d.string(forKey: "pipeJoint"), let v = PipeJointOption(rawValue: raw) { pipeJoint = v }
        if let raw = d.string(forKey: "pipeSurface"), let v = PipeSurfaceOption(rawValue: raw) { pipeSurface = v }
        if let raw = d.string(forKey: "toastDarkness"), let v = ToastDarknessOption(rawValue: raw) { toastDarkness = v }
        if let raw = d.string(forKey: "textSpin"), let v = TextSpinOption(rawValue: raw) { textSpin = v }
        if let raw = d.string(forKey: "textSurface"), let v = TextSurfaceOption(rawValue: raw) { textSurface = v }
        if let raw = d.string(forKey: "flurryPreset"), let v = FlurryPresetOption(rawValue: raw) { flurryPreset = v }
        if !pack.modes.contains(mode) {
            pack = .all
        }
    }

    func save() {
        guard let d = defaults else { return }
        d.set(pack.rawValue, forKey: "pack")
        d.set(mode.rawValue, forKey: "mode")
        d.set(renderMode.rawValue, forKey: "renderMode")
        d.set(displayAspect.rawValue, forKey: "displayAspect")
        d.set(filterMode.rawValue, forKey: "filterMode")
        d.set(palette.rawValue, forKey: "palette")
        d.set(speed.rawValue, forKey: "speed")
        d.set(density.rawValue, forKey: "density")
        d.set(clockFormat.rawValue, forKey: "clockFormat")
        d.set(mazeTheme.rawValue, forKey: "mazeTheme")
        d.set(mazeOverlay, forKey: "mazeOverlay")
        d.set(pipeJoint.rawValue, forKey: "pipeJoint")
        d.set(pipeSurface.rawValue, forKey: "pipeSurface")
        d.set(toastDarkness.rawValue, forKey: "toastDarkness")
        d.set(textSpin.rawValue, forKey: "textSpin")
        d.set(textSurface.rawValue, forKey: "textSurface")
        d.set(flurryPreset.rawValue, forKey: "flurryPreset")
        d.synchronize()
    }

    func reset() {
        suppressPersist = true
        pack = .featured
        mode = .starfield
        renderMode = .hiDef
        displayAspect = .fill
        filterMode = .off
        palette = .ega
        speed = .normal
        density = .normal
        clockFormat = .off
        mazeTheme = .auto
        mazeOverlay = false
        pipeJoint = .mixed
        pipeSurface = .auto
        toastDarkness = .medium
        textSpin = .auto
        textSurface = .chrome
        flurryPreset = .classic
        suppressPersist = false
        save()
    }
}

private struct StarfieldSaverHostView: View {
    @ObservedObject var prefs: StarfieldSaverPreferences
    let isPreview: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.black
            StarfieldView(
                speed: prefs.speed,
                paused: !prefs.isAnimating,
                reduceMotion: reduceMotion,
                mode: prefs.mode,
                density: prefs.density,
                palette: prefs.palette,
                scanlines: false,
                clockFormat: prefs.clockFormat,
                renderMode: prefs.renderMode,
                displayAspect: prefs.displayAspect,
                filterMode: prefs.filterMode,
                saverOptions: prefs.saverOptions,
                directMetalPresentation: true
            )
            if !isPreview && prefs.clockFormat != .off {
                RetroClockOverlay(format: prefs.clockFormat, palette: prefs.palette)
            }
        }
        .ignoresSafeArea()
    }
}

private struct StarfieldSaverConfigureView: View {
    @ObservedObject var prefs: StarfieldSaverPreferences
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Form {
                saverSection
                displaySection
                contextualSection
            }
            .formStyle(.grouped)

            HStack {
                Button("Reset") {
                    prefs.reset()
                }
                Spacer()
                Button("Done") {
                    prefs.save()
                    onClose()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding([.horizontal, .bottom], 14)
        }
        .frame(width: 440, height: 500)
    }

    private var saverSection: some View {
        Section("Saver") {
            Picker("Pack", selection: $prefs.pack) {
                ForEach(ScreensaverPack.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .onChange(of: prefs.pack) { _, newPack in
                if !newPack.modes.contains(prefs.mode), let first = newPack.modes.first {
                    prefs.mode = first
                }
            }
            Picker("Mode", selection: $prefs.mode) {
                ForEach(prefs.pack.modes) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            Picker("Render", selection: $prefs.renderMode) {
                ForEach(RenderMode.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            Picker("Aspect", selection: $prefs.displayAspect) {
                ForEach(DisplayAspect.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            Picker("Filter", selection: $prefs.filterMode) {
                ForEach(RetroFilterMode.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
        }
    }

    private var displaySection: some View {
        Section("Display") {
            Picker("Palette", selection: $prefs.palette) {
                ForEach(DisplayPalette.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            Picker("Speed", selection: $prefs.speed) {
                ForEach(StarSpeed.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            Picker("Density", selection: $prefs.density) {
                ForEach(StarDensity.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            Picker("Clock", selection: $prefs.clockFormat) {
                ForEach(ClockFormat.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
        }
    }

    @ViewBuilder
    private var contextualSection: some View {
        if prefs.mode == .maze3D {
            Section("Maze") {
                Picker("Theme", selection: $prefs.mazeTheme) {
                    ForEach(MazeThemeOption.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                Toggle("Overlay", isOn: $prefs.mazeOverlay)
            }
        } else if prefs.mode == .pipes3D {
            Section("Pipes") {
                Picker("Joints", selection: $prefs.pipeJoint) {
                    ForEach(PipeJointOption.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                Picker("Surface", selection: $prefs.pipeSurface) {
                    ForEach(PipeSurfaceOption.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
            }
        } else if prefs.mode == .adToasters {
            Section("Toasters") {
                Picker("Toast", selection: $prefs.toastDarkness) {
                    ForEach(ToastDarknessOption.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
            }
        } else if prefs.mode == .text3D {
            Section("Text") {
                Picker("Motion", selection: $prefs.textSpin) {
                    ForEach(TextSpinOption.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                Picker("Surface", selection: $prefs.textSurface) {
                    ForEach(TextSurfaceOption.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
            }
        } else if prefs.mode == .osxFlurry {
            Section("Flurry") {
                Picker("Preset", selection: $prefs.flurryPreset) {
                    ForEach(FlurryPresetOption.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
            }
        }
    }
}

@objc(StarfieldSaverView)
final class StarfieldSaverView: ScreenSaverView {
    private let prefs: StarfieldSaverPreferences
    private var hostingView: NSHostingView<StarfieldSaverHostView>?
    private var sheetWindow: NSWindow?

    override init?(frame: NSRect, isPreview: Bool) {
        let preferences = MainActor.assumeIsolated { StarfieldSaverPreferences() }
        self.prefs = preferences
        super.init(frame: frame, isPreview: isPreview)
        self.animationTimeInterval = 1.0
        MainActor.assumeIsolated {
            let host = NSHostingView(rootView: StarfieldSaverHostView(prefs: preferences, isPreview: isPreview))
            host.frame = self.bounds
            host.autoresizingMask = [.width, .height]
            self.addSubview(host)
            self.hostingView = host
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func startAnimation() {
        super.startAnimation()
        MainActor.assumeIsolated {
            prefs.reload()
            prefs.isAnimating = true
        }
    }

    override func stopAnimation() {
        super.stopAnimation()
        MainActor.assumeIsolated {
            prefs.isAnimating = false
        }
    }

    override var hasConfigureSheet: Bool { true }

    override var configureSheet: NSWindow? {
        MainActor.assumeIsolated {
            prefs.reload()
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 440, height: 500),
                styleMask: [.titled],
                backing: .buffered,
                defer: false
            )
            window.title = "Starfield"
            let configView = StarfieldSaverConfigureView(prefs: prefs) { [weak window] in
                guard let win = window else { return }
                if let parent = win.sheetParent {
                    parent.endSheet(win)
                } else {
                    win.orderOut(nil)
                }
            }
            window.contentViewController = NSHostingController(rootView: configView)
            self.sheetWindow = window
            return window
        }
    }
}
