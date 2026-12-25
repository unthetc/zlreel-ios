// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "ZLVideoReel",
    defaultLocalization: "en",
    platforms: [.iOS(.v14)],
    products: [
        .library(name: "ZLVideoReel", targets: ["ZLVideoReel"]),
    ],
    targets: [
        .target(
            name: "ZLVideoReel",
            path: "Sources/ZLVideoReel",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "ZLVideoReelTests",
            dependencies: ["ZLVideoReel"],
            path: "Tests/ZLVideoReelTests"
        ),
    ]
)
