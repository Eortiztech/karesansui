import AppEngine
import SwiftUI

/// Module 3: 420-Combination Archival Pigment Harmony Catalog, Color Clamp + Randomizer, & Swatch Grid.
struct HarmonyPaletteInspectorSection: View {
    @Bindable var viewModel: StudioViewModel
    @Environment(\.undoManager) private var undoManager

    private let gridColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            activeCombinationCard
            activeColorCountRow
            InspectorSliderRow(
                title: "Color Separation",
                valueText: String(format: "%.0f%%", viewModel.config.colorSeparation * 100.0),
                binding: $viewModel.config.colorSeparation,
                range: 0.00...1.00
            )
            catalogFilterAndRandomRow
            searchFieldRow
            swatchCatalogGrid
        }
    }

    private var activeCombinationCard: some View {
        let combo = viewModel.activeCombination
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(combo.codeLabel) · \(combo.seriesLabel)")
                    .font(.system(.caption, design: .monospaced).weight(.semibold))
                Spacer()
                Text("\(viewModel.config.activeColorCount) of \(combo.swatchCount) active")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            ProportionalHarmonyBar(combination: combo, height: 14)

            Text(combo.title)
                .font(.caption)
                .lineLimit(1)

            Text(combo.swatches.map(\.japaneseName).joined(separator: " · "))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(9)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var activeColorCountRow: some View {
        HStack(spacing: 6) {
            Text("Colors")
                .font(.caption)
                .foregroundStyle(.secondary)

            Picker(
                "",
                selection: Binding(
                    get: { viewModel.config.activeColorCount },
                    set: { viewModel.setActiveColorCount($0, undoManager: undoManager) }
                )
            ) {
                Text("1").tag(1)
                Text("2").tag(2)
                Text("3").tag(3)
                Text("4").tag(4)
            }
            .labelsHidden()
            .pickerStyle(.segmented)

            Button {
                viewModel.randomizeActiveColorCount(undoManager: undoManager)
            } label: {
                Image(systemName: "dice")
                    .font(.caption.weight(.medium))
            }
            .buttonStyle(.bordered)
            .help("Random Color Count (1–4 active shader channels)")
        }
    }

    private var catalogFilterAndRandomRow: some View {
        VStack(alignment: .leading, spacing: 7) {
            Picker(
                "Filter",
                selection: Binding(
                    get: { viewModel.colorCountFilter },
                    set: { viewModel.setColorCountFilter($0) }
                )
            ) {
                ForEach(HarmonyColorCountFilter.allCases) { flt in
                    Text(flt.shortLabel == "All" ? "All" : "\(flt.shortLabel) Colors").tag(flt)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)

            Button {
                viewModel.randomizeHarmonyPalette(undoManager: undoManager)
            } label: {
                Label("Random Pigment Harmony", systemImage: "sparkles")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .help("Draw a random pigment harmony and smoothly transition shader colors (⇧⌘R)")
        }
    }

    private var searchFieldRow: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("Search #001–#420, English or Japanese…", text: $viewModel.harmonySearchQuery)
                .textFieldStyle(.plain)
                .font(.caption)
            if !viewModel.harmonySearchQuery.isEmpty {
                Button {
                    viewModel.harmonySearchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    private var swatchCatalogGrid: some View {
        let matches = viewModel.filteredCombinations
        return ScrollView {
            LazyVGrid(columns: gridColumns, spacing: 7) {
                ForEach(matches) { combo in
                    HarmonySwatchTile(
                        combination: combo,
                        isSelected: combo.id == viewModel.config.harmonyCombinationId
                    ) {
                        viewModel.selectHarmonyCombination(combo, undoManager: undoManager)
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .frame(height: 196)
    }
}

/// Proportional non-equal pigment swatch strip (72/28, 68/24/8, or 64/22/9/5).
struct ProportionalHarmonyBar: View {
    let combination: HarmonyCombination
    let height: CGFloat

    var body: some View {
        GeometryReader { geo in
            let weights = combination.proportionalWeights
            HStack(spacing: 0) {
                ForEach(Array(combination.swatches.enumerated()), id: \.offset) { idx, swatch in
                    let fraction = idx < weights.count ? weights[idx] : (1.0 / CGFloat(combination.swatches.count))
                    Rectangle()
                        .fill(swatch.color.swiftUIColor)
                        .frame(width: max(2, geo.size.width * fraction))
                }
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(.primary.opacity(0.14), lineWidth: 0.5)
        )
    }
}

private struct HarmonySwatchTile: View {
    let combination: HarmonyCombination
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(combination.codeLabel)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    Spacer()
                    Text("S\(combination.series)")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                ProportionalHarmonyBar(combination: combination, height: 11)
                Text(combination.title)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(6)
            .background(
                isSelected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.035),
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.accentColor : Color.primary.opacity(0.10),
                        lineWidth: isSelected ? 1.2 : 0.5
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
