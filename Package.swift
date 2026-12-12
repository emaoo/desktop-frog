// swift-tools-version:6.1
import PackageDescription

let package = Package(
    name: "Frog",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "FrogApp"),
        .executableTarget(name: "Frog", dependencies: ["FrogApp"]),
        .testTarget(name: "FrogAppTests", dependencies: ["FrogApp"]),
    ]
)
