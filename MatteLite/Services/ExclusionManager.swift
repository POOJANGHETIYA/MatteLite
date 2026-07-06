import AppKit

/// Monitors the frontmost application and reports whether it is on the user's
/// exclusion list. When an excluded app becomes frontmost the overlay should be
/// paused; when the user leaves it the overlay should be restored.
final class ExclusionManager {
    /// Called on the main queue whenever the "excluded app is frontmost" state flips.
    var onExclusionChange: ((Bool) -> Void)?

    private(set) var isCurrentlyExcluded = false

    private var excludedBundleIDs: Set<String> = []
    private var observer: NSObjectProtocol?

    /// Update the set of excluded bundle identifiers and re-evaluate immediately.
    func update(excluded: Set<String>) {
        excludedBundleIDs = excluded
        evaluate(app: NSWorkspace.shared.frontmostApplication)
    }

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        observer = center.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            self?.evaluate(app: app ?? NSWorkspace.shared.frontmostApplication)
        }
        evaluate(app: NSWorkspace.shared.frontmostApplication)
    }

    func stop() {
        if let observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        observer = nil
    }

    private func evaluate(app: NSRunningApplication?) {
        let excluded = app?.bundleIdentifier.map { excludedBundleIDs.contains($0) } ?? false
        guard excluded != isCurrentlyExcluded else { return }
        isCurrentlyExcluded = excluded
        onExclusionChange?(excluded)
    }

    deinit { stop() }
}
