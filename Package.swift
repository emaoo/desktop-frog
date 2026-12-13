// swift-tools-version:6.1
import PackageDescription

let package = Package(
    name: "Frog",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "FrogBrain"),
        .target(name: "FrogArt"),
        .target(name: "FrogBody", dependencies: ["FrogArt", "FrogBrain"]),
        .target(name: "FrogApp", dependencies: ["FrogArt", "FrogBody", "FrogBrain"]),
        .executableTarget(name: "Frog", dependencies: ["FrogApp"]),
        .testTarget(name: "FrogAppTests", dependencies: ["FrogApp", "FrogBody", "FrogArt", "FrogBrain"]),
        .testTarget(name: "FrogBrainTests", dependencies: ["FrogBrain"]),
        .testTarget(name: "FrogArtTests", dependencies: ["FrogArt"]),
        .testTarget(name: "FrogBodyTests", dependencies: ["FrogBody", "FrogArt", "FrogBrain"]),
    ]
)
