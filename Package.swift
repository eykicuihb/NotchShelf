// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "NotchShelf",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "NotchShelf", targets: ["NotchShelf"]),
        .executable(name: "NotchShelfCoreChecks", targets: ["NotchShelfCoreChecks"]),
        .library(name: "NotchShelfCore", targets: ["NotchShelfCore"])
    ],
    targets: [
        .target(name: "NotchShelfCore"),
        .executableTarget(
            name: "NotchShelf",
            dependencies: ["NotchShelfCore"]
        ),
        .executableTarget(
            name: "NotchShelfCoreChecks",
            dependencies: ["NotchShelfCore"]
        )
    ]
)
