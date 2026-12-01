import AppEngine
import Foundation

struct CLIOptions: Sendable {
    var seed: UInt64 = 0x2026_1129
    var geologySeed: UInt64?
    var opticalPattern: OpticalPattern = .curlStreamlines
    var geologyBiome: GeologyBiome = .coastalTideFlats
    var harmonyId: Int = 348
    var explicitColors: Int?
    var explicitTheme: LightingTheme?
    var width: Int = 5_120
    var height: Int = 2_880
    var samples: UInt32 = 4
    var density: Float = 1.0
    var depth: Float = 1.0
    var refraction: Float = 1.0
    var specular: Float = 0.95
    var domainWarp: Float?
    var terrainScale: Float?
    var rotationDegrees: Float = 0.0
    var solarEnabled: Bool = false
    var solarHour: Float = 7.25
    var solarWarmth: Float = 0.65
    var latitudePreset: SolarLatitudePreset = .dallas
    var frameCount: Int = 16
    var outputPNGPath: String?
    var outputHEICPath: String?
    var outputMobileSolarDir: String?
    var outputAllThreeFolder: String?
    var outputWAVPath: String?
    var wavDurationSeconds: UInt32 = 30
    var showHelp: Bool = false
}

enum CLIParseError: Error, LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let msg): return msg
        }
    }
}

func printCLIHelp() {
    let usage = """
    karesansui-cli — 6-Pattern Optical, 6-Biome Geology, Pigment Harmony & Tape-Loop CLI

    USAGE:
      karesansui-cli [OPTIONS]

    OPTIONS:
      --pattern <name>        linear | cross | moire | herringbone | curl | fresnel (default: curl)
      --biome <name>          volcanic | dunes | karst | glacial | strata | tide (default: tide)
      --harmony <1..420>      Archival Pigment Harmony Series I (#1-#348) or II (#349-#420) (default: 348)
      --colors <1..4>         Clamp active shader color channels
      --seed <uint64>         Optical & musical seed (default: 539365673)
      --geo-seed <uint64>     Independent geological terrain seed
      --warp <float>          Tectonic domain warp 0.0..2.0
      --scale <float>         Geological terrain scale 0.35..2.50
      --density <float>       Flute frequency multiplier 0.4..2.0 (default: 1.0)
      --refraction <float>    Optical refraction strength 0.0..2.0 (default: 1.0)
      --specular <float>      Specular highlight intensity 0.0..2.0 (default: 0.95)
      --angle <degrees>       Optical flute rotation -180..180 (default: 0)
      --theme <name>          mixolydian | lydian | hirajoshi | dorian
      --solar-hour <0..24>    Enable dynamic solar lighting at specific hour
      --lat <name>            dallas | portland | kyoto | equatorial (default: dallas)
      --frames <8|12|16>      Keyframe count for Solar Dynamic .heic / mobile set (default: 16)
      --preset <name>         desktop5k | laptop | mobile | reference6k
      --width <px>            Custom pixel width
      --height <px>           Custom pixel height
      --samples <1|2|4>       RGSS supersampling quality (default: 4)
      --out <path.png>        Render lossless 16-bit RGB PNG wallpaper
      --heic <path.heic>      Render native macOS Solar Dynamic .heic wallpaper
      --mobile-solar <dir>    Render numbered Mobile Portrait 16-bit PNG solar keyframes
      --all3 <folder>         Render matched Desktop 5K + Laptop 16:10 + Mobile Portrait PNG set
      --wav <path.wav>        Render seamless stereo ambient WAV loop
      --duration <sec>        WAV loop duration in seconds (default: 30)
      -h, --help              Display this help text
    """
    print(usage)
}

private let presetDimensions: [String: (Int, Int)] = [
    "desktop5k": (5_120, 2_880), "5k": (5_120, 2_880), "studio5k": (5_120, 2_880),
    "laptop": (2_560, 1_600), "16x10": (2_560, 1_600), "mba": (2_560, 1_600),
    "mobile": (1_206, 2_622), "portrait": (1_206, 2_622),
    "reference6k": (6_016, 3_384), "6k": (6_016, 3_384)
]

private typealias OptionMutator = @Sendable (String, inout CLIOptions) throws -> Void

private func parseBoundedInt(_ raw: String, range: ClosedRange<Int>, label: String) throws -> Int {
    guard let val = Int(raw), range.contains(val) else {
        throw CLIParseError.message("Invalid \(label) (expected \(range.lowerBound)..\(range.upperBound)).")
    }
    return val
}

private func parseBoundedFloat(_ raw: String, range: ClosedRange<Float>, label: String) throws -> Float {
    guard let val = Float(raw), range.contains(val) else {
        throw CLIParseError.message("Invalid \(label) (expected \(range.lowerBound)..\(range.upperBound)).")
    }
    return val
}

private let optionTable: [String: OptionMutator] = [
    "--seed": { raw, opts in
        guard let parsed = UInt64(raw) else { throw CLIParseError.message("Invalid --seed.") }
        opts.seed = parsed
    },
    "--geo-seed": { raw, opts in
        guard let parsed = UInt64(raw) else { throw CLIParseError.message("Invalid --geo-seed.") }
        opts.geologySeed = parsed
    },
    "--pattern": { raw, opts in
        guard let pat = OpticalPattern.fromSlug(raw) else {
            throw CLIParseError.message("Invalid --pattern '\(raw)'.")
        }
        opts.opticalPattern = pat
    },
    "--biome": { raw, opts in
        guard let biome = GeologyBiome.fromSlug(raw) else {
            throw CLIParseError.message("Invalid --biome '\(raw)'.")
        }
        opts.geologyBiome = biome
    },
    "--harmony": { raw, opts in
        opts.harmonyId = try parseBoundedInt(raw, range: 1...420, label: "--harmony")
    },
    "--palette": { raw, opts in
        opts.harmonyId = try parseBoundedInt(raw, range: 1...420, label: "--palette")
    },
    "--colors": { raw, opts in
        opts.explicitColors = try parseBoundedInt(raw, range: 1...4, label: "--colors")
    },
    "--theme": { raw, opts in
        guard let thm = LightingTheme.fromSlug(raw) else {
            throw CLIParseError.message("Invalid --theme '\(raw)'.")
        }
        opts.explicitTheme = thm
    },
    "--preset": { raw, opts in
        guard let dims = presetDimensions[raw.lowercased()] else {
            throw CLIParseError.message("Unknown --preset '\(raw)'.")
        }
        opts.width = dims.0
        opts.height = dims.1
    },
    "--width": { raw, opts in
        opts.width = try parseBoundedInt(raw, range: 64...16_384, label: "--width")
    },
    "--height": { raw, opts in
        opts.height = try parseBoundedInt(raw, range: 64...16_384, label: "--height")
    },
    "--samples": { raw, opts in
        let parsed = try parseBoundedInt(raw, range: 1...4, label: "--samples")
        guard parsed == 1 || parsed == 2 || parsed == 4 else {
            throw CLIParseError.message("Invalid --samples (expected 1, 2, or 4).")
        }
        opts.samples = UInt32(parsed)
    },
    "--density": { raw, opts in
        opts.density = try parseBoundedFloat(raw, range: 0.35...2.2, label: "--density")
    },
    "--depth": { raw, opts in
        opts.depth = try parseBoundedFloat(raw, range: 0.35...2.0, label: "--depth")
    },
    "--refraction": { raw, opts in
        opts.refraction = try parseBoundedFloat(raw, range: 0.0...2.2, label: "--refraction")
    },
    "--specular": { raw, opts in
        opts.specular = try parseBoundedFloat(raw, range: 0.0...2.2, label: "--specular")
    },
    "--warp": { raw, opts in
        opts.domainWarp = try parseBoundedFloat(raw, range: 0.0...2.0, label: "--warp")
    },
    "--scale": { raw, opts in
        opts.terrainScale = try parseBoundedFloat(raw, range: 0.35...2.50, label: "--scale")
    },
    "--angle": { raw, opts in
        opts.rotationDegrees = try parseBoundedFloat(raw, range: -180.0...180.0, label: "--angle")
    },
    "--solar-hour": { raw, opts in
        opts.solarHour = try parseBoundedFloat(raw, range: 0.0...24.0, label: "--solar-hour")
        opts.solarEnabled = true
    },
    "--warmth": { raw, opts in
        opts.solarWarmth = try parseBoundedFloat(raw, range: 0.0...1.0, label: "--warmth")
    },
    "--lat": { raw, opts in
        guard let loc = SolarLatitudePreset.fromSlug(raw) else {
            throw CLIParseError.message("Invalid --lat '\(raw)'.")
        }
        opts.latitudePreset = loc
        opts.solarEnabled = true
    },
    "--frames": { raw, opts in
        opts.frameCount = try parseBoundedInt(raw, range: 2...32, label: "--frames")
    },
    "--out": { raw, opts in opts.outputPNGPath = raw },
    "--heic": { raw, opts in
        opts.outputHEICPath = raw
        opts.solarEnabled = true
    },
    "--mobile-solar": { raw, opts in
        opts.outputMobileSolarDir = raw
        opts.solarEnabled = true
    },
    "--all3": { raw, opts in opts.outputAllThreeFolder = raw },
    "--wav": { raw, opts in opts.outputWAVPath = raw },
    "--duration": { raw, opts in
        opts.wavDurationSeconds = UInt32(try parseBoundedInt(raw, range: 1...600, label: "--duration"))
    }
]

func parseCLIArguments(_ args: [String]) throws -> CLIOptions {
    var opts = CLIOptions()
    var index = 1

    while index < args.count {
        let flag = args[index]
        if flag == "-h" || flag == "--help" {
            opts.showHelp = true
            return opts
        }
        guard index + 1 < args.count else {
            throw CLIParseError.message("Missing value for '\(flag)'.")
        }
        guard let mutator = optionTable[flag] else {
            throw CLIParseError.message("Unknown argument '\(flag)'.")
        }
        try mutator(args[index + 1], &opts)
        index += 2
    }
    return opts
}

private func executeExports(
    opts: CLIOptions,
    config: GardenConfig,
    coordinator: GardenCoordinator
) async throws {
    if let pngPath = opts.outputPNGPath {
        let pngURL = URL(fileURLWithPath: pngPath)
        try await coordinator.exportWallpaperPNG(
            config: config,
            width: opts.width,
            height: opts.height,
            samples: opts.samples,
            to: pngURL
        )
        print("[Karesansui] Exported 16-bit PNG (\(opts.width)x\(opts.height)) -> \(pngURL.path)")
    }

    if let heicPath = opts.outputHEICPath {
        let heicURL = URL(fileURLWithPath: heicPath)
        try await coordinator.exportSolarDynamicHEIC(
            config: config,
            frameCount: opts.frameCount,
            width: opts.width,
            height: opts.height,
            samples: 2,
            to: heicURL
        )
        print("[Karesansui] Exported \(opts.frameCount)-frame Solar Dynamic HEIC -> \(heicURL.path)")
    }

    if let mobileDir = opts.outputMobileSolarDir {
        let dirURL = URL(fileURLWithPath: mobileDir, isDirectory: true)
        let written = try await coordinator.exportMobileSolarFrameSet(
            config: config,
            frameCount: opts.frameCount,
            samples: 2,
            into: dirURL
        )
        print("[Karesansui] Exported \(written.count) Mobile Solar frames -> \(dirURL.path)")
    }

    if let folderPath = opts.outputAllThreeFolder {
        let folderURL = URL(fileURLWithPath: folderPath, isDirectory: true)
        let written = try await coordinator.exportMatchedThreeScreenSet(config: config, into: folderURL)
        print("[Karesansui] Exported \(written.count)-screen 16-bit set -> \(folderURL.path)")
    }

    if let wavPath = opts.outputWAVPath {
        let wavURL = URL(fileURLWithPath: wavPath)
        try await coordinator.exportAmbientWAV(
            config: config,
            durationSeconds: opts.wavDurationSeconds,
            sampleRate: 48_000,
            to: wavURL
        )
        print("[Karesansui] Exported seamless WAV (\(opts.wavDurationSeconds)s) -> \(wavURL.path)")
    }
}

@main
struct KaresansuiCLI {
    static func main() async {
        do {
            let opts = try parseCLIArguments(CommandLine.arguments)
            if opts.showHelp {
                printCLIHelp()
                return
            }

            let config = GardenConfig(
                seed: opts.seed,
                geologySeed: opts.geologySeed ?? (opts.seed ^ 0x7788_5544),
                opticalPattern: opts.opticalPattern,
                geologyBiome: opts.geologyBiome,
                harmonyCombinationId: opts.harmonyId,
                activeColorCount: opts.explicitColors,
                rakeDensity: opts.density,
                fluteDepth: opts.depth,
                refractionStrength: opts.refraction,
                specularIntensity: opts.specular,
                rotationDegrees: opts.rotationDegrees,
                terrainScale: opts.terrainScale,
                domainWarp: opts.domainWarp,
                theme: opts.explicitTheme,
                solarEnabled: opts.solarEnabled,
                solarHour: opts.solarHour,
                solarWarmth: opts.solarWarmth,
                latitudePreset: opts.latitudePreset
            )

            let coordinator = GardenCoordinator()
            let (_, digest) = await coordinator.buildUniformsAndDigest(
                config: config,
                width: opts.width,
                height: opts.height,
                samples: opts.samples
            )
            let combo = PigmentHarmonyCatalog.combination(id: config.harmonyCombinationId)
            let hexDigest = String(format: "%016llX", digest)
            print(
                "[Karesansui] Harmony=\(combo.codeLabel) Biome=\(config.geologyBiome.shortTitle) "
                    + "Pattern=\(config.opticalPattern.shortTitle) Digest=0x\(hexDigest)"
            )
            try await executeExports(opts: opts, config: config, coordinator: coordinator)
        } catch {
            fputs("[Error] \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}
