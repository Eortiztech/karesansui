import AppEngine
import SwiftUI

/// Module 5: Asynchronous 7-Track Tape-Loop Soundscape (Modal Scale, Loop Density, Reseed & Volume).
struct SoundscapeControlCard: View {
    @Bindable var viewModel: StudioViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Button {
                    viewModel.toggleAmbientAudio()
                } label: {
                    Image(
                        systemName: viewModel.isAudioPlaying ? "speaker.wave.2.fill" : "speaker.slash.fill"
                    )
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(viewModel.isAudioPlaying ? Color.accentColor : .secondary)
                    .frame(width: 22, height: 22)
                    .background(.quaternary.opacity(0.6), in: Circle())
                }
                .buttonStyle(.plain)
                .help(viewModel.isAudioPlaying ? "Mute Soundscape (⌥⌘P)" : "Unmute Soundscape (⌥⌘P)")

                Text("ASYNC TAPE LOOPS")
                    .font(.system(size: 10.5, weight: .semibold))
                    .tracking(0.55)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(viewModel.activeLoopLayerLabel)
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(viewModel.isAudioPlaying ? .primary : .tertiary)

                Button {
                    viewModel.reseedTapeLoops()
                } label: {
                    Image(systemName: "shuffle")
                        .font(.caption2.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                .help("Reseed the 7 asynchronous tape-loop lengths and phase offsets")
            }

            HStack(spacing: 6) {
                Text("Mode")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Picker("Modal Scale", selection: $viewModel.config.theme) {
                    ForEach(LightingTheme.allCases) { mood in
                        Text(mood.shortTitle).tag(mood)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.mini)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Loop Density")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(densityLabel)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Slider(value: $viewModel.loopDensity, in: 0.10...1.00)
                    .disabled(!viewModel.isAudioPlaying)
            }

            HStack(spacing: 7) {
                Image(systemName: "speaker.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Slider(value: $viewModel.audioVolume, in: 0.0...1.0)
                    .disabled(!viewModel.isAudioPlaying)
                Text("\(Int((viewModel.audioVolume * 100.0).rounded()))%")
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 30, alignment: .trailing)
            }
        }
        .padding(9)
        .background(.quaternary.opacity(0.40), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(.primary.opacity(0.10), lineWidth: 0.5)
        )
    }

    private var densityLabel: String {
        if viewModel.loopDensity < 0.45 { return "Sparse" }
        if viewModel.loopDensity > 0.80 { return "Weave" }
        return "Balanced"
    }
}
