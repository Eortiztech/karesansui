import AppEngine
@preconcurrency import AppKit
import ComputeMetal
@preconcurrency import Foundation
import Observation
import SwiftUI

/// Main-actor studio state mediating Geology, Optical Glass, Pigment Harmony, Solar Arc, and 7-Loop Tape Soundscape.
@MainActor
@Observable
public final class StudioViewModel {
    public var config: GardenConfig {
        didSet {
            if config.seed != oldValue.seed
                || config.theme != oldValue.theme
                || config.harmonyCombinationId != oldValue.harmonyCombinationId {
                let pitchSeed = config.seed ^ UInt64(config.harmonyCombinationId &* 0x9E37)
                audioPlayer.updateScene(seed: pitchSeed, theme: config.theme)
            }
            if config.solarEnabled != oldValue.solarEnabled
                || config.solarHour != oldValue.solarHour
                || config.latitudePreset != oldValue.latitudePreset
                || config.customLatitude != oldValue.customLatitude
                || config.activeColorCount != oldValue.activeColorCount {
                syncAudioSolarAndHarmony()
            }
        }
    }

    public var colorCountFilter: HarmonyColorCountFilter = .all
    public var harmonySearchQuery: String = ""
    public var selectedPreset: WallpaperPreset = .desktop5K
    public var solarFrameCount: SolarFrameCount = .sixteen
    public var isPlayingDayCycle: Bool = false
    public var showSafeZoneGuides: Bool = true
    public var showInspector: Bool = true
    public var previewSamples: UInt32 = 2
    public var liveNotePulse: Float = 0.0

    public var isAudioPlaying: Bool = true {
        didSet {
            audioPlayer.setLevel(volume: audioVolume, isPlaying: isAudioPlaying)
            if !isAudioPlaying { liveNotePulse = 0.0 }
        }
    }
    public var audioVolume: Float = 0.58 {
        didSet { audioPlayer.setLevel(volume: audioVolume, isPlaying: isAudioPlaying) }
    }
    public var loopDensity: Float = 0.72 {
        didSet { audioPlayer.setLoopDensity(loopDensity) }
    }

    public internal(set) var isBusy: Bool = false
    public var statusMessage: String = "Harmony #348 · Tide Flats · Curl Flow · 7 Tape Loops"
    public private(set) var pipeline: MetalPipeline?

    public let layoutManager: WorkspaceLayoutManager
    let floatingPanels = FloatingModulePanelController()
    let coordinator: GardenCoordinator
    let audioPlayer: any AmbientSynthPlayerProtocol
    private var didStartAudio: Bool = false
    var dayCycleTask: Task<Void, Never>?
    private var paletteTransitionTask: Task<Void, Never>?
    private var pulseObserverTask: Task<Void, Never>?

    public init(
        initialConfig: GardenConfig = GardenConfig(),
        synthPlayer: (any AmbientSynthPlayerProtocol)? = nil,
        layoutDefaults: UserDefaults = .standard
    ) {
        self.config = initialConfig
        self.layoutManager = WorkspaceLayoutManager(defaults: layoutDefaults)
        self.audioPlayer = synthPlayer ?? AmbientSynthFactory.makeDefaultPlayer()
        let syncPipeline = try? MetalPipeline()
        self.pipeline = syncPipeline
        self.coordinator = GardenCoordinator(sharedPipeline: syncPipeline)
        self.floatingPanels.onPanelClosed = { [weak self] closedModule in
            self?.layoutManager.markDocked(closedModule)
        }
    }

    public var activeLoopLayerLabel: String {
        let loopCount: Int
        switch config.activeColorCount {
        case 1:  loopCount = 3
        case 2:  loopCount = 4
        case 3:  loopCount = 6
        default: loopCount = 7
        }
        if config.solarEnabled && config.currentSolarAngles.altitude < -4.0 {
            return "\(loopCount) Loops · 0.82×"
        }
        return "\(loopCount) Tape Loops"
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
        if !didStartAudio {
            didStartAudio = true
            audioPlayer.start(
                config: config,
                volume: audioVolume,
                loopDensity: loopDensity,
                isPlaying: isAudioPlaying
            )
            startPulseObserver()
        }
    }

    public func shutdownAudio() {
        stopDayCyclePlayback()
        paletteTransitionTask?.cancel()
        pulseObserverTask?.cancel()
        floatingPanels.dockAll(viewModel: self)
        audioPlayer.stop()
    }

    public func selectHarmonyCombination(_ combo: HarmonyCombination, undoManager: UndoManager?) {
        let prior = config
        let targetSlots = combo.shaderSlots
        let resolvedCount = colorCountFilter.swatchCount ?? combo.swatchCount

        config.harmonyCombinationId = combo.id
        config.activeColorCount = resolvedCount
        config.theme = combo.recommendedTheme
        statusMessage = "Harmony \(combo.codeLabel) · \(activeLoopLayerLabel) · \(combo.title)"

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

    private func syncAudioSolarAndHarmony() {
        let angles = config.currentSolarAngles
        audioPlayer.updateSolarAndHarmony(
            solarEnabled: config.solarEnabled,
            solarHour: config.solarHour,
            solarAltitude: angles.altitude,
            activeColorCount: config.activeColorCount
        )
    }

    private func startPulseObserver() {
        pulseObserverTask?.cancel()
        pulseObserverTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(33))
                guard let self, self.isAudioPlaying else { continue }
                let nextPulse = self.audioPlayer.currentVisualPulse
                if abs(nextPulse - self.liveNotePulse) > 0.005 {
                    self.liveNotePulse = nextPulse
                } else if nextPulse <= 0.004 && self.liveNotePulse != 0.0 {
                    self.liveNotePulse = 0.0
                }
            }
        }
    }

    private func animateShaderSlots(from startSlots: HarmonyShaderSlots, to endSlots: HarmonyShaderSlots) {
        paletteTransitionTask?.cancel()
        paletteTransitionTask = Task { @MainActor [weak self] in
            let totalFrames = 18
            for step in 1...totalFrames {
                if Task.isCancelled { return }
                let rawT = Float(step) / Float(totalFrames)
                let inv = 1.0 - rawT
                let eased = 1.0 - (inv * inv * inv)
                self?.config.colorSlots = startSlots.interpolated(to: endSlots, progress: eased)
                try? await Task.sleep(for: .milliseconds(15))
            }
            if !Task.isCancelled {
                self?.config.colorSlots = endSlots
            }
        }
    }
}
