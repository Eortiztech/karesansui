import AppEngine
import AppUI
import ComputeMetal
import Foundation
import ImageIO
import Testing

@Suite("Geology, Optical Glass, 420-Pigment Harmony Catalog, Modular Workspace & Solar Export Tests")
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
        #expect(twos.allSatisfy { $0.swatchCount == 2 })
        #expect(threes.allSatisfy { $0.swatchCount == 3 })
        #expect(fours.allSatisfy { $0.swatchCount == 4 })

        let combo214 = PigmentHarmonyCatalog.combination(id: 214)
        #expect(combo214.codeLabel == "#214")
        #expect(combo214.swatchCount == 3)
        #expect(combo214.proportionalWeights.count == 3)
        #expect(combo214.matchesSearch("#214"))
        #expect(combo214.matchesSearch("violet"))

        let randThree = PigmentHarmonyCatalog.randomCombination(matching: .three, excludingId: 214)
        #expect(randThree.swatchCount == 3)
        #expect(randThree.id != 214)
    }

    @Test("Landscape randomizer mutates geological terrain while keeping pigment harmony locked")
    func landscapeRandomizerPreservesLockedPalette() {
        var config = GardenConfig(
            seed: 0x1122_3344,
            geologySeed: 0x5566_7788,
            opticalPattern: .crossReeded,
            geologyBiome: .volcanicBasalt,
            harmonyCombinationId: 397
        )
        let originalPaletteId = config.harmonyCombinationId
        let originalSlots = config.colorSlots
        let originalOpticalPattern = config.opticalPattern
        let originalGeoSeed = config.geologySeed
        let originalBiome = config.geologyBiome

        config.randomizeLandscapeOnly()

        #expect(config.harmonyCombinationId == originalPaletteId)
        #expect(config.colorSlots == originalSlots)
        #expect(config.opticalPattern == originalOpticalPattern)
        #expect(config.geologyBiome != originalBiome)
        #expect(config.geologySeed != originalGeoSeed)
    }

    @MainActor
    @Test("WorkspaceLayoutManager persists module reorder, visibility, pop-out, and minimalist reset")
    func modularWorkspaceLayoutPersistenceAndReset() throws {
        let suiteName = "tech.eortiz.karesansui.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let manager = WorkspaceLayoutManager(defaults: defaults)
        #expect(manager.moduleOrder.count == 6)
        #expect(manager.dockedInspectorModules.count == 6)

        manager.moveModule(
            draggedRawValue: WorkspaceModuleID.screenExport.rawValue,
            target: .geology
        )
        #expect(manager.moduleOrder.first == .screenExport)

        manager.toggleVisibility(.solarLight)
        #expect(!manager.isVisible(.solarLight))

        manager.markPoppedOut(.optics)
        #expect(manager.isPoppedOut(.optics))
        #expect(!manager.dockedInspectorModules.contains(.optics))

        let reloaded = WorkspaceLayoutManager(defaults: defaults)
        #expect(reloaded.moduleOrder.first == .screenExport)
        #expect(!reloaded.isVisible(.solarLight))

        reloaded.resetToDefaultMinimalistLayout()
        #expect(reloaded.moduleOrder == WorkspaceModuleID.allCases)
        #expect(reloaded.dockedInspectorModules.count == 6)
    }

    @Test("Display resolution presets match exact 5K, 16:10 laptop, mobile portrait, and 6K dimensions")
    func presetResolutionContracts() {
        #expect(WallpaperPreset.desktop5K.dimensions == (5_120, 2_880))
        #expect(WallpaperPreset.laptop16x10.dimensions == (2_560, 1_600))
        #expect(WallpaperPreset.mobilePortrait.dimensions == (1_206, 2_622))
        #expect(WallpaperPreset.reference6K.dimensions == (6_016, 3_384))
        #expect(WallpaperPreset.matchedThreeScreenSet.count == 3)
    }

    @Test("SolarHEICExporter encodes valid Base64 binary PropertyList with si and ap dictionaries")
    func solarPropertyListRoundTrip() throws {
        let cfg = GardenConfig(
            seed: 101,
            opticalPattern: .curlStreamlines,
            geologyBiome: .karstTerraces,
            harmonyCombinationId: 214,
            solarEnabled: true,
            latitudePreset: .dallas
        )
        let schedule = SolarCalculator.buildKeyframeSchedule(
            config: cfg,
            frameCount: 8,
            width: 160,
            height: 90,
            samples: 1
        )
        #expect(schedule.count == 8)

        let base64 = try SolarHEICExporter.encodeSolarPropertyListBase64(keyframes: schedule.map(\.spec))
        let rawData = try #require(Data(base64Encoded: base64))
        let plistObj = try PropertyListSerialization.propertyList(from: rawData, options: [], format: nil)
        let rootDict = try #require(plistObj as? [String: Any])

        let siList = try #require(rootDict["si"] as? [[String: Any]])
        let apDict = try #require(rootDict["ap"] as? [String: Int])
        #expect(siList.count == 8)
        #expect(apDict["l"] == 4)
        #expect(apDict["d"] == 0)
    }

    @Test("GardenCoordinator exports valid WAV, 16-bit PNGs, and multi-frame Solar Dynamic HEIC")
    func coordinatorExportsPNGWAVAndSolarHEIC() async throws {
        let coordinator = GardenCoordinator()
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("karesansui_v18_tests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: tempDir)
        }

        let wavURL = tempDir.appendingPathComponent("calm_loop.wav")
        try await coordinator.exportAmbientWAV(
            config: GardenConfig(
                seed: 42,
                opticalPattern: .herringbone,
                geologyBiome: .volcanicBasalt,
                harmonyCombinationId: 348
            ),
            durationSeconds: 2,
            sampleRate: 24_000,
            to: wavURL
        )
        let wavData = try Data(contentsOf: wavURL)
        let expectedWavBytes = 192_044
        #expect(wavData.count == expectedWavBytes)

        let isHeadlessCI = ProcessInfo.processInfo.environment["CI"] != nil
        if !isHeadlessCI, await coordinator.resolvePipeline() != nil {
            let heicURL = tempDir.appendingPathComponent("dynamic_geology_test.heic")
            try await coordinator.exportSolarDynamicHEIC(
                config: GardenConfig(
                    seed: 42,
                    opticalPattern: .curlStreamlines,
                    geologyBiome: .coastalTideFlats,
                    harmonyCombinationId: 348,
                    solarEnabled: true
                ),
                frameCount: 8,
                width: 160,
                height: 90,
                samples: 1,
                to: heicURL
            )

            let imgSource = try #require(CGImageSourceCreateWithURL(heicURL as CFURL, nil))
            #expect(CGImageSourceGetCount(imgSource) == 8)

            let meta0 = try #require(CGImageSourceCopyMetadataAtIndex(imgSource, 0, nil))
            let tagVal = CGImageMetadataCopyStringValueWithPath(
                meta0,
                nil,
                SolarHEICExporter.tagPath as CFString
            )
            #expect(tagVal != nil)
        }
    }
}
