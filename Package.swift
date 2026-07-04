// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "HalftimeAlert",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "HalftimeAlertKit", targets: ["HalftimeAlertKit"]),
        .executable(name: "HalftimeAlertMac", targets: ["HalftimeAlertMac"]),
        .executable(name: "HalftimeAlertKitTestRunner", targets: ["HalftimeAlertKitTestRunner"])
    ],
    targets: [
        .target(name: "HalftimeAlertKit"),
        .executableTarget(
            name: "HalftimeAlertMac",
            dependencies: ["HalftimeAlertKit"]
        ),
        .executableTarget(
            name: "HalftimeAlertKitTestRunner",
            dependencies: ["HalftimeAlertKit"]
        )
    ]
)
