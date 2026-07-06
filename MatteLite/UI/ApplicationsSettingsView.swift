import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// Applications section: manage the list of apps that auto-pause the overlay.
/// Users can add by bundle identifier or by picking an installed application.
struct ApplicationsSettingsView: View {
    @EnvironmentObject private var viewModel: MatteViewModel
    @State private var newBundleID = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Excluded Applications")
                .font(.headline)
            Text("The overlay is automatically paused while one of these apps is frontmost, then restored when you leave it.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            excludedList

            addControls
        }
        .padding()
    }

    private var excludedList: some View {
        List {
            if viewModel.excludedApps.isEmpty {
                Text("No excluded applications.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.excludedApps) { app in
                    HStack(spacing: 8) {
                        if let icon = app.icon {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 18, height: 18)
                                .accessibilityHidden(true)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(app.displayName)
                            Text(app.bundleID)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            viewModel.removeExcludedApp(bundleID: app.bundleID)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Remove \(app.displayName)")
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .frame(minHeight: 150)
    }

    private var addControls: some View {
        VStack(spacing: 8) {
            HStack {
                TextField("Bundle Identifier (e.g. com.figma.Desktop)", text: $newBundleID)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addByBundleID)
                    .accessibilityLabel("Bundle identifier to exclude")
                Button("Add", action: addByBundleID)
                    .disabled(newBundleID.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            HStack {
                Button {
                    chooseApplication()
                } label: {
                    Label("Add Installed Application…", systemImage: "plus.app")
                }
                Spacer()
            }
        }
    }

    private func addByBundleID() {
        viewModel.addExcludedApp(bundleID: newBundleID)
        newBundleID = ""
    }

    private func chooseApplication() {
        let panel = NSOpenPanel()
        panel.title = "Choose an Application to Exclude"
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")

        guard panel.runModal() == .OK,
              let url = panel.url,
              let bundle = Bundle(url: url),
              let bundleID = bundle.bundleIdentifier else {
            return
        }
        viewModel.addExcludedApp(bundleID: bundleID)
    }
}
