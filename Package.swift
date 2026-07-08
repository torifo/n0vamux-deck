// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "n0vamux",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "n0vamux", targets: ["N0vaMux"])
    ],
    targets: [
        .executableTarget(
            name: "N0vaMux"
        )
    ]
)

