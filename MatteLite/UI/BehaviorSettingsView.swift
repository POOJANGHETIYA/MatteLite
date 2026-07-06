import SwiftUI

/// Behavior section: launch at login and enable-on-startup.
struct BehaviorSettingsView: View {
    @EnvironmentObject private var viewModel: MatteViewModel

    var body: some View {
        Form {
            Section("Startup") {
                Toggle("Launch at Login", isOn: $viewModel.launchAtLogin)
                Toggle("Enable Matte on Startup", isOn: $viewModel.enableOnStartup)
                Text("When enabled, the matte overlay turns on automatically each time MatteLite launches.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
