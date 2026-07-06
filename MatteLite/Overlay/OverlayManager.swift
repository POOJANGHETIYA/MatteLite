import AppKit
import Metal

/// Owns one overlay window (and renderer) per screen, keeps them in sync with
/// the render parameters, and rebuilds them when the screen layout changes.
@MainActor
final class OverlayManager {
    private var windows: [OverlayWindow] = []
    private var views: [MetalOverlayView] = []

    private let device: MTLDevice?
    private let textureCache: NoiseTextureCache

    private var parameters: RenderParameters = .default
    private var isActive = false
    private var screenObserver: NSObjectProtocol?

    init() {
        self.device = MTLCreateSystemDefaultDevice()
        self.textureCache = NoiseTextureCache(device: device)
        if device == nil {
            AppLog.error("No Metal device available; the overlay cannot be rendered.")
        }
    }

    func start() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuildWindows() }
        }
        rebuildWindows()
    }

    func stop() {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
        screenObserver = nil
        for window in windows { window.orderOut(nil) }
        windows.removeAll()
        views.removeAll()
    }

    /// Show or hide the overlay across all screens.
    func setActive(_ active: Bool) {
        isActive = active
        if active {
            if windows.count != NSScreen.screens.count {
                rebuildWindows()
            }
            for window in windows { window.orderFrontRegardless() }
        } else {
            for window in windows { window.orderOut(nil) }
        }
    }

    /// Update render parameters and redraw every screen exactly once.
    func update(parameters: RenderParameters) {
        self.parameters = parameters
        for view in views { view.update(parameters: parameters) }
    }

    // MARK: - Window lifecycle

    private func rebuildWindows() {
        for window in windows { window.orderOut(nil) }
        windows.removeAll()
        views.removeAll()

        guard let device else { return }

        for screen in NSScreen.screens {
            let renderer = MetalRenderer(device: device, textureCache: textureCache)
            renderer.parameters = parameters

            let view = MetalOverlayView(renderer: renderer)
            let window = OverlayWindow(screen: screen)
            window.setFrame(screen.frame, display: false)
            window.contentView = view

            windows.append(window)
            views.append(view)
        }

        if isActive {
            for window in windows { window.orderFrontRegardless() }
        }
        // Ensure freshly created views draw with the current parameters.
        update(parameters: parameters)
    }
}
