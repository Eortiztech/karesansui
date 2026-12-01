import Foundation

/// Six mathematically crisp, zero-ring optical fluted-glass and interference patterns.
public enum OpticalPattern: UInt32, CaseIterable, Identifiable, Sendable, Codable {
    case linearFlutes = 0
    case crossReeded = 1
    case waveMoire = 2
    case herringbone = 3
    case curlStreamlines = 4
    case macroFresnel = 5

    public var id: UInt32 { rawValue }

    public var title: String {
        switch self {
        case .linearFlutes:    return "Architectural Linear Flutes"
        case .crossReeded:     return "Cross-Reeded Prismatic"
        case .waveMoire:       return "Wave-Interference Moiré"
        case .herringbone:     return "Herringbone / Chevron"
        case .curlStreamlines: return "Organic Streamlines (Curl)"
        case .macroFresnel:    return "Macro Lens Fresnel Bands"
        }
    }

    public var shortTitle: String {
        switch self {
        case .linearFlutes:    return "Linear Flutes"
        case .crossReeded:     return "Cross-Reeded"
        case .waveMoire:       return "Wave Moiré"
        case .herringbone:     return "Herringbone"
        case .curlStreamlines: return "Curl Flow"
        case .macroFresnel:    return "Macro Fresnel"
        }
    }

    public var symbolName: String {
        switch self {
        case .linearFlutes:    return "line.3.horizontal"
        case .crossReeded:     return "grid"
        case .waveMoire:       return "water.waves"
        case .herringbone:     return "chevron.up.chevron.down"
        case .curlStreamlines: return "wind"
        case .macroFresnel:    return "camera.aperture"
        }
    }

    public static func fromSlug(_ slug: String) -> OpticalPattern? {
        switch slug.lowercased() {
        case "linear", "flutes", "mono", "monochrome": return .linearFlutes
        case "cross", "reeded", "prismatic", "dual":   return .crossReeded
        case "moire", "wave":                          return .waveMoire
        case "herringbone", "chevron":                 return .herringbone
        case "curl", "streamlines", "zen":             return .curlStreamlines
        case "fresnel", "macro", "lens":               return .macroFresnel
        default:                                       return nil
        }
    }
}

/// Top-level surface family grouping Modern Original architectural styles & Nature Landscapes.
public enum SurfaceCategory: String, CaseIterable, Identifiable, Sendable, Codable {
    case modernOriginal
    case natureLandscapes

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .modernOriginal:   return "Modern Original"
        case .natureLandscapes: return "Nature Landscapes"
        }
    }
}

/// Curated baseline parameters for each Modern Original or Nature Landscape surface.
public struct BiomeMorphology: Sendable, Equatable {
    public let scale: Float
    public let warp: Float
    public let terracing: Float
    public let erosion: Float
    public let blend: Float
    public let contrast: Float
}

/// Nine surface models: 6 Nature Geological Biomes (0..5) + 3 Modern Original Studio Styles (6..8).
public enum GeologyBiome: UInt32, CaseIterable, Identifiable, Sendable, Codable {
    case volcanicBasalt = 0
    case aeolianDunes = 1
    case karstTerraces = 2
    case glacialFjord = 3
    case sedimentaryStrata = 4
    case coastalTideFlats = 5
    case modernSplitPrism = 6
    case modernMonolith = 7
    case modernMaSanctuary = 8

    public var id: UInt32 { rawValue }

    public var category: SurfaceCategory {
        rawValue >= 6 ? .modernOriginal : .natureLandscapes
    }

    public static var modernCases: [GeologyBiome] {
        [.modernSplitPrism, .modernMonolith, .modernMaSanctuary]
    }

    public static var natureCases: [GeologyBiome] {
        [
            .volcanicBasalt, .aeolianDunes, .karstTerraces,
            .glacialFjord, .sedimentaryStrata, .coastalTideFlats
        ]
    }

    public var title: String {
        switch self {
        case .volcanicBasalt:    return "Volcanic Basalt & Caldera"
        case .aeolianDunes:      return "Aeolian Sand Dunes"
        case .karstTerraces:     return "Karst Limestone Terraces"
        case .glacialFjord:      return "Glacial Fjord & Pack Ice"
        case .sedimentaryStrata: return "Sedimentary Canyon Strata"
        case .coastalTideFlats:  return "Coastal Tide Flats (Ma)"
        case .modernSplitPrism:  return "Modern Split Prism"
        case .modernMonolith:    return "Modern Monolith Glass"
        case .modernMaSanctuary: return "Modern Ma Sanctuary"
        }
    }

    public var shortTitle: String {
        switch self {
        case .volcanicBasalt:    return "Volcanic Basalt"
        case .aeolianDunes:      return "Aeolian Dunes"
        case .karstTerraces:     return "Karst Terraces"
        case .glacialFjord:      return "Glacial Fjord"
        case .sedimentaryStrata: return "Canyon Strata"
        case .coastalTideFlats:  return "Tide Flats"
        case .modernSplitPrism:  return "Split Prism"
        case .modernMonolith:    return "Monolith Glass"
        case .modernMaSanctuary: return "Ma Sanctuary"
        }
    }

    public var symbolName: String {
        switch self {
        case .volcanicBasalt:    return "mountain.2.fill"
        case .aeolianDunes:      return "wind.snow"
        case .karstTerraces:     return "square.3.layers.3d.down.right"
        case .glacialFjord:      return "snowflake"
        case .sedimentaryStrata: return "align.horizontal.left.fill"
        case .coastalTideFlats:  return "water.waves.and.arrow.down"
        case .modernSplitPrism:  return "rectangle.split.2x1.fill"
        case .modernMonolith:    return "rectangle.portrait.split.2x1"
        case .modernMaSanctuary: return "water.waves"
        }
    }

    public var defaultMorphology: BiomeMorphology {
        switch self {
        case .volcanicBasalt:
            return BiomeMorphology(scale: 1.25, warp: 0.95, terracing: 0.48, erosion: 0.28, blend: 0.82, contrast: 1.32)
        case .aeolianDunes:
            return BiomeMorphology(scale: 1.05, warp: 0.68, terracing: 0.06, erosion: 0.78, blend: 0.76, contrast: 1.18)
        case .karstTerraces:
            return BiomeMorphology(scale: 1.15, warp: 0.82, terracing: 0.84, erosion: 0.56, blend: 0.80, contrast: 1.22)
        case .glacialFjord:
            return BiomeMorphology(scale: 1.35, warp: 0.52, terracing: 0.30, erosion: 0.42, blend: 0.85, contrast: 1.36)
        case .sedimentaryStrata:
            return BiomeMorphology(scale: 1.10, warp: 1.15, terracing: 0.42, erosion: 0.52, blend: 0.78, contrast: 1.24)
        case .coastalTideFlats:
            return BiomeMorphology(scale: 0.88, warp: 0.74, terracing: 0.18, erosion: 0.84, blend: 0.74, contrast: 1.14)
        case .modernSplitPrism:
            return BiomeMorphology(scale: 1.00, warp: 0.18, terracing: 0.25, erosion: 0.60, blend: 0.72, contrast: 1.20)
        case .modernMonolith:
            return BiomeMorphology(scale: 0.92, warp: 0.12, terracing: 0.10, erosion: 0.80, blend: 0.65, contrast: 1.15)
        case .modernMaSanctuary:
            return BiomeMorphology(scale: 0.95, warp: 0.38, terracing: 0.00, erosion: 0.85, blend: 0.84, contrast: 1.26)
        }
    }

    public static func fromSlug(_ slug: String) -> GeologyBiome? {
        switch slug.lowercased() {
        case "volcanic", "basalt", "caldera":     return .volcanicBasalt
        case "dunes", "aeolian", "sand":          return .aeolianDunes
        case "karst", "terraces", "limestone":    return .karstTerraces
        case "glacial", "fjord", "ice":           return .glacialFjord
        case "strata", "canyon", "sediment":      return .sedimentaryStrata
        case "tide", "coastal":                   return .coastalTideFlats
        case "modern", "prism", "split", "dual":  return .modernSplitPrism
        case "monolith", "mono", "studio":        return .modernMonolith
        case "sanctuary", "ma", "zen", "original": return .modernMaSanctuary
        default:                                  return nil
        }
    }
}
