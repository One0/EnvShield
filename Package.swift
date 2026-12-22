// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "EnvShield",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "EnvShieldCore",
            targets: ["EnvShieldCore"]
        ),
        .executable(
            name: "envshield",
            targets: ["envshield-cli"]
        ),
        .executable(
            name: "EnvShieldApp",
            targets: ["EnvShieldApp"]
        )
    ],
    targets: [
        .target(
            name: "EnvShieldCore",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .executableTarget(
            name: "envshield-cli",
            dependencies: ["EnvShieldCore"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .executableTarget(
            name: "EnvShieldApp",
            dependencies: ["EnvShieldCore"],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency")
            ]
        ),
        .testTarget(
            name: "EnvShieldCoreTests",
            dependencies: ["EnvShieldCore"]
        )
    ]
)
