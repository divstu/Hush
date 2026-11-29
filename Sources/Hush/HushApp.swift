import SwiftUI

@main
struct HushApp: App {
    @StateObject private var player = Player()

    var body: some Scene {
        MenuBarExtra("Hush", systemImage: "waveform") {
            PopoverView()
                .environmentObject(player)
        }
        .menuBarExtraStyle(.window)
    }
}
