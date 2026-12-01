import AppEngine
import SwiftUI

/// Reusable minimalist 0.5pt hairline divider.
struct HairlineDivider: View {
    var body: some View {
        Rectangle()
            .fill(.primary.opacity(0.11))
            .frame(height: 0.5)
    }
}

/// Switches cleanly over the 5 visual studio inspector modules.
struct ModuleContentBodyView: View {
    let module: WorkspaceModuleID
    @Bindable var viewModel: StudioViewModel

    var body: some View {
        switch module {
        case .geology:
            GeologicalEnvironmentModuleView(viewModel: viewModel)
        case .optics:
            OpticalPatternModuleView(viewModel: viewModel)
        case .pigmentHarmony:
            HarmonyPaletteInspectorSection(viewModel: viewModel)
        case .solarLight:
            SolarInspectorSection(viewModel: viewModel)
        case .screenExport:
            ScreenExportModuleView(viewModel: viewModel)
        }
    }
}

/// Translucent `.ultraThinMaterial` modular inspector with collapsible, reorderable, pop-out cards.
public struct StudioInspectorView: View {
    @Bindable var viewModel: StudioViewModel

    public init(viewModel: StudioViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let activeModules = viewModel.layoutManager.dockedInspectorModules

        ScrollView {
            VStack(alignment: .leading, spacing: 9) {
                if activeModules.isEmpty {
                    emptyModulesPlaceholder
                } else {
                    ForEach(activeModules) { module in
                        ModularInspectorCard(module: module, viewModel: viewModel)
                            .draggable(module.rawValue)
                            .dropDestination(for: String.self) { items, _ in
                                guard let draggedRaw = items.first else { return false }
                                withAnimation(.spring(duration: 0.22, bounce: 0.0)) {
                                    viewModel.layoutManager.moveModule(
                                        draggedRawValue: draggedRaw,
                                        target: module
                                    )
                                }
                                return true
                            }
                    }
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
        }
        .controlSize(.small)
        .background(.ultraThinMaterial)
    }

    private var emptyModulesPlaceholder: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("No Docked Modules", systemImage: "square.grid.2x2")
                .font(.caption.weight(.semibold))
            Text("All studio modules are currently hidden or popped out as floating panels.")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Button {
                viewModel.resetWorkspaceLayout()
            } label: {
                Label("Reset Minimalist Layout (⌘0)", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(12)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(.primary.opacity(0.11), lineWidth: 0.5)
        )
    }
}

/// Individual collapsible (`DisclosureGroup`), drag-reorderable, pop-out module card.
private struct ModularInspectorCard: View {
    let module: WorkspaceModuleID
    @Bindable var viewModel: StudioViewModel

    var body: some View {
        DisclosureGroup(
            isExpanded: Binding(
                get: { !viewModel.layoutManager.isCollapsed(module) },
                set: { expanded in
                    viewModel.layoutManager.setCollapsed(!expanded, for: module)
                }
            )
        ) {
            VStack(alignment: .leading, spacing: 8) {
                HairlineDivider()
                    .padding(.top, 4)
                ModuleContentBodyView(module: module, viewModel: viewModel)
            }
            .padding(.top, 2)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .help("Drag to reorder module")

                Image(systemName: module.symbolName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(module.headerBadge)
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 2)

                Button {
                    viewModel.toggleModulePopOut(module)
                } label: {
                    Image(systemName: "pip.exit")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Pop out \(module.title) into a floating utility panel")

                Button {
                    viewModel.layoutManager.toggleVisibility(module)
                } label: {
                    Image(systemName: "eye.slash")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .help("Hide \(module.title) (re-enable anytime from the Modules menu)")
            }
        }
        .padding(9)
        .background(.primary.opacity(0.032), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(.primary.opacity(0.11), lineWidth: 0.5)
        )
    }
}

/// Complete macOS Menu Bar Commands (`⌘G` Surface/Landscape, `⌘R` Optics, `⇧⌘R` Harmony, `⌘0` Reset).
public struct StudioCommands: Commands {
    private let viewModel: StudioViewModel

    public init(viewModel: StudioViewModel) {
        self.viewModel = viewModel
    }

    public var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Randomize Surface / Landscape") {
                viewModel.randomizeLandscape(undoManager: nil)
            }
            .keyboardShortcut("g", modifiers: [.command])

            Button("Randomize Optical Glass Pattern") {
                viewModel.regenerateRandomPattern(undoManager: nil)
            }
            .keyboardShortcut("r", modifiers: [.command])

            Button("Random Pigment Harmony") {
                viewModel.randomizeHarmonyPalette(undoManager: nil)
            }
            .keyboardShortcut("r", modifiers: [.command, .shift])

            Divider()

            Button("Export 16-Bit PNG…") {
                viewModel.exportSelectedPresetInteractive()
            }
            .keyboardShortcut("e", modifiers: [.command])

            Button("Export All 3 Screen Sizes…") {
                viewModel.exportAllThreeSizesInteractive()
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])

            Button("Export Solar Dynamic Wallpaper (.heic)…") {
                viewModel.exportSolarDynamicHEICInteractive()
            }
            .keyboardShortcut("d", modifiers: [.command, .shift])

            Button("Export Mobile Portrait Solar Frame Set…") {
                viewModel.exportMobileSolarFramesInteractive()
            }
            .keyboardShortcut("i", modifiers: [.command, .shift])

            Button("Set as macOS Desktop Wallpaper") {
                viewModel.setAsDesktopWallpaper()
            }
            .keyboardShortcut("w", modifiers: [.command, .shift])
        }

        CommandMenu("Style") {
            Button("Modern Original Styles") {
                viewModel.selectSurfaceCategory(.modernOriginal, undoManager: nil)
            }
            .keyboardShortcut("m", modifiers: [.command, .shift])

            Button("Nature Landscape Biomes") {
                viewModel.selectSurfaceCategory(.natureLandscapes, undoManager: nil)
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])
        }

        CommandMenu("Modules") {
            ForEach(WorkspaceModuleID.allCases) { mod in
                Button(
                    viewModel.layoutManager.isVisible(mod) ? "✓ \(mod.title)" : mod.title
                ) {
                    viewModel.layoutManager.toggleVisibility(mod)
                }
            }
            Divider()
            Button("Reset Minimalist Workspace Layout") {
                viewModel.resetWorkspaceLayout()
            }
            .keyboardShortcut("0", modifiers: [.command])
        }

        CommandMenu("Preview") {
            ForEach(WallpaperPreset.allCases) { preset in
                Button("\(preset.title) (\(preset.aspectLabel))") {
                    viewModel.selectScreenPreset(preset)
                }
                .keyboardShortcut(shortcutKey(for: preset), modifiers: [.command])
            }
        }
    }

    private func shortcutKey(for preset: WallpaperPreset) -> KeyEquivalent {
        switch preset {
        case .desktop5K:      return "1"
        case .laptop16x10:    return "2"
        case .mobilePortrait: return "3"
        case .reference6K:    return "4"
        }
    }
}
