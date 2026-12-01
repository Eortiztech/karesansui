import AppEngine
@preconcurrency import AppKit
import ComputeMetal
@preconcurrency import Foundation
import Observation
import SwiftUI

/// Main-actor visual studio state tuned for Apple Silicon M1+ 16 GB unified memory.
@MainActor
@Observable
public final class StudioViewModel {
    public var config: GardenConfig
    public var colorCountFilter: HarmonyColorCountFilter = .all
    public var harmonySearchQuery: String = ""
    public var selectedPreset: WallpaperPreset = .laptop16x10
    public var solarFrameCount: SolarFrameCount = .sixteen
    public var isPlayingDayCycle: Bool = false
    public var showSafeZoneGuides: Bool = true
    public var showInspector: Bool = true
    public var previewSamples: UInt32 = 2

    public internal(set) var isBusy: Bool = false
    public var statusMessage: String = "Modern Split Prism · Harmony #001 · Crisp Separation"
    public private(set) var pipeline: MetalPipeline?

    public let layoutManager: WorkspaceLayoutManager
    let floatingPanels = FloatingModulePanelController()
    let coordinator: GardenCoordinator
    var dayCycleTask: Task<Void, Never>?
    private var paletteTransitionTask: Task<Void, Never>?

    public init(
        initialConfig: GardenConfig = GardenConfig(),
        layoutDefaults: UserDefaults = .standard
    ) {
        self.config = initialConfig
        self.layoutManager = WorkspaceLayoutManager(defaults: layoutDefaults)
        let syncPipeline = try? MetalPipeline()
        self.pipeline = syncPipeline
        self.coordinator = GardenCoordinator(sharedPipeline: syncPipeline)
        self.floatingPanels.onPanelClosed = { [weak self] closedModule in
            self?.layoutManager.markDocked(closedModule)
        }
    }

    public var activeCombination: HarmonyCombination {
        PigmentHarmonyCatalog.combination(id: config.harmonyCombinationId)
    }

    public var filteredCombinations: [HarmonyCombination] {
        PigmentHarmonyCatalog.filtered(by: colorCountFilter, searchQuery: harmonySearchQuery)
    }

    public func bootstrap() async {
        if pipeline == nil {
            pipeline = await coordinator.resolvePipeline()
        }
    }

    public func shutdownStudio() {
        stopDayCyclePlayback()
        paletteTransitionTask?.cancel()
        floatingPanels.dockAll(viewModel: self)
    }

    public func selectHarmonyCombination(_ combo: HarmonyCombination, undoManager: UndoManager?) {
        let prior = config
        let targetSlots = combo.shaderSlots
        let resolvedCount = colorCountFilter.swatchCount ?? combo.swatchCount

        config.harmonyCombinationId = combo.id
        config.activeColorCount = resolvedCount
        statusMessage = "Harmony \(combo.codeLabel) · \(resolvedCount) Separated Zones · \(combo.title)"

        undoManager?.registerUndo(withTarget: self) { target in
            MainActor.assumeIsolated {
                target.applyConfig(prior, undoManager: undoManager, actionName: "Select Pigment Harmony")
            }
        }
        undoManager?.setActionName("Select Harmony \(combo.codeLabel)")
        animateShaderSlots(from: prior.colorSlots, to: targetSlots)
    }

    public func applyConfig(_ newConfig: GardenConfig, undoManager: UndoManager?, actionName: String) {
        paletteTransitionTask?.cancel()
        let prior = config
        config = newConfig
        statusMessage = "\(activeCombination.codeLabel) · "
            + "\(newConfig.geologyBiome.shortTitle) · \(newConfig.opticalPattern.shortTitle)"

        undoManager?.registerUndo(withTarget: self) { target in
            MainActor.assumeIsolated {
                target.applyConfig(prior, undoManager: undoManager, actionName: actionName)
            }
        }
        undoManager?.setActionName(actionName)
    }

    private func animateShaderSlots(from startSlots: HarmonyShaderSlots, to endSlots: HarmonyShaderSlots) {
        paletteTransitionTask?.cancel()
        paletteTransitionTask = Task { @MainActor [weak self] in
            let totalFrames = 14
            for step in 1...totalFrames {
                if Task.isCancelled { return }
                let rawT = Float(step) / Float(totalFrames)
                let inv = 1.0 - rawT
                let eased = 1.0 - (inv * inv * inv)
                self?.config.colorSlots = startSlots.interpolated(to: endSlots, progress: eased)
                try? await Task.sleep(for: .milliseconds(16))
            }
            if !Task.isCancelled {
                self?.config.colorSlots = endSlots
            }
        }
    }
}
