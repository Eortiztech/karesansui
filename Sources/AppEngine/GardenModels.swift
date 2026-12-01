import AppKit
import CoreC
import Foundation
import ShaderTypes
import SwiftUI

/// Sendable sRGB color triplet with hex decoding, luminance, and smooth linear interpolation.
public struct RGBColor: Equatable, Hashable, Sendable, Codable {
    public var red: Float
    public var green: Float
    public var blue: Float

    public init(red: Float, green: Float, blue: Float) {
        self.red = min(max(red, 0.0), 1.0)
        self.green = min(max(green, 0.0), 1.0)
        self.blue = min(max(blue, 0.0), 1.0)
    }

    public init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgbVal: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgbVal)
        if cleaned.count == 6 {
            let rComp = Float((rgbVal >> 16) & 0xFF) / 255.0
            let gComp = Float((rgbVal >> 8) & 0xFF) / 255.0
            let bComp = Float(rgbVal & 0xFF) / 255.0
            self.init(red: rComp, green: gComp, blue: bComp)
        } else {
            self.init(red: 0.25, green: 0.32, blue: 0.36)
        }
    }

    public var swiftUIColor: Color {
        Color(.sRGB, red: Double(red), green: Double(green), blue: Double(blue), opacity: 1.0)
    }

    public var perceptualLuminance: Float {
        0.2126 * red + 0.7152 * green + 0.0722 * blue
    }

    public func scaled(by factor: Float) -> RGBColor {
        RGBColor(red: red * factor, green: green * factor, blue: blue * factor)
    }

    public func interpolated(to target: RGBColor, tFactor: Float) -> RGBColor {
        let clamped = min(max(tFactor, 0.0), 1.0)
        return RGBColor(
            red: red + (target.red - red) * clamped,
            green: green + (target.green - green) * clamped,
            blue: blue + (target.blue - blue) * clamped
        )
    }

    public init(swiftUIColor: Color) {
        let nsCol = NSColor(swiftUIColor).usingColorSpace(.sRGB) ?? NSColor.white
        self.red = Float(nsCol.redComponent)
        self.green = Float(nsCol.greenComponent)
        self.blue = Float(nsCol.blueComponent)
    }
}

/// Curated modal scales for asynchronous tape-loop ambient synthesis.
public enum LightingTheme: UInt32, CaseIterable, Identifiable, Sendable, Codable {
    case kyotoMoss = 0    /* Db / Ab Mixolydian */
    case moonlitSlate = 1 /* F Lydian Suspended */
    case bambooGold = 2   /* Hirajōshi Pentatonic */
    case morningMist = 3  /* Dorian Nocturne */

    public var id: UInt32 { rawValue }

    public var title: String {
        switch self {
        case .kyotoMoss:    return "Mixolydian Drift"
        case .moonlitSlate: return "Lydian Suspended"
        case .bambooGold:   return "Hirajōshi Pentatonic"
        case .morningMist:  return "Dorian Nocturne"
        }
    }

    public var shortTitle: String {
        switch self {
        case .kyotoMoss:    return "Mixolydian"
        case .moonlitSlate: return "Lydian"
        case .bambooGold:   return "Hirajōshi"
        case .morningMist:  return "Dorian"
        }
    }

    public static func fromSlug(_ slug: String) -> LightingTheme? {
        switch slug.lowercased() {
        case "mixolydian", "drift", "moss", "kyotomoss", "kyoto": return .kyotoMoss
        case "lydian", "slate", "moonlitslate":                   return .moonlitSlate
        case "hirajoshi", "gold", "bamboogold", "bamboo":         return .bambooGold
        case "dorian", "nocturne", "kumoi", "mist", "morningmist": return .morningMist
        default:                                                  return nil
        }
    }
}

/// Generic high-DPI display & mobile lock-screen resolution presets.
public enum WallpaperPreset: String, CaseIterable, Identifiable, Sendable {
    case desktop5K
    case laptop16x10
    case mobilePortrait
    case reference6K

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .desktop5K:      return "Desktop 5K"
        case .laptop16x10:    return "Laptop 16:10"
        case .mobilePortrait: return "Mobile Portrait"
        case .reference6K:    return "Reference 6K"
        }
    }

    public var aspectLabel: String {
        switch self {
        case .desktop5K:      return "5120×2880"
        case .laptop16x10:    return "2560×1600"
        case .mobilePortrait: return "1206×2622"
        case .reference6K:    return "6016×3384"
        }
    }

    public var shortcutLabel: String {
        switch self {
        case .desktop5K:      return "⌘1"
        case .laptop16x10:    return "⌘2"
        case .mobilePortrait: return "⌘3"
        case .reference6K:    return "⌘4"
        }
    }

    public var symbolName: String {
        switch self {
        case .desktop5K, .reference6K: return "display"
        case .laptop16x10:             return "laptopcomputer"
        case .mobilePortrait:          return "rectangle.portrait"
        }
    }

    public var fileSlug: String {
        switch self {
        case .desktop5K:      return "desktop_5k_5120x2880"
        case .laptop16x10:    return "laptop_2560x1600"
        case .mobilePortrait: return "mobile_1206x2622"
        case .reference6K:    return "reference_6k_6016x3384"
        }
    }

    public var dimensions: (width: Int, height: Int) {
        switch self {
        case .desktop5K:      return (5_120, 2_880)
        case .laptop16x10:    return (2_560, 1_600)
        case .mobilePortrait: return (1_206, 2_622)
        case .reference6K:    return (6_016, 3_384)
        }
    }

    public var aspectRatio: CGFloat {
        let dims = dimensions
        return CGFloat(dims.width) / CGFloat(dims.height)
    }

    public static let matchedThreeScreenSet: [WallpaperPreset] = [
        .desktop5K,
        .laptop16x10,
        .mobilePortrait
    ]
}

/// Complete deterministic Optical Pattern, Geological Landscape, Pigment Harmony, & Solar scene spec.
public struct GardenConfig: Equatable, Sendable, Codable {
    public var seed: UInt64
    public var geologySeed: UInt64
    public var opticalPattern: OpticalPattern
    public var geologyBiome: GeologyBiome
    public var harmonyCombinationId: Int
    public var activeColorCount: Int
    public var colorSlots: HarmonyShaderSlots
    public var rakeDensity: Float
    public var fluteDepth: Float
    public var refractionStrength: Float
    public var specularIntensity: Float
    public var rotationDegrees: Float
    public var patternBlend: Float
    public var terrainScale: Float
    public var domainWarp: Float
    public var strataTerracing: Float
    public var erosionSmoothness: Float
    public var fluteTerrainBlend: Float
    public var strataAngleDegrees: Float
    public var elevationContrast: Float
    public var theme: LightingTheme
    public var solarEnabled: Bool
    public var solarHour: Float
    public var solarWarmth: Float
    public var latitudePreset: SolarLatitudePreset
    public var customLatitude: Float

    public init(
        seed: UInt64 = 0x2026_1129,
        geologySeed: UInt64 = 0x2026_7788,
        opticalPattern: OpticalPattern = .curlStreamlines,
        geologyBiome: GeologyBiome = .coastalTideFlats,
        harmonyCombinationId: Int = 348,
        activeColorCount: Int? = nil,
        colorSlots: HarmonyShaderSlots? = nil,
        rakeDensity: Float = 1.0,
        fluteDepth: Float = 1.0,
        refractionStrength: Float = 1.0,
        specularIntensity: Float = 0.95,
        rotationDegrees: Float = 0.0,
        patternBlend: Float = 0.35,
        terrainScale: Float? = nil,
        domainWarp: Float? = nil,
        strataTerracing: Float? = nil,
        erosionSmoothness: Float? = nil,
        fluteTerrainBlend: Float? = nil,
        strataAngleDegrees: Float = -18.0,
        elevationContrast: Float? = nil,
        theme: LightingTheme? = nil,
        solarEnabled: Bool = false,
        solarHour: Float = 7.25,
        solarWarmth: Float = 0.65,
        latitudePreset: SolarLatitudePreset = .dallas,
        customLatitude: Float = 32.78
    ) {
        let combo = PigmentHarmonyCatalog.combination(id: harmonyCombinationId)
        let morph = geologyBiome.defaultMorphology
        self.seed = seed
        self.geologySeed = geologySeed
        self.opticalPattern = opticalPattern
        self.geologyBiome = geologyBiome
        self.harmonyCombinationId = combo.id
        self.activeColorCount = min(max(activeColorCount ?? combo.swatchCount, 1), 4)
        self.colorSlots = colorSlots ?? combo.shaderSlots
        self.rakeDensity = min(max(rakeDensity, 0.35), 2.2)
        self.fluteDepth = min(max(fluteDepth, 0.35), 2.0)
        self.refractionStrength = min(max(refractionStrength, 0.0), 2.2)
        self.specularIntensity = min(max(specularIntensity, 0.0), 2.2)
        self.rotationDegrees = min(max(rotationDegrees, -180.0), 180.0)
        self.patternBlend = min(max(patternBlend, 0.0), 1.0)
        self.terrainScale = min(max(terrainScale ?? morph.scale, 0.35), 2.50)
        self.domainWarp = min(max(domainWarp ?? morph.warp, 0.0), 2.0)
        self.strataTerracing = min(max(strataTerracing ?? morph.terracing, 0.0), 1.0)
        self.erosionSmoothness = min(max(erosionSmoothness ?? morph.erosion, 0.0), 1.0)
        self.fluteTerrainBlend = min(max(fluteTerrainBlend ?? morph.blend, 0.0), 1.0)
        self.strataAngleDegrees = min(max(strataAngleDegrees, -180.0), 180.0)
        self.elevationContrast = min(max(elevationContrast ?? morph.contrast, 0.40), 1.80)
        self.theme = theme ?? combo.recommendedTheme
        self.solarEnabled = solarEnabled
        self.solarHour = min(max(solarHour, 0.0), 23.99)
        self.solarWarmth = min(max(solarWarmth, 0.0), 1.0)
        self.latitudePreset = latitudePreset
        self.customLatitude = min(max(customLatitude, -65.0), 65.0)
    }

    public mutating func applyBiomeDefaults(_ biome: GeologyBiome) {
        self.geologyBiome = biome
        let morph = biome.defaultMorphology
        self.terrainScale = morph.scale
        self.domainWarp = morph.warp
        self.strataTerracing = morph.terracing
        self.erosionSmoothness = morph.erosion
        self.fluteTerrainBlend = morph.blend
        self.elevationContrast = morph.contrast
    }

    public mutating func randomizeLandscapeOnly() {
        let biomes = GeologyBiome.allCases
        let nextBiome = biomes.filter { $0 != geologyBiome }.randomElement() ?? .volcanicBasalt
        self.geologyBiome = nextBiome
        self.geologySeed = UInt64.random(in: 1...0xFFFF_FFFF_FFFF)
        let base = nextBiome.defaultMorphology
        self.terrainScale = min(max(base.scale * Float.random(in: 0.78...1.32), 0.45), 2.25)
        self.domainWarp = min(max(base.warp + Float.random(in: -0.25...0.38), 0.15), 1.85)
        self.strataTerracing = min(max(base.terracing + Float.random(in: -0.18...0.22), 0.0), 0.95)
        self.erosionSmoothness = min(max(base.erosion + Float.random(in: -0.18...0.18), 0.08), 0.95)
        self.strataAngleDegrees = Float.random(in: -165.0...165.0)
        self.elevationContrast = min(max(base.contrast + Float.random(in: -0.18...0.22), 0.72), 1.68)
    }

    public var currentSolarAngles: (altitude: Float, azimuth: Float) {
        let lat = latitudePreset.resolvedLatitude(customDegrees: customLatitude)
        return SolarCalculator.computeAngles(latitude: lat, hour: solarHour)
    }

    public func makeUniforms(
        width: Float,
        height: Float,
        samples: UInt32,
        notePulse: Float = 0.0
    ) -> KSSceneUniforms {
        let angles = currentSolarAngles
        var cConfig = ks_garden_config_t(
            seed: seed,
            geology_seed: geologySeed,
            optical_pattern: opticalPattern.rawValue,
            geology_biome: geologyBiome.rawValue,
            active_color_count: UInt32(min(max(activeColorCount, 1), 4)),
            flute_density: rakeDensity,
            flute_depth: fluteDepth,
            refraction_strength: refractionStrength,
            specular_intensity: specularIntensity,
            rotation_degrees: rotationDegrees,
            pattern_blend: patternBlend,
            terrain_scale: terrainScale,
            domain_warp: domainWarp,
            strata_terracing: strataTerracing,
            erosion_smoothness: erosionSmoothness,
            flute_terrain_blend: fluteTerrainBlend,
            strata_angle_degrees: strataAngleDegrees,
            elevation_contrast: elevationContrast,
            color1_r: colorSlots.color1.red,
            color1_g: colorSlots.color1.green,
            color1_b: colorSlots.color1.blue,
            color2_r: colorSlots.color2.red,
            color2_g: colorSlots.color2.green,
            color2_b: colorSlots.color2.blue,
            color3_r: colorSlots.color3.red,
            color3_g: colorSlots.color3.green,
            color3_b: colorSlots.color3.blue,
            color4_r: colorSlots.color4.red,
            color4_g: colorSlots.color4.green,
            color4_b: colorSlots.color4.blue,
            theme_id: theme.rawValue,
            samples: samples,
            solar_enabled: solarEnabled ? 1 : 0,
            solar_altitude: angles.altitude,
            solar_azimuth: angles.azimuth,
            solar_warmth: solarWarmth,
            note_pulse: min(max(notePulse, 0.0), 1.0)
        )
        var uniforms = KSSceneUniforms()
        ks_generate_scene(&cConfig, width, height, &uniforms)
        return uniforms
    }
}
