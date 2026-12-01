import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import ShaderTypes

/// Descriptor for a single solar trajectory keyframe in a Dynamic Desktop .heic sequence.
public struct SolarKeyframeSpec: Sendable, Equatable {
    public let index: Int
    public let hour: Float
    public let altitude: Double
    public let azimuth: Double
    public let phaseLabel: String

    public init(
        index: Int,
        hour: Float,
        altitude: Double,
        azimuth: Double,
        phaseLabel: String
    ) {
        self.index = index
        self.hour = hour
        self.altitude = altitude
        self.azimuth = azimuth
        self.phaseLabel = phaseLabel
    }
}

/// Errors surfaced during native macOS Solar Dynamic .heic encoding or metadata verification.
public enum SolarHEICError: Error, Sendable, Equatable, CustomStringConvertible {
    case emptyKeyframeList
    case plistSerializationFailed
    case metadataTagCreationFailed
    case destinationCreationFailed(String)
    case finalizeFailed(String)

    public var description: String {
        switch self {
        case .emptyKeyframeList:
            return "Cannot export a Dynamic Solar .heic with zero keyframes."
        case .plistSerializationFailed:
            return "Failed to encode binary PropertyList for apple_desktop:solar metadata."
        case .metadataTagCreationFailed:
            return "Failed to register or attach apple_desktop:solar XMP tag."
        case .destinationCreationFailed(let path):
            return "CGImageDestination creation failed for HEIC container at '\(path)'."
        case .finalizeFailed(let path):
            return "CGImageDestinationFinalize failed while writing Dynamic HEIC '\(path)'."
        }
    }
}

/// Zero-dependency macOS Dynamic Desktop `.heic` encoder embedding Apple's `apple_desktop:solar` XMP tag.
public enum SolarHEICExporter {
    public static let namespaceURI = "http://ns.apple.com/namespace/1.0/"
    public static let namespacePrefix = "apple_desktop"
    public static let tagName = "solar"
    public static let tagPath = "apple_desktop:solar"

    /// Encodes the binary PropertyList (`si` solar index array + `ap` Light/Dark still overrides)
    /// into a Base64 string matching macOS System Settings > Wallpaper specification.
    public static func encodeSolarPropertyListBase64(keyframes: [SolarKeyframeSpec]) throws -> String {
        guard !keyframes.isEmpty else {
            throw SolarHEICError.emptyKeyframeList
        }

        var lightIdx = 0
        var darkIdx = 0
        var maxAlt = -Double.infinity
        var minAlt = Double.infinity

        var siEntries: [[String: Any]] = []
        siEntries.reserveCapacity(keyframes.count)

        for frame in keyframes {
            if frame.altitude > maxAlt {
                maxAlt = frame.altitude
                lightIdx = frame.index
            }
            if frame.altitude < minAlt {
                minAlt = frame.altitude
                darkIdx = frame.index
            }
            siEntries.append([
                "i": frame.index,
                "a": frame.altitude,
                "z": frame.azimuth
            ])
        }

        let solarDictionary: [String: Any] = [
            "si": siEntries,
            "ap": [
                "l": lightIdx,
                "d": darkIdx
            ]
        ]

        let binaryPlist: Data
        do {
            binaryPlist = try PropertyListSerialization.data(
                fromPropertyList: solarDictionary,
                format: .binary,
                options: 0
            )
        } catch {
            throw SolarHEICError.plistSerializationFailed
        }

        return binaryPlist.base64EncodedString()
    }

    /// Creates a `CGImageMetadata` object carrying `apple_desktop:solar` for keyframe 0.
    public static func makeFrameZeroMetadata(keyframes: [SolarKeyframeSpec]) throws -> CGImageMetadata {
        let base64String = try encodeSolarPropertyListBase64(keyframes: keyframes)
        let mutableMeta = CGImageMetadataCreateMutable()

        let registered = CGImageMetadataRegisterNamespaceForPrefix(
            mutableMeta,
            namespaceURI as CFString,
            namespacePrefix as CFString,
            nil
        )
        guard registered,
              let solarTag = CGImageMetadataTagCreate(
                  namespaceURI as CFString,
                  namespacePrefix as CFString,
                  tagName as CFString,
                  .string,
                  base64String as CFTypeRef
              ),
              CGImageMetadataSetTagWithPath(
                  mutableMeta,
                  nil,
                  tagPath as CFString,
                  solarTag
              ) else {
            throw SolarHEICError.metadataTagCreationFailed
        }

        return mutableMeta
    }

    /// Renders each keyframe on the Metal GPU inside an `autoreleasepool` and writes a multi-frame
    /// macOS Solar Dynamic `.heic` wallpaper file.
    public static func exportDynamicHEIC(
        pipeline: MetalPipeline,
        frames: [(spec: SolarKeyframeSpec, uniforms: KSSceneUniforms)],
        to outputURL: URL,
        compressionQuality: Double = 0.94
    ) throws {
        guard !frames.isEmpty else {
            throw SolarHEICError.emptyKeyframeList
        }

        let parentDir = outputURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)

        let metadata = try makeFrameZeroMetadata(keyframes: frames.map(\.spec))
        guard let destination = CGImageDestinationCreateWithURL(
            outputURL as CFURL,
            AVFileType.heic.rawValue as CFString,
            frames.count,
            nil
        ) else {
            throw SolarHEICError.destinationCreationFailed(outputURL.path)
        }

        let props: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: min(max(compressionQuality, 0.5), 1.0)
        ]

        for (offset, entry) in frames.enumerated() {
            try autoreleasepool {
                let cgImage = try pipeline.renderCGImage8ForHEIC(uniforms: entry.uniforms)
                if offset == 0 {
                    CGImageDestinationAddImageAndMetadata(
                        destination,
                        cgImage,
                        metadata,
                        props as CFDictionary
                    )
                } else {
                    CGImageDestinationAddImage(destination, cgImage, props as CFDictionary)
                }
            }
        }

        guard CGImageDestinationFinalize(destination) else {
            throw SolarHEICError.finalizeFailed(outputURL.path)
        }
    }
}
