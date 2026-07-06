import SwiftUI
import AppKit

/// The content shown from the menu bar item (window-style `MenuBarExtra`).
/// Provides the primary controls; full configuration lives in Settings.
struct MenuBarView: View {
    @EnvironmentObject private var viewModel: MatteViewModel
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            Divider()

            Toggle("Enable Matte", isOn: $viewModel.isEnabled)
                .toggleStyle(.switch)
                .accessibilityHint("Turns the matte overlay on or off")

            strengthSection
            textureSection

            Toggle("Reading Mode", isOn: $viewModel.readingMode)
                .toggleStyle(.switch)
                .disabled(!viewModel.isEnabled)
                .accessibilityHint("Adds a warm paper tint and softer contrast")

            Divider()

            Toggle("Launch at Login", isOn: $viewModel.launchAtLogin)
                .toggleStyle(.switch)

            if let supportURL = MatteConstants.supportURL {
                Divider()
                Link(destination: supportURL) {
                    Label("Buy Me a Coffee", systemImage: "cup.and.saucer.fill")
                }
                .accessibilityHint("Opens a support page in your browser")
            }

            Divider()

            HStack {
                Button("Settings…") { showSettings() }
                    .keyboardShortcut(",", modifiers: .command)
                Spacer()
                Button("Quit MatteLite") { NSApp.terminate(nil) }
                    .keyboardShortcut("q", modifiers: .command)
            }
        }
        .padding(14)
        .frame(width: 280)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "circle.lefthalf.filled")
                .font(.system(size: 16, weight: .semibold))
                .accessibilityHidden(true)
            Text("MatteLite").font(.headline)
            Spacer()
            if viewModel.isExcludedAppActive {
                Text("Paused")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Overlay paused for the current app")
            }
        }
    }

    private var strengthSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Strength")
                Spacer()
                Text("\(viewModel.strengthPercent)%")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Slider(value: $viewModel.strength,
                   in: MatteConstants.minStrength...MatteConstants.maxStrength)
                .disabled(!viewModel.isEnabled)
                .accessibilityLabel("Matte strength")
                .accessibilityValue("\(viewModel.strengthPercent) percent")
        }
    }

    private var textureSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Texture").font(.subheadline)
            Picker("Texture", selection: $viewModel.textureType) {
                ForEach(TextureType.allCases) { type in
                    Text(type.displayName).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .disabled(!viewModel.isEnabled)
            .accessibilityLabel("Matte texture")
        }
    }

    private func showSettings() {
        NSApp.activate(ignoringOtherApps: true)
        openSettings()
    }
}
