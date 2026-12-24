// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "plumb",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "Lint", targets: ["Lint"]),
        .library(name: "LintSwift", targets: ["LintSwift"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "604.0.0"),
        .package(url: "https://github.com/LebJe/TOMLKit.git", from: "0.6.0")
    ],
    targets: [
        .target(name: "Lint", dependencies: [.product(name: "TOMLKit", package: "TOMLKit")]),
        .target(
            name: "LintSwift",
            dependencies: [
                "Lint",
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax")
            ]
        ),
        .target(name: "LintTestSupport", dependencies: ["Lint"], path: "Tests/LintTestSupport"),
        .testTarget(name: "LintTests", dependencies: ["Lint", "LintTestSupport"]),
        .testTarget(name: "LintSwiftTests", dependencies: ["Lint", "LintSwift"])
    ]
)
