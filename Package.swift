// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Tare",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "TareCore", targets: ["TareCore"]),
        .executable(name: "TareApp", targets: ["TareApp"]),
        .executable(name: "tare", targets: ["TareCLI"])
    ],
    targets: [
        .target(
            name: "TareCore",
            path: "Sources/TareCore"
        ),
        .executableTarget(
            name: "TareApp",
            dependencies: ["TareCore"],
            path: "Sources/TareApp"
        ),
        .executableTarget(
            name: "TareCLI",
            dependencies: ["TareCore"],
            path: "Sources/TareCLI"
        ),
        .testTarget(
            name: "TareCoreTests",
            dependencies: ["TareCore"],
            path: "Tests/TareCoreTests"
        )
    ]
)
