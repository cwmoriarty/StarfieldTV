import SwiftUI
#if os(macOS)
import AppKit
#endif

@main
struct StarfieldTVApp: App {
    #if os(macOS)
    @AppStorage("ambientSound") private var sound: AmbientSoundMode = .off
    #endif

    var body: some Scene {
        WindowGroup {
            StarfieldScreen()
            #if os(macOS)
                .frame(minWidth: 720, minHeight: 450)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1280, height: 720)
        #endif

        #if os(macOS)
        MenuBarExtra("StarfieldTV", systemImage: "sparkles") {
            Button("Show StarfieldTV") {
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
            }
            Button("Toggle Full Screen") {
                NSApp.activate(ignoringOtherApps: true)
                if let win = NSApp.windows.first(where: { $0.canBecomeMain }) {
                    win.makeKeyAndOrderFront(nil)
                    win.toggleFullScreen(nil)
                }
            }
            Button("Next Mode") {
                NotificationCenter.default.post(name: .starfieldStepNextMode, object: nil)
            }
            Divider()
            Button(sound == .ambient ? "Mute Sound" : "Enable Ambient Sound") {
                sound = sound == .ambient ? .off : .ambient
            }
            Divider()
            Button("Quit StarfieldTV") {
                NSApp.terminate(nil)
            }
        }
        #endif
    }
}
