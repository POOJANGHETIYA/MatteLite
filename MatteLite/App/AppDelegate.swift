import AppKit

/// App-level lifecycle. Owns the shared view model so both the menu bar and the
/// settings scene operate on the same instance.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    /// The single, shared view model injected into every SwiftUI scene.
    let viewModel = MatteViewModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu-bar agent: no Dock icon, no app switcher entry.
        NSApp.setActivationPolicy(.accessory)
        viewModel.start()
        AppLog.info("MatteLite launched.")
    }

    func applicationWillTerminate(_ notification: Notification) {
        viewModel.shutdown()
    }
}
