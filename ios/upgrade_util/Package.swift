// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "upgrade_util",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "upgrade-util", targets: ["upgrade_util"])
    ],
    dependencies: [],
    targets: [
        .target(
            name: "upgrade_util",
            dependencies: [],
            resources: [
                // Bundle the plugin privacy manifest, matching CocoaPods.
                .process("PrivacyInfo.xcprivacy"),
            ]
        )
    ]
)
