import SwiftUI

/// MatteLite — a subtle, GPU-rendered paper-matte overlay for macOS.
@main
struct MatteLiteApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("MatteLite", systemImage: "circle.lefthalf.filled") {
            MenuBarView()
                .environmentObject(appDelegate.viewModel)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(appDelegate.viewModel)
        }
    }
}
