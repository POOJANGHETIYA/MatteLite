import AppKit

/// A user-excluded application, identified by its bundle identifier.
/// Display name and icon are resolved lazily from the installed app (if present).
struct ExcludedApp: Identifiable, Hashable {
    let bundleID: String

    var id: String { bundleID }

    private var applicationURL: URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
    }

    var displayName: String {
        guard let url = applicationURL else { return bundleID }
        return FileManager.default
            .displayName(atPath: url.path)
            .replacingOccurrences(of: ".app", with: "")
    }

    var icon: NSImage? {
        guard let url = applicationURL else { return nil }
        return NSWorkspace.shared.icon(forFile: url.path)
    }
}
