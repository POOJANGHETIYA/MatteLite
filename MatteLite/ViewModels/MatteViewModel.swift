import SwiftUI

/// The single source of truth for the UI and the coordinator between the
/// settings store, the overlay manager, the exclusion monitor, and the
/// launch-at-login service. (The "VM" in MVVM.)
///
/// Persisted values are mirrored into `@Published` properties; their `didSet`
/// observers write back to `SettingsStore` and push changes to the overlay,
/// giving live, restart-free updates.
@MainActor
final class MatteViewModel: ObservableObject {

    // MARK: Persisted, user-facing settings

    @Published var isEnabled: Bool {
        didSet { store.isEnabled = isEnabled; applyActivation() }
    }

    @Published var strength: Float {
        didSet { store.strength = strength; applyParameters() }
    }

    @Published var textureType: TextureType {
        didSet { store.textureType = textureType; applyParameters() }
    }

    @Published var readingMode: Bool {
        didSet { store.readingMode = readingMode; applyParameters() }
    }

    @Published var enableOnStartup: Bool {
        didSet { store.enableOnStartup = enableOnStartup }
    }

    @Published var adaptToBrightness: Bool {
        didSet {
            store.adaptToBrightness = adaptToBrightness
            updateBrightnessMonitoring()
            applyParameters()
        }
    }

    @Published var excludedBundleIDs: [String] {
        didSet {
            store.excludedApps = excludedBundleIDs
            exclusionManager.update(excluded: Set(excludedBundleIDs))
        }
    }

    @Published var launchAtLogin: Bool {
        didSet { updateLaunchAtLogin(launchAtLogin) }
    }

    // MARK: Runtime-only state

    /// True while an excluded application is frontmost (overlay auto-paused).
    @Published private(set) var isExcludedAppActive = false

    // MARK: Dependencies

    private let store: SettingsStore
    private let overlayManager: OverlayManager
    private let exclusionManager: ExclusionManager
    private let launchManager: LaunchAtLoginManager
    private let brightnessService = BrightnessService()
    private var brightnessTimer: DispatchSourceTimer?
    private var lastBrightness: Float = 1.0
    private var didStart = false

    /// Whether display brightness can be read on this machine (drives UI availability).
    let brightnessAdaptationAvailable: Bool

    init(store: SettingsStore = .shared) {
        self.store = store
        self.overlayManager = OverlayManager()
        self.exclusionManager = ExclusionManager()
        self.launchManager = LaunchAtLoginManager()
        self.brightnessAdaptationAvailable = BrightnessService().isAvailable

        // Property observers do not fire during initialization, so this just
        // seeds state without triggering side effects.
        self.isEnabled = store.isEnabled
        self.strength = store.strength
        self.textureType = store.textureType
        self.readingMode = store.readingMode
        self.enableOnStartup = store.enableOnStartup
        self.adaptToBrightness = store.adaptToBrightness && BrightnessService().isAvailable
        self.excludedBundleIDs = store.excludedApps
        self.launchAtLogin = launchManager.isEnabled
    }

    // MARK: Lifecycle

    /// Start monitoring and bring up the overlay. Safe to call once.
    func start() {
        guard !didStart else { return }
        didStart = true

        exclusionManager.onExclusionChange = { [weak self] active in
            // Notification is delivered on the main queue.
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isExcludedAppActive = active
                self.applyActivation()
            }
        }
        exclusionManager.update(excluded: Set(excludedBundleIDs))
        exclusionManager.start()

        // Honor "Enable on Startup": if the user disabled it, start with the
        // overlay off (but keep the persisted preference intact otherwise).
        if !enableOnStartup {
            isEnabled = false
        }

        overlayManager.start()
        lastBrightness = brightnessService.currentBrightness() ?? 1.0
        updateBrightnessMonitoring()
        applyParameters()
        applyActivation()
    }

    func shutdown() {
        brightnessTimer?.cancel()
        brightnessTimer = nil
        exclusionManager.stop()
        overlayManager.stop()
    }

    // MARK: Derived values

    var strengthPercent: Int { Int((strength * 100).rounded()) }

    var maxStrengthPercent: Int { Int((MatteConstants.maxStrength * 100).rounded()) }

    var excludedApps: [ExcludedApp] {
        excludedBundleIDs.map(ExcludedApp.init(bundleID:))
    }

    // MARK: Excluded-app editing

    func addExcludedApp(bundleID: String) {
        let trimmed = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !excludedBundleIDs.contains(trimmed) else { return }
        excludedBundleIDs.append(trimmed)
    }

    func removeExcludedApp(bundleID: String) {
        excludedBundleIDs.removeAll { $0 == bundleID }
    }

    func removeExcludedApps(at offsets: IndexSet) {
        excludedBundleIDs.remove(atOffsets: offsets)
    }

    // MARK: Private application of state

    /// Effective visibility combines the user toggle with the exclusion pause.
    private var effectiveActive: Bool { isEnabled && !isExcludedAppActive }

    private func applyActivation() {
        overlayManager.setActive(effectiveActive)
    }

    private func applyParameters() {
        overlayManager.update(parameters: RenderParameters(
            strength: effectiveStrength,
            textureType: textureType,
            readingMode: readingMode
        ))
    }

    /// The strength actually sent to the renderer. When brightness adaptation is
    /// on, the user's strength is scaled by display brightness (brighter screen →
    /// slightly stronger matte), staying within the allowed range.
    private var effectiveStrength: Float {
        guard adaptToBrightness, let brightness = brightnessService.currentBrightness() else {
            return strength
        }
        let factor = 0.6 + 0.4 * brightness // 0.6× at min brightness → 1.0× at full
        let scaled = strength * factor
        return min(max(scaled, MatteConstants.minStrength), MatteConstants.maxStrength)
    }

    /// Starts/stops a low-frequency brightness poll (only while the feature is on).
    /// Redraws only when brightness moves meaningfully, honoring the minimal-wakeups goal.
    private func updateBrightnessMonitoring() {
        brightnessTimer?.cancel()
        brightnessTimer = nil
        guard adaptToBrightness else { return }

        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + 4, repeating: 4, leeway: .seconds(1))
        timer.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self,
                      let brightness = self.brightnessService.currentBrightness() else { return }
                if abs(brightness - self.lastBrightness) > 0.02 {
                    self.lastBrightness = brightness
                    self.applyParameters()
                }
            }
        }
        timer.resume()
        brightnessTimer = timer
    }

    private func updateLaunchAtLogin(_ enabled: Bool) {
        do {
            try launchManager.setEnabled(enabled)
        } catch {
            AppLog.error("Failed to update Launch at Login: \(error)")
            // Re-sync the toggle with the real service state on the next runloop
            // tick to avoid mutating @Published inside its own didSet.
            let actual = launchManager.isEnabled
            DispatchQueue.main.async { [weak self] in
                guard let self, self.launchAtLogin != actual else { return }
                self.launchAtLogin = actual
            }
        }
    }
}
