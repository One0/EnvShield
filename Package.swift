// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "EnvShield",
    platforms: [
        .macOS(.v27)
    ],
    products: [
        .library(
            name: "EnvShieldCore",
            targets: ["EnvShieldCore"]
        ),
        .executable(
            name: "envshield",
            targets: ["envshield-cli"]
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
        .testTarget(
            name: "EnvShieldCoreTests",
            dependencies: ["EnvShieldCore"]
        )
    ]
)