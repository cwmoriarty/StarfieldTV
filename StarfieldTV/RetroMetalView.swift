import MetalKit
import SwiftUI

#if os(macOS)
private final class PassthroughMTKView: MTKView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
#endif

/// Zero-readback direct Metal swapchain view (`CAMetalDrawable`) for all 17 OpenGL 1.1 modes.
/// Eliminates CPU `getBytes` + `CGImage` copies at native 4K 60/120fps on tvOS, iOS, and macOS.
struct RetroMetalView {
    let mode: ScreensaverMode
    let speed: StarSpeed
    let paused: Bool
    let reduceMotion: Bool
    let density: StarDensity
    let palette: DisplayPalette
    let clockFormat: ClockFormat
    let renderMode: RenderMode
    var filterMode: RetroFilterMode = .off
    var saverOptions: SaverOptions = SaverOptions()

    final class Coordinator: NSObject, MTKViewDelegate {
        private let clock = StarfieldClock()
        var mode: ScreensaverMode
        var speed: StarSpeed
        var paused: Bool
        var reduceMotion: Bool
        var density: StarDensity
        var palette: DisplayPalette
        var clockFormat: ClockFormat
        var renderMode: RenderMode
        var filterMode: RetroFilterMode
        var saverOptions: SaverOptions

        init(_ parent: RetroMetalView) {
            self.mode = parent.mode
            self.speed = parent.speed
            self.paused = parent.paused
            self.reduceMotion = parent.reduceMotion
            self.density = parent.density
            self.palette = parent.palette
            self.clockFormat = parent.clockFormat
            self.renderMode = parent.renderMode
            self.filterMode = parent.filterMode
            self.saverOptions = parent.saverOptions
        }

        func sync(from parent: RetroMetalView, view: MTKView) {
            let changed = mode != parent.mode ||
                density != parent.density ||
                palette != parent.palette ||
                renderMode != parent.renderMode ||
                filterMode != parent.filterMode ||
                saverOptions != parent.saverOptions ||
                clockFormat != parent.clockFormat
            mode = parent.mode
            speed = parent.speed
            paused = parent.paused
            reduceMotion = parent.reduceMotion
            density = parent.density
            palette = parent.palette
            clockFormat = parent.clockFormat
            renderMode = parent.renderMode
            filterMode = parent.filterMode
            saverOptions = parent.saverOptions

            if view.isPaused != parent.paused {
                view.isPaused = parent.paused
            }
            if changed && parent.paused {
                view.draw()
            }
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
            if paused {
                view.draw()
            }
        }

        func draw(in view: MTKView) {
            let now = Date()
            let tick = clock.advance(
                to: now,
                targetSpeed: speed.multiplier,
                reduceMotion: reduceMotion,
                paused: paused
            )
            let clockText = clockFormat == .off ? "" : clockFormat.formatted(date: now)
            RetroMetalGL.renderToView(
                view,
                mode: mode,
                elapsed: tick.elapsed,
                density: density,
                palette: palette,
                hiDef: renderMode == .hiDef,
                clockText: clockText,
                filterMode: filterMode,
                options: saverOptions
            )
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    private func configure(_ view: MTKView, coordinator: Coordinator) {
        view.device = RetroMetalGL.device
        view.colorPixelFormat = .bgra8Unorm
        view.depthStencilPixelFormat = .depth32Float
        view.sampleCount = RetroMetalGL.msaaSampleCount
        view.preferredFramesPerSecond = 60
        view.framebufferOnly = true
        view.enableSetNeedsDisplay = false
        view.isPaused = paused
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        view.delegate = coordinator
    }
}

#if os(macOS)
extension RetroMetalView: NSViewRepresentable {
    func makeNSView(context: Context) -> MTKView {
        let view = PassthroughMTKView(frame: .zero, device: RetroMetalGL.device)
        configure(view, coordinator: context.coordinator)
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.sync(from: self, view: nsView)
    }
}
#else
extension RetroMetalView: UIViewRepresentable {
    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: RetroMetalGL.device)
        view.isUserInteractionEnabled = false
        view.isOpaque = true
        configure(view, coordinator: context.coordinator)
        return view
    }

    func updateUIView(_ uiView: MTKView, context: Context) {
        context.coordinator.sync(from: self, view: uiView)
    }
}
#endif
