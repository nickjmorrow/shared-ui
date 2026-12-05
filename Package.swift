// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SharedUI",
    platforms: [.macOS(.v15), .iOS(.v18), .watchOS(.v11)],
    products: [.library(name: "SharedUI", targets: ["SharedUI"])],
    targets: [
        .target(name: "SharedUI", resources: [.copy("Resources/Fonts")]),
        .testTarget(name: "SharedUITests", dependencies: ["SharedUI"]),
    ]
)
