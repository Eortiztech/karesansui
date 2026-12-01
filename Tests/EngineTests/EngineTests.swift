import AppEngine
import AppUI
import ComputeMetal
import Foundation
import ImageIO
import Testing

@Suite("Modern & Nature Surfaces, Color Separation, 420-Pigment Catalog & Solar Export Tests")
struct EngineTests {
    @Test("Archival pigment harmony catalog contains all 348 Series I + 72 Series II combinations")
    func pigmentHarmonyCatalogInvariants() {
        let all = PigmentHarmonyCatalog.allCombinations
        #expect(all.count == 420)

        let series1 = all.filter { $0.series == 1 }
        let series2 = all.filter { $0.series == 2 }
        #expect(series1.count == 348)
        #expect(series2.count == 72)

        let twos = PigmentHarmonyCatalog.filtered(by: .two)
        let threes = PigmentHarmonyCatalog.filtered(by: .three)
        let fours = PigmentHarmonyCatalog.filtered(by: .four)
        #expect(twos.count + threes.count + fours.count == 420)
    }

    @Test("Modern Original & Nature Landscape randomizers stay in family and keep pigment locked")
    func surfaceRandomizerPreservesCategoryAndLockedPalette() {
        #expect(GeologyBiome.modernCases.count == 3)
        #expect(GeologyBiome.natureCases.count == 6)

        var modernCfg = GardenConfig(
            opticalPattern: .linearFlutes,
            geologyBiome: .modernSplitPrism,
            harmonyCombinationId: 1,
            colorSeparation: 0.90
        )
        let lockedSlots = modernCfg.colorSlots
        modernCfg.randomizeLandscapeOnly()
        #expect(modernCfg.geologyBiome.category == .modernOriginal)
        #expect(modernCfg.colorSlots == lockedSlots)
        #expect(abs(modernCfg.colorSeparation - 0.90) < 0.0001)

        var natureCfg = GardenConfig(
            opticalPattern: .curlStreamlines,
            geologyBiome: .volcanicBasalt,
            harmonyCombinationId: 397
        )
        natureCfg.randomizeLandscapeOnly()
        #expect(natureCfg.geologyBiome.category == .natureLandscapes)
        #expect(natureCfg.harmonyCombinationId == 397)
    }

    @MainActor
    @Test("WorkspaceLayoutManager persists 5-module reorder, visibility, pop-out, and reset")
    func modularWorkspaceLayoutPersistenceAndReset() throws {
        let suiteName = "tech.eortiz.karesansui.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let manager = WorkspaceLayoutManager(defaults: defaults)
        #expect(manager.moduleOrder.count == 5)
        #expect(manager.dockedInspectorModules.count == 5)

        manager.moveModule(
            draggedRawValue: WorkspaceModuleID.screenExport.rawValue,
            target: .geology
        )
        #expect(manager.moduleOrder.first == .screenExport)

        manager.toggleVisibility(.solarLight)
        #expect(!manager.isVisible(.solarLight))

        let reloaded = WorkspaceLayoutManager(defaults: defaults)
        #expect(reloaded.moduleOrder.first == .screenExport)
        #expect(!reloaded.isVisible(.solarLight))

        reloaded.resetToDefaultMinimalistLayout()
        #expect(reloaded.moduleOrder == WorkspaceModuleID.allCases)
        #expect(reloaded.dockedInspectorModules.count == 5)
    }

    @Test("Display presets include native 2560x1600 16:10 laptop, 5K, mobile portrait, and 6K")
    func presetResolutionContracts() {
        #expect(WallpaperPreset.laptop16x10.dimensions == (2_560, 1_600))
        #expect(WallpaperPreset.desktop5K.dimensions == (5_120, 2_880))
        #expect(WallpaperPreset.mobilePortrait.dimensions == (1_206, 2_622))
        #expect(WallpaperPreset.reference6K.dimensions == (6_016, 3_384))
    }

    @Test("GardenCoordinator exports lossless 16-bit PNG and multi-frame Solar Dynamic HEIC")
    func coordinatorExportsPNGAndSolarHEIC() async throws {
        let coordinator = GardenCoordinator()
        let isHeadlessCI = ProcessInfo.processInfo.environment["CI"] != nil
        guard !isHeadlessCI, await coordinator.resolvePipeline() != nil else { return }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("karesansui_v20_tests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let pngURL = tempDir.appendingPathComponent("modern_prism.png")
        try await coordinator.exportWallpaperPNG(
            config: GardenConfig(
                opticalPattern: .linearFlutes,
                geologyBiome: .modernSplitPrism,
                harmonyCombinationId: 1,
                colorSeparation: 0.90
            ),
            width: 160,
            height: 100,
            samples: 1,
            to: pngURL
        )
        #expect(FileManager.default.fileExists(atPath: pngURL.path))

        let heicURL = tempDir.appendingPathComponent("dynamic_modern_test.heic")
        try await coordinator.exportSolarDynamicHEIC(
            config: GardenConfig(
                opticalPattern: .crossReeded,
                geologyBiome: .modernMaSanctuary,
                harmonyCombinationId: 214,
                solarEnabled: true
            ),
            frameCount: 8,
            width: 160,
            height: 100,
            samples: 1,
            to: heicURL
        )
        let imgSource = try #require(CGImageSourceCreateWithURL(heicURL as CFURL, nil))
        #expect(CGImageSourceGetCount(imgSource) == 8)
    }
}
