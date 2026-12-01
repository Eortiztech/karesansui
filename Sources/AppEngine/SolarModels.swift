import ComputeMetal
import CoreC
import Foundation
import ShaderTypes

/// Geographical latitude presets governing seasonal solar altitude and east-to-west azimuth curves.
public enum SolarLatitudePreset: String, CaseIterable, Identifiable, Sendable, Codable {
    case dallas
    case portlandME
    case kyoto
    case equatorial
    case custom

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dallas:     return "Dallas, TX (32.8°N)"
        case .portlandME: return "Portland, ME (43.7°N)"
        case .kyoto:      return "Kyoto, Japan (35.0°N)"
        case .equatorial: return "Equatorial (0.0°)"
        case .custom:     return "Custom Latitude"
        }
    }

    public func resolvedLatitude(customDegrees: Float) -> Float {
        switch self {
        case .dallas:     return 32.78
        case .portlandME: return 43.66
        case .kyoto:      return 35.01
        case .equatorial: return 0.0
        case .custom:     return min(max(customDegrees, -65.0), 65.0)
        }
    }

    public static func fromSlug(_ slug: String) -> SolarLatitudePreset? {
        switch slug.lowercased() {
        case "dallas", "tx":           return .dallas
        case "portland", "me":         return .portlandME
        case "kyoto", "jp":            return .kyoto
        case "equatorial", "equator":  return .equatorial
        case "custom":                 return .custom
        default:                       return nil
        }
    }
}

/// Keyframe count choices for 24-hour Dynamic Solar .heic and mobile frame-set exports.
public enum SolarFrameCount: Int, CaseIterable, Identifiable, Sendable, Codable {
    case eight = 8
    case twelve = 12
    case sixteen = 16

    public var id: Int { rawValue }

    public var title: String {
        "\(rawValue) Frames"
    }
}

/// Human-readable phase metadata for a solar altitude and clock hour.
public struct SolarPhaseDescriptor: Sendable, Equatable {
    public let title: String
    public let fileTag: String
    public let symbolName: String

    public init(title: String, fileTag: String, symbolName: String) {
        self.title = title
        self.fileTag = fileTag
        self.symbolName = symbolName
    }
}

/// Pure deterministic solar trajectory helpers bridging CoreC spherical astronomy to UI & exporters.
public enum SolarCalculator {
    public static func computeAngles(latitude: Float, hour: Float) -> (altitude: Float, azimuth: Float) {
        var alt: Float = 0.0
        var azm: Float = 180.0
        ks_compute_solar_angles(latitude, hour, &alt, &azm)
        return (alt, azm)
    }

    public static func formattedClock(hour: Float) -> String {
        var wrapped = hour.truncatingRemainder(dividingBy: 24.0)
        if wrapped < 0 { wrapped += 24.0 }
        let totalMinutes = min(1_439, max(0, Int((wrapped * 60.0).rounded())))
        let hrs = totalMinutes / 60
        let mins = totalMinutes % 60
        return String(format: "%02d:%02d", hrs, mins)
    }

    public static func phaseDescriptor(
        altitude: Float,
        hour: Float
    ) -> SolarPhaseDescriptor {
        let isMorning = hour < 12.0
        if altitude < -12.0 {
            return SolarPhaseDescriptor(title: "Night", fileTag: "Night", symbolName: "moon.stars.fill")
        }
        if altitude < 0.0 {
            return isMorning
                ? SolarPhaseDescriptor(title: "Blue Hour Dawn", fileTag: "DawnTwilight", symbolName: "sunrise.fill")
                : SolarPhaseDescriptor(title: "Dusk / Blue Hour", fileTag: "Dusk", symbolName: "sunset.fill")
        }
        if altitude < 18.0 {
            return isMorning
                ? SolarPhaseDescriptor(title: "Dawn / Golden Hour", fileTag: "Dawn", symbolName: "sunrise.fill")
                : SolarPhaseDescriptor(title: "Golden Hour", fileTag: "GoldenHour", symbolName: "sunset.fill")
        }
        if altitude >= 45.0 {
            return SolarPhaseDescriptor(title: "Solar Noon", fileTag: "SolarNoon", symbolName: "sun.max.fill")
        }
        return isMorning
            ? SolarPhaseDescriptor(title: "Morning Sun", fileTag: "Morning", symbolName: "sun.max.fill")
            : SolarPhaseDescriptor(title: "Afternoon Sun", fileTag: "Afternoon", symbolName: "sun.max.fill")
    }

    public static func buildKeyframeSchedule(
        config: GardenConfig,
        frameCount: Int,
        width: Int,
        height: Int,
        samples: UInt32
    ) -> [(spec: SolarKeyframeSpec, uniforms: KSSceneUniforms)] {
        let clampedCount = max(2, min(frameCount, 32))
        let latitude = config.latitudePreset.resolvedLatitude(customDegrees: config.customLatitude)
        var results: [(spec: SolarKeyframeSpec, uniforms: KSSceneUniforms)] = []
        results.reserveCapacity(clampedCount)

        for idx in 0..<clampedCount {
            let hour = (Float(idx) / Float(clampedCount)) * 24.0
            let angles = computeAngles(latitude: latitude, hour: hour)
            let phase = phaseDescriptor(altitude: angles.altitude, hour: hour)

            var frameCfg = config
            frameCfg.solarEnabled = true
            frameCfg.solarHour = hour

            let uniforms = frameCfg.makeUniforms(
                width: Float(width),
                height: Float(height),
                samples: samples
            )
            let spec = SolarKeyframeSpec(
                index: idx,
                hour: hour,
                altitude: Double(angles.altitude),
                azimuth: Double(angles.azimuth),
                phaseLabel: phase.fileTag
            )
            results.append((spec: spec, uniforms: uniforms))
        }
        return results
    }
}
