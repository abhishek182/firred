// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Firred",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "FirredCore",
            targets: ["FirredCore"]
        ),
        .executable(
            name: "FirredApp",
            targets: ["FirredApp"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "FirredCore",
            dependencies: [],
            path: "Sources/FirredCore"
        ),
        .executableTarget(
            name: "FirredApp",
            dependencies: ["FirredCore"],
            path: "Sources/FirredApp"
        ),
        .testTarget(
            name: "FirredCoreTests",
            dependencies: ["FirredCore"],
            path: "Tests/FirredCoreTests"
        )
    ]
)
