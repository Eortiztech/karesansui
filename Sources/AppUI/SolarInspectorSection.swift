import AppEngine
import SwiftUI

/// Module 4: 24-Hour Solar Arc Scrubber, Atmospheric Warmth, Latitude & Play Cycle.
struct SolarInspectorSection: View {
    @Bindable var viewModel: StudioViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Toggle("Dynamic Solar Mode", isOn: $viewModel.config.solarEnabled)
                .font(.caption)

            solarScrubberBlock

            InspectorSliderRow(
                title: "Atmospheric Warmth",
                valueText: String(format: "%.0f%%", viewModel.config.solarWarmth * 100.0),
                binding: $viewModel.config.solarWarmth,
                range: 0.00...1.00
            )
        }
    }

    private var solarScrubberBlock: some View {
        let angles = viewModel.config.currentSolarAngles
        let phase = SolarCalculator.phaseDescriptor(
            altitude: angles.altitude,
            hour: viewModel.config.solarHour
        )

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: phase.symbolName)
                    .font(.caption)
                    .foregroundStyle(solarBadgeColor(altitude: angles.altitude))
                Text(phase.title)
                    .font(.caption.weight(.medium))
                Spacer()
                Text(SolarCalculator.formattedClock(hour: viewModel.config.solarHour))
                    .font(.system(.caption, design: .monospaced).weight(.semibold))
            }

            Slider(
                value: Binding(
                    get: { viewModel.config.solarHour },
                    set: { newVal in
                        if !viewModel.config.solarEnabled {
                            viewModel.config.solarEnabled = true
                        }
                        viewModel.config.solarHour = newVal
                    }
                ),
                in: 0.0...23.98
            )

            HStack {
                Image(systemName: "moon.stars.fill").font(.caption2).foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "sunrise.fill").font(.caption2).foregroundStyle(.orange)
                Spacer()
                Image(systemName: "sun.max.fill").font(.caption2).foregroundStyle(.yellow)
                Spacer()
                Image(systemName: "sunset.fill").font(.caption2).foregroundStyle(.orange)
                Spacer()
                Image(systemName: "moon.stars.fill").font(.caption2).foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Button {
                    viewModel.toggleDayCyclePlayback()
                } label: {
                    Label(
                        viewModel.isPlayingDayCycle ? "Pause Cycle" : "Play Cycle",
                        systemImage: viewModel.isPlayingDayCycle ? "pause.fill" : "play.fill"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Menu {
                    Picker("Latitude", selection: $viewModel.config.latitudePreset) {
                        ForEach(SolarLatitudePreset.allCases) { loc in
                            Text(loc.title).tag(loc)
                        }
                    }
                    Picker("HEIC Frames", selection: $viewModel.solarFrameCount) {
                        ForEach(SolarFrameCount.allCases) { cnt in
                            Text(cnt.title).tag(cnt)
                        }
                    }
                } label: {
                    Image(systemName: "location.circle")
                }
                .menuStyle(.borderlessButton)
                .frame(width: 28)
                .help("Solar Latitude Curve & Dynamic Keyframe Count")
            }
        }
    }

    private func solarBadgeColor(altitude: Float) -> Color {
        if altitude < -12.0 { return .indigo }
        if altitude < 0.0 { return .blue }
        if altitude < 18.0 { return .orange }
        return .yellow
    }
}
