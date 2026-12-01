// swift-tools-version: 6.0
import Foundation
import PackageDescription

let packageRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
let sharedShaderIncludePath = "\(packageRoot)/Sources/ComputeMetal/include"

/* Optional Drop-In Precompiled Audio Binary Slot (`Frameworks/ExternalSynthPlayer.xcframework`):
 * When present on disk, SwiftPM links the symbol-stripped binary automatically and defines
 * `HAS_EXTERNAL_SYNTH_XCFRAMEWORK`; otherwise `AppEngine` uses the built-in MIT 7-loop tape & pad engine.
 */
let externalXCFrameworkRelPath = "Frameworks/ExternalSynthPlayer.xcframework"
let hasExternalXCFramework = FileManager.default.fileExists(
    atPath: "\(packageRoot)/\(externalXCFrameworkRelPath)/Info.plist"
)

var strictSwiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .unsafeFlags(["-Xcc", "-I\(sharedShaderIncludePath)"])
]
if hasExternalXCFramework {
    strictSwiftSettings.append(.define("HAS_EXTERNAL_SYNTH_XCFRAMEWORK"))
}

var appEngineDependencies: [Target.Dependency] = [
    "CoreC",
    "ComputeMetal"
]
if hasExternalXCFramework {
    appEngineDependencies.append("ExternalSynthPlayer")
}

var packageTargets: [Target] = [
    .target(
        name: "CoreC",
        path: "Sources/CoreC",
        publicHeadersPath: "include",
        cSettings: [
            .unsafeFlags([
                "-std=c17",
                "-I\(sharedShaderIncludePath)"
            ])
        ]
    ),
    .target(
        name: "ComputeMetal",
        path: "Sources/ComputeMetal",
        sources: [
            "EmbeddedShaderSource.swift",
            "MetalPipeline.swift",
            "SolarHEICExporter.swift"
        ],
        resources: [
            .copy("kernels.metal"),
            .copy("include")
        ],
        swiftSettings: strictSwiftSettings,
        linkerSettings: [
            .linkedFramework("AVFoundation"),
            .linkedFramework("Metal"),
            .linkedFramework("CoreGraphics"),
            .linkedFramework("ImageIO")
        ]
    ),
    .target(
        name: "AppEngine",
        dependencies: appEngineDependencies,
        path: "Sources/AppEngine",
        swiftSettings: strictSwiftSettings,
        linkerSettings: [
            .linkedFramework("AVFoundation"),
            .linkedFramework("AppKit")
        ]
    ),
    .target(
        name: "AppUI",
        dependencies: [
            "AppEngine",
            "ComputeMetal"
        ],
        path: "Sources/AppUI",
        swiftSettings: strictSwiftSettings,
        linkerSettings: [
            .linkedFramework("AppKit"),
            .linkedFramework("MetalKit"),
            .linkedFramework("SwiftUI")
        ]
    ),
    .executableTarget(
        name: "KaresansuiApp",
        dependencies: [
            "AppUI",
            "AppEngine"
        ],
        path: "Sources/KaresansuiApp",
        resources: [
            .process("Resources/Assets.xcassets")
        ],
        swiftSettings: strictSwiftSettings
    ),
    .executableTarget(
        name: "KaresansuiCLI",
        dependencies: [
            "AppEngine"
        ],
        path: "Sources/KaresansuiCLI",
        swiftSettings: strictSwiftSettings
    ),
    .testTarget(
        name: "CoreCTests",
        dependencies: ["CoreC"],
        path: "Tests/CoreCTests",
        swiftSettings: strictSwiftSettings
    ),
    .testTarget(
        name: "EngineTests",
        dependencies: [
            "AppEngine",
            "AppUI",
            "ComputeMetal",
            "CoreC"
        ],
        path: "Tests/EngineTests",
        swiftSettings: strictSwiftSettings
    )
]

if hasExternalXCFramework {
    packageTargets.append(
        .binaryTarget(
            name: "ExternalSynthPlayer",
            path: externalXCFrameworkRelPath
        )
    )
}

let package = Package(
    name: "Karesansui",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "CoreC", targets: ["CoreC"]),
        .library(name: "ComputeMetal", targets: ["ComputeMetal"]),
        .library(name: "AppEngine", targets: ["AppEngine"]),
        .library(name: "AppUI", targets: ["AppUI"]),
        .executable(name: "Karesansui", targets: ["KaresansuiApp"]),
        .executable(name: "karesansui-cli", targets: ["KaresansuiCLI"])
    ],
    targets: packageTargets,
    cLanguageStandard: .c17
)
