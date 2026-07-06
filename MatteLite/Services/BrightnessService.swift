import Foundation
import IOKit
import IOKit.graphics

/// Best-effort reader for the current display brightness (0.0–1.0).
///
/// Uses the IOKit display-parameter API, which works for many built-in and
/// DDC-capable external displays. When brightness cannot be read (some Apple
/// Silicon internal panels, headless setups, etc.) it returns `nil`, and the
/// feature degrades gracefully — the UI disables the toggle in that case.
///
/// Designed to be swappable: a future implementation could source brightness
/// from an ambient light sensor without touching the rest of the app.
final class BrightnessService {

    /// Returns the first readable display brightness in [0, 1], or `nil`.
    func currentBrightness() -> Float? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(
            kIOMainPortDefault,
            IOServiceMatching("IODisplayConnect"),
            &iterator
        ) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            var level: Float = 0
            let result = IODisplayGetFloatParameter(
                service, 0, kIODisplayBrightnessKey as CFString, &level
            )
            IOObjectRelease(service)
            if result == KERN_SUCCESS {
                return min(max(level, 0), 1)
            }
            service = IOIteratorNext(iterator)
        }
        return nil
    }

    /// Whether brightness is readable on this machine right now.
    var isAvailable: Bool { currentBrightness() != nil }
}
