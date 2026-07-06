import SwiftUI
import AppKit

/// About section: app identity, version, a privacy note, and the support link.
struct AboutSettingsView: View {
    private var versionString: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "Version \(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 72, height: 72)
                .accessibilityHidden(true)

            Text("MatteLite")
                .font(.title2.bold())
            Text(versionString)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("A subtle paper-matte overlay that eases eye strain on glossy screens. Fully local and privacy-friendly — no network access, no data collection.")
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 340)
                .fixedSize(horizontal: false, vertical: true)

            if let supportURL = MatteConstants.supportURL {
                Link(destination: supportURL) {
                    Label("Buy Me a Coffee", systemImage: "cup.and.saucer.fill")
                }
                .buttonStyle(.borderedProminent)
                .accessibilityHint("Opens a support page in your browser")
            }

            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
