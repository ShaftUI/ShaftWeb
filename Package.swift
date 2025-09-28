// swift-tools-version: 5.10
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "ShaftWeb",

    platforms: [
        .macOS(.v14)
    ],

    products: [
        // The Web backend and renderer for Shaft
        .library(
            name: "ShaftWeb",
            targets: ["ShaftWeb"]
        ),

        // Web demo application
        .executable(
            name: "WebDemo",
            targets: ["WebDemo"]
        ),
    ],

    dependencies: [
        .package(
            url: "https://github.com/ShaftUI/Shaft",
            revision: "42b227b4903ce3fc78049d449210f7c0ce90a8cc"
                // path: "../Shaft"
        ),
        .package(
            url: "https://github.com/swiftwasm/JavaScriptKit",
            from: "0.36.0"
        ),
    ],

    targets: [
        .target(
            name: "ShaftWeb",
            dependencies: [
                "Shaft",
                .product(name: "JavaScriptKit", package: "JavaScriptKit"),
            ],
        ),

        .executableTarget(
            name: "WebDemo",
            dependencies: [
                "Shaft",
                "ShaftWeb",
                // .product(name: "JavaScriptEventLoop", package: "JavaScriptKit"),
            ]
        ),

        .testTarget(
            name: "ShaftWebTests",
            dependencies: ["ShaftWeb"]
        ),
    ]
)
