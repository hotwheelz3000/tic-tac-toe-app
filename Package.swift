// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TicTacToe",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        // An xtool project should contain exactly one library product,
        // representing the main app.
        .library(
            name: "TicTacToe",
            targets: ["TicTacToe"]
        ),
    ],
    targets: [
        .target(
            name: "TicTacToe",
            resources: [
                .process("Resources"),
            ]
        ),
    ]
)
