import SwiftUI

@main
struct StarfieldTVApp: App {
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
    }
}
