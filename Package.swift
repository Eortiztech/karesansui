// swift-tools-version: 6.0
import Foundation
import PackageDescription

let packageRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
let sharedShaderIncludePath = "\(packageRoot)/Sources/ComputeMetal/include"

let strictSwiftSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .unsafeFlags(["-Xcc", "-I\(sharedShaderIncludePath)"])
]

let package = Package(
    name: "Karesansui",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "CoreC", targets: ["CoreC"]),
        .library(name: "ComputeMetal", targets: ["ComputeMetal"]),
        .library(name: "AppEngine", targets: ["AppEngine"]),
        .library(name: "AppUI", targets: ["AppUI"]),
        .executable(name: "Karesansui", targets: ["KaresansuiApp"]),
        .executable(name: "karesansui-cli", targets: ["KaresansuiCLI"])
    ],
    targets: [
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
            dependencies: [
                "CoreC",
                "ComputeMetal"
            ],
            path: "Sources/AppEngine",
            swiftSettings: strictSwiftSettings,
            linkerSettings: [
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
    ],
    cLanguageStandard: .c17
)
