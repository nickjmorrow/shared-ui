// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SharedUI",
    platforms: [.macOS(.v15), .iOS(.v18), .watchOS(.v11)],
    products: [
        .library(name: "SharedUI", targets: ["SharedUI"]),
        // Logging without SwiftUI, for an app's Core package or a CLI. SharedUI re-exports it.
        .library(name: "SharedLog", targets: ["SharedLog"]),
    ],
    targets: [
        .target(name: "SharedLog"),
        .target(name: "SharedUI", dependencies: ["SharedLog"], resources: [.copy("Resources/Fonts"), .copy("Resources/Looks")]),
        .testTarget(name: "SharedUITests", dependencies: ["SharedUI"]),
        .testTarget(name: "SharedLogTests", dependencies: ["SharedLog"]),
    ]
)
