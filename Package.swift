// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LavorattoFragrances",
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
            name: "LavorattoFragrances",
            targets: ["LavorattoFragrances"]
        )
    ],
    targets: [
        .target(
            name: "LavorattoCore",
            path: "Sources/LavorattoCore"
        ),
        .executableTarget(
            name: "LavorattoFragrances",
            dependencies: ["LavorattoCore"],
            path: "Sources/LavorattoFragrances",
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
