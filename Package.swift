// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "PinyinSwift",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .tvOS(.v17),
        .watchOS(.v10),
        .visionOS(.v1),
    ],
    products: [
        .library(name: "PinyinSwift", targets: ["PinyinSwift"])
    ],
    targets: [
        .target(
            name: "PinyinSwift",
            resources: [
                // The core and standard tiers and the script tables, copied
                // from the pinned pinyinjs release by scripts/fetch-data.sh.
                .copy("Resources/data")
            ]
        ),
        .testTarget(
            name: "PinyinSwiftTests",
            dependencies: ["PinyinSwift"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
