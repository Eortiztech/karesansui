import CoreGraphics
import Foundation

/// Filter options for browsing the 420-combination Archival Pigment Harmony catalog by swatch count.
public enum HarmonyColorCountFilter: String, CaseIterable, Identifiable, Sendable, Codable {
    case all
    case two
    case three
    case four

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .all:   return "All"
        case .two:   return "2"
        case .three: return "3"
        case .four:  return "4"
        }
    }

    public var title: String {
        switch self {
        case .all:   return "All (420)"
        case .two:   return "2 Colors"
        case .three: return "3 Colors"
        case .four:  return "4 Colors"
        }
    }

    public var swatchCount: Int? {
        switch self {
        case .all:   return nil
        case .two:   return 2
        case .three: return 3
        case .four:  return 4
        }
    }
}

/// Four resolved linear/sRGB shader slots ordered by proportional pigment luminance hierarchy.
public struct HarmonyShaderSlots: Equatable, Sendable, Codable {
    public var color1: RGBColor /* 65-75% dominant atmospheric base */
    public var color2: RGBColor /* 20-30% secondary refracted wave  */
    public var color3: RGBColor /* 5-10% restrained specular accent */
    public var color4: RGBColor /* ambient shadow & trough tint     */

    public init(color1: RGBColor, color2: RGBColor, color3: RGBColor, color4: RGBColor) {
        self.color1 = color1
        self.color2 = color2
        self.color3 = color3
        self.color4 = color4
    }

    public func interpolated(to target: HarmonyShaderSlots, progress: Float) -> HarmonyShaderSlots {
        HarmonyShaderSlots(
            color1: color1.interpolated(to: target.color1, tFactor: progress),
            color2: color2.interpolated(to: target.color2, tFactor: progress),
            color3: color3.interpolated(to: target.color3, tFactor: progress),
            color4: color4.interpolated(to: target.color4, tFactor: progress)
        )
    }
}

/// A single mineral or botanical pigment swatch with English, traditional Japanese, and hex values.
public struct HarmonySwatch: Equatable, Hashable, Sendable, Codable {
    public let name: String
    public let japaneseName: String
    public let hex: String
    public let color: RGBColor

    public init(name: String, japaneseName: String, hex: String) {
        self.name = name
        self.japaneseName = japaneseName
        self.hex = hex.uppercased()
        self.color = RGBColor(hex: hex)
    }
}

/// A numbered archival pigment harmony (#001-#348 Series I, #349-#420 Series II).
public struct HarmonyCombination: Identifiable, Equatable, Sendable, Codable {
    public let id: Int
    public let series: Int
    public let title: String
    public let swatches: [HarmonySwatch]

    public var codeLabel: String {
        String(format: "#%03d", id)
    }

    public var seriesLabel: String {
        series == 1 ? "Series I" : "Series II"
    }

    public var swatchCount: Int {
        swatches.count
    }

    /// Non-equal proportional pigment distribution weights (72/28, 68/24/8, or 64/22/9/5).
    public var proportionalWeights: [CGFloat] {
        switch swatches.count {
        case 2:  return [0.72, 0.28]
        case 3:  return [0.68, 0.24, 0.08]
        case 4:  return [0.64, 0.22, 0.09, 0.05]
        default: return [1.0]
        }
    }

    /// Maps the combination's swatches into the 4 shader slots by perceptual luminance hierarchy.
    public var shaderSlots: HarmonyShaderSlots {
        let sorted = swatches.sorted { $0.color.perceptualLuminance < $1.color.perceptualLuminance }
        guard sorted.count >= 2 else {
            let fallback = sorted.first?.color ?? RGBColor(hex: "#2B4B52")
            return HarmonyShaderSlots(color1: fallback, color2: fallback, color3: fallback, color4: fallback)
        }
        switch sorted.count {
        case 2:
            let dark = sorted[0].color
            let bright = sorted[1].color
            return HarmonyShaderSlots(
                color1: dark,
                color2: bright,
                color3: bright.interpolated(to: RGBColor(red: 1, green: 1, blue: 1), tFactor: 0.22),
                color4: dark.scaled(by: 0.45)
            )
        case 3:
            let dark = sorted[0].color
            let mid = sorted[1].color
            let bright = sorted[2].color
            return HarmonyShaderSlots(
                color1: dark,
                color2: mid,
                color3: bright,
                color4: dark.scaled(by: 0.42)
            )
        default:
            let deepest = sorted[0].color
            let midDark = sorted[1].color
            let midBright = sorted[2].color
            let brightest = sorted[sorted.count - 1].color
            return HarmonyShaderSlots(
                color1: midDark,
                color2: midBright,
                color3: brightest,
                color4: deepest
            )
        }
    }

    /// Pairs the palette's dominant chromatic warmth with a complementary ambient modal scale.
    public var recommendedTheme: LightingTheme {
        let dom = shaderSlots.color1
        if dom.red > dom.blue + 0.12 {
            return .bambooGold
        }
        if dom.green > dom.red && dom.green >= dom.blue {
            return .kyotoMoss
        }
        if dom.blue > dom.red + 0.08 {
            return .moonlitSlate
        }
        return .morningMist
    }

    public func matchesSearch(_ rawQuery: String) -> Bool {
        let query = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if query.isEmpty { return true }
        let numericClean = query.replacingOccurrences(of: "#", with: "")
        if codeLabel.lowercased().contains(query) || "\(id)" == numericClean {
            return true
        }
        if seriesLabel.lowercased().contains(query) || title.lowercased().contains(query) {
            return true
        }
        return swatches.contains { sw in
            sw.name.lowercased().contains(query)
                || sw.japaneseName.lowercased().contains(query)
                || sw.hex.lowercased().contains(query)
        }
    }
}

private struct RawCatalogSwatch: Decodable {
    let name: String
    let jpName: String
    let hex: String

    enum CodingKeys: String, CodingKey {
        case name = "n"
        case jpName = "j"
        case hex = "h"
    }
}

private struct RawCatalogEntry: Decodable {
    let id: Int
    let series: Int
    let title: String
    let swatches: [RawCatalogSwatch]

    enum CodingKeys: String, CodingKey {
        case id
        case series = "v"
        case title = "t"
        case swatches = "s"
    }
}

/// Complete, zero-dependency 420-combination Archival Pigment Harmony catalog (Series I & Series II).
public enum PigmentHarmonyCatalog {
    public static let allCombinations: [HarmonyCombination] = decodeEmbeddedCatalog()

    public static func combination(id: Int) -> HarmonyCombination {
        if let match = allCombinations.first(where: { $0.id == id }) {
            return match
        }
        return allCombinations.first ?? fallbackCombination
    }

    public static func filtered(
        by countFilter: HarmonyColorCountFilter,
        searchQuery: String = ""
    ) -> [HarmonyCombination] {
        allCombinations.filter { combo in
            if let reqCount = countFilter.swatchCount, combo.swatchCount != reqCount {
                return false
            }
            return combo.matchesSearch(searchQuery)
        }
    }

    public static func randomCombination(
        matching countFilter: HarmonyColorCountFilter,
        excludingId currentId: Int? = nil
    ) -> HarmonyCombination {
        let pool = filtered(by: countFilter)
        let candidates = pool.filter { $0.id != currentId }
        if let picked = (candidates.isEmpty ? pool : candidates).randomElement() {
            return picked
        }
        return combination(id: 214)
    }

    private static func decodeEmbeddedCatalog() -> [HarmonyCombination] {
        let data = Data(PigmentHarmonyEmbeddedData.jsonCatalog.utf8)
        guard let decoded = try? JSONDecoder().decode([RawCatalogEntry].self, from: data),
              !decoded.isEmpty else {
            return [fallbackCombination]
        }
        return decoded.map { raw in
            HarmonyCombination(
                id: raw.id,
                series: raw.series,
                title: raw.title,
                swatches: raw.swatches.map { sw in
                    HarmonySwatch(name: sw.name, japaneseName: sw.jpName, hex: sw.hex)
                }
            )
        }
    }

    private static let fallbackCombination = HarmonyCombination(
        id: 214,
        series: 1,
        title: "Ivory Buff · Sudan Brown · Violet",
        swatches: [
            HarmonySwatch(name: "Ivory Buff", japaneseName: "Shiracha (白茶)", hex: "#EBD3A2"),
            HarmonySwatch(name: "Sudan Brown", japaneseName: "Cha-iro (茶色)", hex: "#A36752"),
            HarmonySwatch(name: "Violet", japaneseName: "Sumire-iro (菫色)", hex: "#4F4086")
        ]
    )
}
