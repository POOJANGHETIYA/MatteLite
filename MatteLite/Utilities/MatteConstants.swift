import Foundation

/// Central tuning constants for the matte effect.
enum MatteConstants {
    /// Minimum overlay strength (alpha multiplier).
    static let minStrength: Float = 0.0

    /// Maximum overlay strength — intentionally capped low so the effect stays subtle.
    static let maxStrength: Float = 0.15

    /// Default overlay strength applied on first launch.
    static let defaultStrength: Float = 0.04

    /// "Buy Me a Coffee" / support link shown in the menu and About tab.
    /// TODO: replace `yourusername` with your actual Buy Me a Coffee handle.
    static let supportURLString = "https://www.buymeacoffee.com/yourusername"

    /// Parsed support URL, or `nil` if the string above is left invalid/empty.
    static var supportURL: URL? {
        let trimmed = supportURLString.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : URL(string: trimmed)
    }
}
