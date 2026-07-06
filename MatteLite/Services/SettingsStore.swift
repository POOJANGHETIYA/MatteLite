import Foundation

/// Thin, testable wrapper around `UserDefaults` for all persisted settings.
/// The view model mirrors these into `@Published` properties for the UI.
///
/// Note: "Launch at Login" is intentionally NOT stored here — `SMAppService`
/// is the single source of truth for that state (see `LaunchAtLoginManager`).
final class SettingsStore {
    static let shared = SettingsStore()

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Keys.isEnabled: true,
            Keys.strength: Double(MatteConstants.defaultStrength),
            Keys.textureType: TextureType.fineMatte.rawValue,
            Keys.readingMode: false,
            Keys.enableOnStartup: true,
            Keys.adaptToBrightness: false,
            Keys.excludedApps: [String]()
        ])
    }

    private enum Keys {
        static let isEnabled = "matte.isEnabled"
        static let strength = "matte.strength"
        static let textureType = "matte.textureType"
        static let readingMode = "matte.readingMode"
        static let enableOnStartup = "matte.enableOnStartup"
        static let adaptToBrightness = "matte.adaptToBrightness"
        static let excludedApps = "matte.excludedApps"
    }

    var isEnabled: Bool {
        get { defaults.bool(forKey: Keys.isEnabled) }
        set { defaults.set(newValue, forKey: Keys.isEnabled) }
    }

    var strength: Float {
        get { Float(defaults.double(forKey: Keys.strength)) }
        set { defaults.set(Double(newValue), forKey: Keys.strength) }
    }

    var textureType: TextureType {
        get { TextureType(rawValue: defaults.string(forKey: Keys.textureType) ?? "") ?? .fineMatte }
        set { defaults.set(newValue.rawValue, forKey: Keys.textureType) }
    }

    var readingMode: Bool {
        get { defaults.bool(forKey: Keys.readingMode) }
        set { defaults.set(newValue, forKey: Keys.readingMode) }
    }

    var enableOnStartup: Bool {
        get { defaults.bool(forKey: Keys.enableOnStartup) }
        set { defaults.set(newValue, forKey: Keys.enableOnStartup) }
    }

    var adaptToBrightness: Bool {
        get { defaults.bool(forKey: Keys.adaptToBrightness) }
        set { defaults.set(newValue, forKey: Keys.adaptToBrightness) }
    }

    var excludedApps: [String] {
        get { defaults.stringArray(forKey: Keys.excludedApps) ?? [] }
        set { defaults.set(newValue, forKey: Keys.excludedApps) }
    }
}
