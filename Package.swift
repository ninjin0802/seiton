// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Seiton",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "SeitonCore"),
        .executableTarget(
            name: "Seiton",
            dependencies: ["SeitonCore"],
            resources: [.copy("Resources/Icons")]
        ),
        .testTarget(name: "SeitonCoreTests", dependencies: ["SeitonCore"]),
    ]
)
