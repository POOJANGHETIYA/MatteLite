import SwiftUI

/// Appearance section: strength and texture type, plus reading mode.
struct AppearanceSettingsView: View {
    @EnvironmentObject private var viewModel: MatteViewModel

    var body: some View {
        Form {
            Section("Matte") {
                Toggle("Enable Matte", isOn: $viewModel.isEnabled)

                LabeledContent("Strength") {
                    VStack(alignment: .trailing, spacing: 2) {
                        Slider(value: $viewModel.strength,
                               in: MatteConstants.minStrength...MatteConstants.maxStrength)
                            .frame(width: 220)
                            .disabled(!viewModel.isEnabled)
                            .accessibilityLabel("Matte strength")
                            .accessibilityValue("\(viewModel.strengthPercent) percent")
                        Text("\(viewModel.strengthPercent)%  (max \(viewModel.maxStrengthPercent)%)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }

                Picker("Texture", selection: $viewModel.textureType) {
                    ForEach(TextureType.allCases) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .disabled(!viewModel.isEnabled)
            }

            Section("Reading Mode") {
                Toggle("Enable Reading Mode", isOn: $viewModel.readingMode)
                    .disabled(!viewModel.isEnabled)
                Text("Adds a slight warm paper tint and gently reduces contrast for long reading sessions.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Adaptive") {
                Toggle("Adapt to Display Brightness", isOn: $viewModel.adaptToBrightness)
                    .disabled(!viewModel.isEnabled || !viewModel.brightnessAdaptationAvailable)
                Text(viewModel.brightnessAdaptationAvailable
                     ? "Automatically scales matte strength with your display's brightness."
                     : "Not available for the current display.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
