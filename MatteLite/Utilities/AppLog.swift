import Foundation
import os.log

/// Lightweight, unified-logging wrapper. Avoids `print` and keeps a single
/// subsystem/category for easy Console.app filtering.
enum AppLog {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.mattelite.MatteLite",
        category: "general"
    )

    static func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    static func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }
}
