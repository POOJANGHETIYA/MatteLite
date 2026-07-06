import AppKit

/// A single fullscreen, click-through overlay window for one screen.
///
/// - Borderless and transparent
/// - `.screenSaver` level so it floats above normal windows and the menu bar
/// - Joins all Spaces and appears over other apps' fullscreen spaces
/// - Ignores mouse events (click-through) and never becomes key/main
///   (so it never captures the keyboard or steals focus)
final class OverlayWindow: NSWindow {
    init(screen: NSScreen) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .screenSaver
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        // Don't appear in screen captures/recordings of the overlay itself.
        sharingType = .none
        // Show on every Space and over fullscreen apps, and stay composited
        // *during* Space-switch swipes. Note: `.stationary` is intentionally NOT
        // used here — it excludes the window from the Space-transition animation,
        // which makes the overlay briefly disappear mid-swipe and reappear after.
        collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .ignoresCycle
        ]
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
