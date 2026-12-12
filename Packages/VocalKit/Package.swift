// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "VocalKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "VocalCore", targets: ["VocalCore"]),
        .library(name: "VocalAudio", targets: ["VocalAudio"]),
        .library(name: "VocalEngines", targets: ["VocalEngines"]),
        .library(name: "VocalSystem", targets: ["VocalSystem"]),
        .library(name: "TapeUI", targets: ["TapeUI"]),
        .library(name: "VocalAppCore", targets: ["VocalAppCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/FluidInference/FluidAudio", exact: "0.18.3", traits: []),
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", exact: "1.19.7"),
    ],
    targets: [
        .target(name: "VocalCore"),
        .target(name: "VocalAudio", dependencies: ["VocalCore"]),
        .target(name: "VocalSystem", dependencies: ["VocalCore"]),
        .target(
            name: "VocalEngines",
            dependencies: [
                "VocalCore",
                .product(name: "FluidAudio", package: "FluidAudio"),
            ]
        ),
        .target(name: "TapeUI", dependencies: ["VocalCore"], resources: [.process("Resources")]),
        .target(name: "VocalAppCore", dependencies: ["VocalCore"]),
        .executableTarget(name: "vocal-rec-check", dependencies: ["VocalAudio", "VocalCore"]),
        .target(
            name: "TestFixtures",
            path: "Tests/TestFixtures",
            resources: [
                .copy("Resources/sample.wav"), .copy("Resources/features.json"), .copy("Resources/long-dictation.txt"),
            ]
        ),
        .testTarget(name: "VocalCoreTests", dependencies: ["VocalCore", "TestFixtures"]),
        .testTarget(name: "VocalAudioTests", dependencies: ["VocalAudio", "TestFixtures"]),
        .testTarget(name: "VocalEnginesTests", dependencies: ["VocalEngines", "VocalCore", "TestFixtures"]),
        .testTarget(
            name: "TapeUITests",
            dependencies: [
                "TapeUI", "VocalCore", "TestFixtures",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
            ],
            exclude: ["__Snapshots__"]
        ),
        .testTarget(name: "VocalSystemTests", dependencies: ["VocalSystem", "VocalCore"]),
        .testTarget(name: "VocalAppCoreTests", dependencies: ["VocalAppCore", "VocalCore", "TestFixtures"]),
    ],
    swiftLanguageModes: [.v6]
)
