// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GutSW",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "GutSW",
            targets: ["GutSW"]
        )
    ],
    targets: [
        .target(
            name: "GutSW"
        ),
        .testTarget(
            name: "GutSWTests",
            dependencies: ["GutSW"]
        )
    ]
)
