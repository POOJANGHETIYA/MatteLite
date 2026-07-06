import SwiftUI

/// Root of the native Settings window, organized into the required sections.
struct SettingsView: View {
    var body: some View {
        TabView {
            AppearanceSettingsView()
                .tabItem { Label("Appearance", systemImage: "paintpalette") }

            BehaviorSettingsView()
                .tabItem { Label("Behavior", systemImage: "gearshape") }

            ApplicationsSettingsView()
                .tabItem { Label("Applications", systemImage: "app.badge") }

            AboutSettingsView()
                .tabItem { Label("About", systemImage: "info.circle") }
        }
        .frame(width: 480, height: 380)
    }
}
