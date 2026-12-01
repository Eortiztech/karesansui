import AppKit
import ComputeMetal
import CoreC
import Foundation
import ShaderTypes

/// Errors surfaced by high-level wallpaper assignment or calm audio WAV export.
public enum GardenCoordinatorError: Error, Sendable, CustomStringConvertible {
    case metalUnavailable(String)
    case wavRenderFailed
    case screenUnavailable

    public var description: String {
        switch self {
        case .metalUnavailable(let reason):
            return "Metal export unavailable: \(reason)"
        case .wavRenderFailed:
            return "Failed to synthesize seamless ambient WAV loop."
        case .screenUnavailable:
            return "No active macOS screen available for desktop wallpaper assignment."
        }
    }
}

/// Swift 6 actor isolating GPU exports, batch rendering, WAV loop generation, and scene digests.
public actor GardenCoordinator {
    private var cachedPipeline: MetalPipeline?
    private var didAttemptPipelineInit: Bool = false
    private var pipelineInitError: String?

    public init(sharedPipeline: MetalPipeline? = nil) {
        if let provided = sharedPipeline {
            self.cachedPipeline = provided
            self.didAttemptPipelineInit = true
        }
    }

    public func resolvePipeline() -> MetalPipeline? {
        if didAttemptPipelineInit {
            return cachedPipeline
        }
        didAttemptPipelineInit = true
        do {
            let built = try MetalPipeline()
            self.cachedPipeline = built
            return built
        } catch {
            self.pipelineInitError = "\(error)"
            return nil
        }
    }

    public func buildUniformsAndDigest(
        config: GardenConfig,
        width: Int,
        height: Int,
        samples: UInt32 = 4
    ) -> (uniforms: KSSceneUniforms, digest: UInt64) {
        var uniforms = config.makeUniforms(
            width: Float(width),
            height: Float(height),
            samples: samples
        )
        let digest = ks_hash_scene_uniforms(&uniforms)
        return (uniforms, digest)
    }

    public func exportWallpaperPNG(
        config: GardenConfig,
        width: Int,
        height: Int,
        samples: UInt32 = 4,
        to destinationURL: URL
    ) throws {
        guard let activePipeline = resolvePipeline() else {
            throw GardenCoordinatorError.metalUnavailable(pipelineInitError ?? "Unknown GPU error")
        }
        let uniforms = config.makeUniforms(
            width: Float(width),
            height: Float(height),
            samples: samples
        )
        try activePipeline.exportLossless16BitPNG(uniforms: uniforms, to: destinationURL)
    }

    /// Exports the matched 3-screen set (5120×2880 Desktop 5K, 2560×1600 Laptop 16:10, 1206×2622 Mobile Portrait)
    /// into `directoryURL` as lossless 16-bit PNGs.
    public func exportMatchedThreeScreenSet(
        config: GardenConfig,
        into directoryURL: URL
    ) throws -> [URL] {
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let hexSeed = String(config.seed, radix: 16, uppercase: true)
        var writtenURLs: [URL] = []

        for preset in WallpaperPreset.matchedThreeScreenSet {
            let dims = preset.dimensions
            let biomeSlug = config.geologyBiome.shortTitle.replacingOccurrences(of: " ", with: "")
            let fileURL = directoryURL.appendingPathComponent(
                "Karesansui_\(biomeSlug)_\(preset.fileSlug)_\(hexSeed).png"
            )
            try exportWallpaperPNG(
                config: config,
                width: dims.width,
                height: dims.height,
                samples: 4,
                to: fileURL
            )
            writtenURLs.append(fileURL)
        }
        return writtenURLs
    }

    /// Exports a native macOS Solar Dynamic `.heic` wallpaper embedding the `apple_desktop:solar`
    /// XMP binary PropertyList (`si` solar angles + `ap` Light/Dark mode indices).
    public func exportSolarDynamicHEIC(
        config: GardenConfig,
        frameCount: Int,
        width: Int,
        height: Int,
        samples: UInt32 = 2,
        to destinationURL: URL
    ) throws {
        guard let activePipeline = resolvePipeline() else {
            throw GardenCoordinatorError.metalUnavailable(pipelineInitError ?? "Unknown GPU error")
        }
        let schedule = SolarCalculator.buildKeyframeSchedule(
            config: config,
            frameCount: frameCount,
            width: width,
            height: height,
            samples: samples
        )
        try SolarHEICExporter.exportDynamicHEIC(
            pipeline: activePipeline,
            frames: schedule,
            to: destinationURL
        )
    }

    /// Exports a numbered folder of matched Mobile Portrait (`1206×2622`) 16-bit PNG solar keyframes
    /// (`01_Night.png` ... `16_Night.png`) for time-of-day mobile lock-screen automations.
    public func exportMobileSolarFrameSet(
        config: GardenConfig,
        frameCount: Int,
        samples: UInt32 = 2,
        into directoryURL: URL
    ) throws -> [URL] {
        guard let activePipeline = resolvePipeline() else {
            throw GardenCoordinatorError.metalUnavailable(pipelineInitError ?? "Unknown GPU error")
        }
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let dims = WallpaperPreset.mobilePortrait.dimensions
        let schedule = SolarCalculator.buildKeyframeSchedule(
            config: config,
            frameCount: frameCount,
            width: dims.width,
            height: dims.height,
            samples: samples
        )

        var exported: [URL] = []
        exported.reserveCapacity(schedule.count)
        for entry in schedule {
            let fileName = String(format: "%02d_%@.png", entry.spec.index + 1, entry.spec.phaseLabel)
            let outURL = directoryURL.appendingPathComponent(fileName)
            try activePipeline.exportLossless16BitPNG(uniforms: entry.uniforms, to: outURL)
            exported.append(outURL)
        }
        return exported
    }

    public func applyAsDesktopWallpaper(config: GardenConfig) async throws -> URL {
        let dims = WallpaperPreset.desktop5K.dimensions
        let picturesDir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Pictures", isDirectory: true)
            .appendingPathComponent("Karesansui", isDirectory: true)
        try FileManager.default.createDirectory(at: picturesDir, withIntermediateDirectories: true)

        let hexSeed = String(config.geologySeed, radix: 16, uppercase: true)
        let fileURL = picturesDir.appendingPathComponent(
            "Karesansui_Biome\(config.geologyBiome.rawValue)_\(hexSeed).png"
        )
        try exportWallpaperPNG(
            config: config,
            width: dims.width,
            height: dims.height,
            samples: 4,
            to: fileURL
        )

        try await MainActor.run {
            let screens = NSScreen.screens
            guard !screens.isEmpty else {
                throw GardenCoordinatorError.screenUnavailable
            }
            for screen in screens {
                try NSWorkspace.shared.setDesktopImageURL(fileURL, for: screen, options: [:])
            }
        }
        return fileURL
    }

    public func exportAmbientWAV(
        config: GardenConfig,
        durationSeconds: UInt32 = 45,
        sampleRate: UInt32 = 48_000,
        to destinationURL: URL
    ) throws {
        let byteCount = ks_audio_export_wav_size(sampleRate, durationSeconds)
        guard byteCount > 44 else {
            throw GardenCoordinatorError.wavRenderFailed
        }

        let arenaBytes = Int(KS_AUDIO_ARENA_BYTES)
        let rawArena = UnsafeMutableRawPointer.allocate(byteCount: arenaBytes, alignment: 16)
        rawArena.initializeMemory(as: UInt8.self, repeating: 0, count: arenaBytes)
        defer {
            rawArena.deallocate()
        }
        let typedArena = rawArena.assumingMemoryBound(to: ks_audio_arena_t.self)

        var wavBytes = [UInt8](repeating: 0, count: byteCount)
        let written = wavBytes.withUnsafeMutableBufferPointer { buf -> Int in
            guard let base = buf.baseAddress else {
                return 0
            }
            return ks_audio_render_wav(
                typedArena,
                config.seed,
                config.theme.rawValue,
                sampleRate,
                durationSeconds,
                base,
                buf.count
            )
        }

        guard written == byteCount else {
            throw GardenCoordinatorError.wavRenderFailed
        }

        let parent = destinationURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        try Data(wavBytes).write(to: destinationURL, options: .atomic)
    }
}
