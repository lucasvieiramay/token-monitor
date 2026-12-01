// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TokenMonitor",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "UsageCore"),
        .executableTarget(name: "TokenMonitor", dependencies: ["UsageCore"]),
        .testTarget(name: "UsageCoreTests", dependencies: ["UsageCore"]),
    ]
)
