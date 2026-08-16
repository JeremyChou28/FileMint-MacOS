// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "FileMint",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "FileMintCore",
            targets: ["FileMintCore"]
        ),
        .executable(
            name: "FileMintValidator",
            targets: ["FileMintValidator"]
        )
    ],
    targets: [
        .target(
            name: "FileMintCore",
            path: "Sources/FileMintCore"
        ),
        .executableTarget(
            name: "FileMintValidator",
            dependencies: ["FileMintCore"],
            path: "Tools/FileMintValidator"
        ),
        .testTarget(
            name: "FileMintCoreTests",
            dependencies: ["FileMintCore"],
            path: "Tests/FileMintCoreTests"
        )
    ]
)
