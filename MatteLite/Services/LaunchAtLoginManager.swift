import Foundation
import ServiceManagement

/// Manages the "Launch at Login" state using the modern `ServiceManagement`
/// `SMAppService` API (macOS 13+). No deprecated `SMLoginItemSetEnabled` /
/// `LSSharedFileList` usage.
final class LaunchAtLoginManager {
    /// The current, authoritative login-item state.
    var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Register or unregister the app as a login item.
    /// - Throws: any error surfaced by `SMAppService`.
    func setEnabled(_ enabled: Bool) throws {
        let service = SMAppService.mainApp
        if enabled {
            if service.status != .enabled {
                try service.register()
            }
        } else {
            if service.status == .enabled {
                try service.unregister()
            }
        }
    }
}
