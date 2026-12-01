import AppEngine
import SwiftUI

/// Module 1: Surface & Landscape (Modern Original Studio Styles + 6 Nature Landscape Biomes).
struct GeologicalEnvironmentModuleView: View {
    @Bindable var viewModel: StudioViewModel
    @Environment(\.undoManager) private var undoManager

    private let biomeColumns = [
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6)
    ]

    var body: some View {
        let activeCategory = viewModel.config.geologyBiome.category
        let displayedCases = activeCategory == .modernOriginal
            ? GeologyBiome.modernCases
            : GeologyBiome.natureCases

        VStack(alignment: .leading, spacing: 9) {
            Picker(
                "Style Family",
                selection: Binding(
                    get: { activeCategory },
                    set: { nextCat in
                        viewModel.selectSurfaceCategory(nextCat, undoManager: undoManager)
                    }
                )
            ) {
                ForEach(SurfaceCategory.allCases) { cat in
                    Text(cat.title).tag(cat)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)

            LazyVGrid(columns: biomeColumns, spacing: 6) {
                ForEach(displayedCases) { biome in
                    CompactChoiceTile(
                        title: biome.shortTitle,
                        symbolName: biome.symbolName,
                        isSelected: viewModel.config.geologyBiome == biome
                    ) {
                        viewModel.selectGeologyBiome(biome, undoManager: undoManager)
                    }
                }
            }

            Button {
                viewModel.randomizeLandscape(undoManager: undoManager)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "dice.fill")
                    Text(
                        activeCategory == .modernOriginal
                            ? "Randomize Modern Layout"
                            : "Randomize Landscape"
                    )
                    Spacer()
                    Text("⌘G")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .help("Generate a new surface formation while keeping your pigment harmony locked (⌘G)")

            InspectorSliderRow(
                title: activeCategory == .modernOriginal ? "Plane Scale" : "Terrain Scale",
                valueText: String(format: "%.2f×", viewModel.config.terrainScale),
                binding: $viewModel.config.terrainScale,
                range: 0.40...2.40
            )
            InspectorSliderRow(
                title: activeCategory == .modernOriginal ? "Prism Curvature" : "Tectonic Domain Warp",
                valueText: String(format: "%.2f", viewModel.config.domainWarp),
                binding: $viewModel.config.domainWarp,
                range: 0.00...1.95
            )
            InspectorSliderRow(
                title: activeCategory == .modernOriginal ? "Panel Stepping" : "Strata Terracing",
                valueText: String(format: "%.0f%%", viewModel.config.strataTerracing * 100.0),
                binding: $viewModel.config.strataTerracing,
                range: 0.00...1.00
            )
            InspectorSliderRow(
                title: "Plane / Fault Angle",
                valueText: String(format: "%+.0f°", viewModel.config.strataAngleDegrees),
                binding: $viewModel.config.strataAngleDegrees,
                range: -180.0...180.0
            )
            InspectorSliderRow(
                title: "Flute-to-Surface Blend",
                valueText: String(format: "%.0f%%", viewModel.config.fluteTerrainBlend * 100.0),
                binding: $viewModel.config.fluteTerrainBlend,
                range: 0.00...1.00
            )
        }
    }
}

/// Module 2: Optical Glass Pattern Engine (6 Zero-Ring Patterns, Flute Pitch/Angle, Refraction & Blend).
struct OpticalPatternModuleView: View {
    @Bindable var viewModel: StudioViewModel
    @Environment(\.undoManager) private var undoManager

    private let patternColumns = [
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            LazyVGrid(columns: patternColumns, spacing: 6) {
                ForEach(OpticalPattern.allCases) { pattern in
                    CompactChoiceTile(
                        title: pattern.shortTitle,
                        symbolName: pattern.symbolName,
                        isSelected: viewModel.config.opticalPattern == pattern
                    ) {
                        viewModel.selectOpticalPattern(pattern, undoManager: undoManager)
                    }
                }
            }

            InspectorSliderRow(
                title: "Flute Density",
                valueText: String(format: "%.2f×", viewModel.config.rakeDensity),
                binding: $viewModel.config.rakeDensity,
                range: 0.40...2.10
            )
            InspectorSliderRow(
                title: "Flute Angle",
                valueText: String(format: "%+.0f°", viewModel.config.rotationDegrees),
                binding: $viewModel.config.rotationDegrees,
                range: -180.0...180.0
            )
            InspectorSliderRow(
                title: "Refraction Index",
                valueText: String(format: "%.2f n", 1.0 + 0.52 * viewModel.config.refractionStrength),
                binding: $viewModel.config.refractionStrength,
                range: 0.00...2.10
            )
            InspectorSliderRow(
                title: "Specular Glint",
                valueText: String(format: "%.2f×", viewModel.config.specularIntensity),
                binding: $viewModel.config.specularIntensity,
                range: 0.00...2.10
            )
            InspectorSliderRow(
                title: "Pattern Blend",
                valueText: String(format: "%.0f%%", viewModel.config.patternBlend * 100.0),
                binding: $viewModel.config.patternBlend,
                range: 0.00...1.00
            )
        }
    }
}

/// Module 5: Display Framing & Lossless / Solar Dynamic Exports.
struct ScreenExportModuleView: View {
    @Bindable var viewModel: StudioViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(viewModel.selectedPreset.title)
                    .font(.caption.weight(.medium))
                Spacer()
                Text(viewModel.selectedPreset.aspectLabel)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Picker(
                "Aspect",
                selection: Binding(
                    get: { viewModel.selectedPreset },
                    set: { viewModel.selectScreenPreset($0) }
                )
            ) {
                Text("16:10").tag(WallpaperPreset.laptop16x10)
                Text("5K").tag(WallpaperPreset.desktop5K)
                Text("Mobile").tag(WallpaperPreset.mobilePortrait)
                Text("6K").tag(WallpaperPreset.reference6K)
            }
            .labelsHidden()
            .pickerStyle(.segmented)

            if viewModel.selectedPreset == .mobilePortrait {
                Toggle("Lock Screen Clock Safe-Zone Guide", isOn: $viewModel.showSafeZoneGuides)
                    .font(.caption2)
            }

            HStack(spacing: 6) {
                Button {
                    viewModel.exportSelectedPresetInteractive()
                } label: {
                    Label("Export PNG", systemImage: "square.and.arrow.down")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isBusy)

                Button {
                    viewModel.exportSolarDynamicHEICInteractive()
                } label: {
                    Label("Solar .heic", systemImage: "sun.and.horizon.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.isBusy)
            }

            HStack {
                Spacer()
                Menu("Batch & Desktop Wallpaper…") {
                    Button("Export All 3 Screen Sizes (PNG)…") {
                        viewModel.exportAllThreeSizesInteractive()
                    }
                    Button("Export Mobile Portrait Solar Frame Set…") {
                        viewModel.exportMobileSolarFramesInteractive()
                    }
                    Divider()
                    Button("Set as macOS Desktop Wallpaper") {
                        viewModel.setAsDesktopWallpaper()
                    }
                }
                .font(.caption2)
                .disabled(viewModel.isBusy)
            }
        }
    }
}

/// Shared compact tactile selection button for Optics & Surface grids.
struct CompactChoiceTile: View {
    let title: String
    let symbolName: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbolName)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    .frame(width: 14)
                Text(title)
                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .regular))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 6)
            .background(
                isSelected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.04),
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.accentColor : Color.primary.opacity(0.11),
                        lineWidth: isSelected ? 1.1 : 0.5
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

/// Shared minimalist labeled slider row following macOS inspector density.
struct InspectorSliderRow: View {
    let title: String
    let valueText: String
    let binding: Binding<Float>
    let range: ClosedRange<Float>

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                    .font(.caption)
                Spacer()
                Text(valueText)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            Slider(value: binding, in: range)
        }
    }
}
