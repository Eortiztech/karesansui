import AppEngine
import Foundation

extension StudioViewModel {
    public func selectGeologyBiome(_ biome: GeologyBiome, undoManager: UndoManager?) {
        var updated = config
        updated.applyBiomeDefaults(biome)
        applyConfig(updated, undoManager: undoManager, actionName: "Select \(biome.shortTitle)")
    }

    public func selectOpticalPattern(_ pattern: OpticalPattern, undoManager: UndoManager?) {
        var updated = config
        updated.opticalPattern = pattern
        applyConfig(updated, undoManager: undoManager, actionName: "Select \(pattern.shortTitle)")
    }

    /// Generates a fresh procedural geological landscape while keeping the active pigment harmony locked.
    public func randomizeLandscape(undoManager: UndoManager?) {
        var updated = config
        updated.randomizeLandscapeOnly()
        applyConfig(updated, undoManager: undoManager, actionName: "Randomize Geological Landscape")
        let geoHex = String(updated.geologySeed & 0xFFFF, radix: 16, uppercase: true)
        statusMessage = "\(updated.geologyBiome.shortTitle) (#\(geoHex)) · "
            + "Harmony \(activeCombination.codeLabel) Locked"
    }

    public func regenerateRandomPattern(undoManager: UndoManager?) {
        var nextSeed = UInt64.random(in: 1...0xFFFF_FFFF_FFFF)
        if nextSeed == config.seed { nextSeed &+= 1 }
        var updated = config
        updated.seed = nextSeed
        if let nextPattern = OpticalPattern.allCases.filter({ $0 != config.opticalPattern }).randomElement() {
            updated.opticalPattern = nextPattern
        }
        audioPlayer.reseedLoops(seed: nextSeed)
        applyConfig(updated, undoManager: undoManager, actionName: "Randomize Optical Glass Pattern")
    }

    public func randomizeHarmonyPalette(undoManager: UndoManager?) {
        let randomCombo = PigmentHarmonyCatalog.randomCombination(
            matching: colorCountFilter,
            excludingId: config.harmonyCombinationId
        )
        selectHarmonyCombination(randomCombo, undoManager: undoManager)
    }

    public func setColorCountFilter(_ filter: HarmonyColorCountFilter) {
        colorCountFilter = filter
        if let exactCount = filter.swatchCount {
            config.activeColorCount = exactCount
            statusMessage = "Filtered to \(filter.title) · \(activeLoopLayerLabel)"
        } else {
            statusMessage = "Showing all 420 Series I & Series II pigment harmonies"
        }
    }

    public func setActiveColorCount(_ count: Int, undoManager: UndoManager?) {
        let clamped = min(max(count, 1), 4)
        guard config.activeColorCount != clamped else { return }
        var updated = config
        updated.activeColorCount = clamped
        applyConfig(updated, undoManager: undoManager, actionName: "Set Active Color Count")
        statusMessage = "\(activeCombination.codeLabel) · \(clamped) color"
            + (clamped == 1 ? "" : "s") + " · \(activeLoopLayerLabel)"
    }

    public func randomizeActiveColorCount(undoManager: UndoManager?) {
        let candidates = [1, 2, 3, 4].filter { $0 != config.activeColorCount }
        let picked = candidates.randomElement() ?? 3
        switch picked {
        case 2:  colorCountFilter = .two
        case 3:  colorCountFilter = .three
        case 4:  colorCountFilter = .four
        default: colorCountFilter = .all
        }
        setActiveColorCount(picked, undoManager: undoManager)
    }

    public func selectScreenPreset(_ preset: WallpaperPreset) {
        selectedPreset = preset
        statusMessage = "\(preset.title) (\(preset.aspectLabel)) · \(activeCombination.codeLabel)"
    }

    public func reseedTapeLoops() {
        let freshSeed = UInt64.random(in: 1...0xFFFF_FFFF_FFFF)
        audioPlayer.reseedLoops(seed: freshSeed)
        statusMessage = "Reseeded 7 asynchronous tape loops (\(config.theme.shortTitle))"
    }

    public func toggleAmbientAudio() {
        isAudioPlaying.toggle()
        statusMessage = isAudioPlaying
            ? "\(config.theme.shortTitle) · \(activeLoopLayerLabel) active"
            : "Ambient soundscape muted"
    }

    public func toggleModulePopOut(_ module: WorkspaceModuleID) {
        floatingPanels.togglePopOut(module: module, viewModel: self)
        statusMessage = layoutManager.isPoppedOut(module)
            ? "Popped out \(module.title) utility panel"
            : "Docked \(module.title) into inspector"
    }

    public func dockFloatingModule(_ module: WorkspaceModuleID) {
        floatingPanels.dockModule(module, viewModel: self)
        statusMessage = "Docked \(module.title) into inspector"
    }

    public func resetWorkspaceLayout() {
        floatingPanels.dockAll(viewModel: self)
        layoutManager.resetToDefaultMinimalistLayout()
        showInspector = true
        statusMessage = "Reset workspace to default minimalist layout"
    }
}
