// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LavorattoAtelie",
    defaultLocalization: "pt-BR",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "LavorattoCore",
            targets: ["LavorattoCore"]
        ),
        .executable(
            name: "LavorattoAtelie",
            targets: ["LavorattoAtelie"]
        )
    ],
    targets: [
        .target(
            name: "LavorattoCore",
            path: "Sources/LavorattoCore"
        ),
        .executableTarget(
            name: "LavorattoAtelie",
            dependencies: ["LavorattoCore"],
            path: "Sources/LavorattoAtelie",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "LavorattoCoreTests",
            dependencies: ["LavorattoCore"],
            path: "Tests/LavorattoCoreTests"
        )
    ]
)
