import AppEngine
import SwiftUI

/// Minimalist desktop studio window: 90%+ unobstructed Metal viewport + modular `.ultraThinMaterial` inspector.
public struct MainStudioView: View {
    @Bindable var viewModel: StudioViewModel
    @Environment(\.undoManager) private var undoManager
    @State private var showSoundscapePopover: Bool = false

    public init(viewModel: StudioViewModel) {
        self.viewModel = viewModel
    }

    private var shouldShowDockedSidebar: Bool {
        guard viewModel.showInspector else { return false }
        let docked = viewModel.layoutManager.dockedInspectorModules
        let popped = viewModel.layoutManager.poppedOutModules
        if docked.isEmpty && !popped.isEmpty {
            return false
        }
        return true
    }

    public var body: some View {
        ZStack(alignment: .trailing) {
            pureLiveCanvas

            if shouldShowDockedSidebar {
                HStack(spacing: 0) {
                    Rectangle()
                        .fill(.primary.opacity(0.12))
                        .frame(width: 0.5)
                    StudioInspectorView(viewModel: viewModel)
                        .frame(width: 298)
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.24, bounce: 0.0), value: shouldShowDockedSidebar)
        .toolbar {
            studioToolbar
        }
        .task {
            await viewModel.bootstrap()
        }
    }

    private var pureLiveCanvas: some View {
        GeometryReader { geo in
            let inspectorWidth: CGFloat = shouldShowDockedSidebar ? 298.0 : 0.0
            let canvasWidth = max(180.0, geo.size.width - inspectorWidth)
            let availW = max(140.0, canvasWidth - 28.0)
            let availH = max(140.0, geo.size.height - 44.0)
            let targetRatio = viewModel.selectedPreset.aspectRatio
            let fittedSize = Self.fitAspectFrame(
                availableWidth: availW,
                availableHeight: availH,
                aspectRatio: targetRatio
            )

            ZStack {
                Color(nsColor: .underPageBackgroundColor)
                    .ignoresSafeArea()

                HStack(spacing: 0) {
                    ZStack {
                        ZStack {
                            MetalGardenView(
                                pipeline: viewModel.pipeline,
                                config: viewModel.config,
                                targetAspectRatio: targetRatio,
                                previewSamples: viewModel.previewSamples,
                                notePulse: viewModel.liveNotePulse
                            )

                            if viewModel.selectedPreset == .mobilePortrait && viewModel.showSafeZoneGuides {
                                MobileLockScreenGuideOverlay()
                                    .allowsHitTesting(false)
                            }
                        }
                        .frame(width: fittedSize.width, height: fittedSize.height)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(.primary.opacity(0.13), lineWidth: 0.5)
                        )
                        .shadow(color: .black.opacity(0.32), radius: 18, x: 0, y: 8)

                        VStack {
                            Spacer()
                            statusPill
                        }
                        .padding(.bottom, 10)
                    }
                    .frame(width: canvasWidth, height: geo.size.height)

                    Spacer(minLength: 0)
                }
            }
        }
    }

    private var statusPill: some View {
        HStack(spacing: 9) {
            if viewModel.isBusy {
                ProgressView()
                    .controlSize(.small)
            } else {
                Circle()
                    .fill(viewModel.activeCombination.shaderSlots.color3.swiftUIColor)
                    .frame(width: 7, height: 7)
            }
            Text(viewModel.statusMessage)
                .font(.caption)
                .lineLimit(1)
            Rectangle()
                .fill(.primary.opacity(0.16))
                .frame(width: 0.5, height: 11)
            Text(viewModel.selectedPreset.aspectLabel)
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(.primary.opacity(0.10), lineWidth: 0.5)
        )
    }

    @ToolbarContentBuilder
    private var studioToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                viewModel.randomizeLandscape(undoManager: undoManager)
            } label: {
                Label("Random Landscape", systemImage: "globe.americas.fill")
            }
            .help("Randomize procedural geological landscape while keeping pigment harmony locked (⌘G)")

            Button {
                viewModel.randomizeHarmonyPalette(undoManager: undoManager)
            } label: {
                Label("Random Palette", systemImage: "sparkles")
            }
            .help("Random Series I & II pigment harmony with smooth shader transition (⇧⌘R)")

            Button {
                viewModel.randomizeActiveColorCount(undoManager: undoManager)
            } label: {
                Label("Random Colors", systemImage: "dice")
            }
            .help("Randomize active pigment harmony color count (1–4 channels)")

            Button {
                viewModel.toggleDayCyclePlayback()
            } label: {
                Label(
                    viewModel.isPlayingDayCycle ? "Pause Solar" : "Play Solar",
                    systemImage: viewModel.isPlayingDayCycle ? "pause.fill" : "play.fill"
                )
            }
            .help("Play or pause live 24-hour solar arc across terrain & fluted glass")

            Button {
                viewModel.exportSelectedPresetInteractive()
            } label: {
                Label("Export", systemImage: "square.and.arrow.down")
            }
            .disabled(viewModel.isBusy)
            .help("Export lossless 16-bit PNG at selected display resolution (⌘E)")

            Button {
                showSoundscapePopover.toggle()
            } label: {
                Label(
                    "Soundscape",
                    systemImage: viewModel.isAudioPlaying ? "speaker.wave.2.fill" : "speaker.slash.fill"
                )
            }
            .popover(isPresented: $showSoundscapePopover, arrowEdge: .bottom) {
                SoundscapeControlCard(viewModel: viewModel)
                    .frame(width: 268)
                    .padding(8)
            }
            .help("Open Asynchronous 7-Loop Tape Soundscape controls")

            modulesToolbarMenu

            Button {
                viewModel.showInspector.toggle()
            } label: {
                Label("Inspector", systemImage: "sidebar.trailing")
            }
            .help("Show or hide modular .ultraThinMaterial inspector")
        }
    }

    private var modulesToolbarMenu: some View {
        Menu {
            Section("Visible Studio Modules") {
                ForEach(WorkspaceModuleID.allCases) { mod in
                    Toggle(
                        isOn: Binding(
                            get: { viewModel.layoutManager.isVisible(mod) },
                            set: { _ in viewModel.layoutManager.toggleVisibility(mod) }
                        )
                    ) {
                        Label(mod.title, systemImage: mod.symbolName)
                    }
                }
            }

            Section("Floating Utility Panels") {
                ForEach(WorkspaceModuleID.allCases) { mod in
                    Button {
                        viewModel.toggleModulePopOut(mod)
                    } label: {
                        Label(
                            viewModel.layoutManager.isPoppedOut(mod)
                                ? "Dock \(mod.title)"
                                : "Pop Out \(mod.title)",
                            systemImage: viewModel.layoutManager.isPoppedOut(mod) ? "pip.enter" : "pip.exit"
                        )
                    }
                }
            }

            Divider()

            Button {
                viewModel.resetWorkspaceLayout()
            } label: {
                Label("Reset Minimalist Layout (⌘0)", systemImage: "arrow.counterclockwise")
            }
        } label: {
            Label("Modules", systemImage: "square.grid.2x2")
        }
        .help("Toggle, pop out, or reset modular workspace inspector panels")
    }

    private static func fitAspectFrame(
        availableWidth: CGFloat,
        availableHeight: CGFloat,
        aspectRatio: CGFloat
    ) -> CGSize {
        let safeAspect = max(aspectRatio, 0.2)
        if availableWidth / availableHeight > safeAspect {
            let height = availableHeight
            return CGSize(width: height * safeAspect, height: height)
        }
        let width = availableWidth
        return CGSize(width: width, height: width / safeAspect)
    }
}

/// Proportional Mobile Portrait Lock Screen safe-zone guide overlay (Top Pill, Clock, Widgets, Bottom Bar).
struct MobileLockScreenGuideOverlay: View {
    var body: some View {
        GeometryReader { geo in
            let wPx = geo.size.width
            let hPx = geo.size.height

            ZStack {
                Capsule()
                    .fill(.black.opacity(0.65))
                    .overlay(Capsule().strokeBorder(.white.opacity(0.26), lineWidth: 0.5))
                    .frame(width: wPx * 0.30, height: hPx * 0.032)
                    .position(x: wPx * 0.50, y: hPx * 0.038)

                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(style: StrokeStyle(lineWidth: 0.75, dash: [5, 4]))
                    .foregroundStyle(.white.opacity(0.42))
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(.white.opacity(0.035))
                    )
                    .overlay(
                        VStack(spacing: 2) {
                            Text("9:41")
                                .font(.system(size: max(18, wPx * 0.16), weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.46))
                            Text("CLOCK & WIDGET SAFE ZONE")
                                .font(.system(size: max(8, wPx * 0.026), weight: .medium))
                                .foregroundStyle(.white.opacity(0.38))
                        }
                    )
                    .frame(width: wPx * 0.82, height: hPx * 0.22)
                    .position(x: wPx * 0.50, y: hPx * 0.21)

                Capsule()
                    .fill(.white.opacity(0.42))
                    .frame(width: wPx * 0.36, height: max(3, hPx * 0.006))
                    .position(x: wPx * 0.50, y: hPx * 0.975)
            }
        }
    }
}
