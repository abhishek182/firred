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
        ),
        .executable(
            name: "FirredCLI",
            targets: ["FirredCLI"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/ml-explore/mlx-swift-lm", from: "3.32.3"),
        .package(url: "https://github.com/huggingface/swift-transformers", from: "1.3.0")
    ],
    targets: [
        .target(
            name: "FirredCore",
            dependencies: [],
            path: "Sources/FirredCore"
        ),
        .executableTarget(
            name: "FirredApp",
            dependencies: [
                "FirredCore",
                .product(name: "MLXLLM", package: "mlx-swift-lm"),
                .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
                .product(name: "Tokenizers", package: "swift-transformers")
            ],
            path: "Sources/FirredApp",
            exclude: [
                "Resources/Models"
            ]
        ),
        .executableTarget(
            name: "FirredCLI",
            dependencies: ["FirredCore"],
            path: "Sources/FirredCLI"
        ),
        .testTarget(
            name: "FirredCoreTests",
            dependencies: ["FirredCore"],
            path: "Tests/FirredCoreTests"
        )
    ]
)
