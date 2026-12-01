// swift-tools-version: 5.9
// Swift Package Manager support for the esptouch_smartconfig_qs plugin.
// CocoaPods support is kept in parallel via esptouch_smartconfig_qs.podspec.

import PackageDescription

let package = Package(
    name: "esptouch_smartconfig_qs",
    platforms: [
        .iOS("12.0"),
    ],
    products: [
        .library(name: "esptouch-smartconfig-qs", targets: ["esptouch_smartconfig_qs"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "esptouch_smartconfig_qs",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            cSettings: [
                .headerSearchPath("include/esptouch_smartconfig_qs")
            ]
        ),
    ]
)
