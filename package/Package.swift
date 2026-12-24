// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "plumb",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "Lint", targets: ["Lint"])
    ],
    dependencies: [
        .package(url: "https://github.com/LebJe/TOMLKit.git", from: "0.6.0")
    ],
    targets: [
        .target(name: "Lint", dependencies: [.product(name: "TOMLKit", package: "TOMLKit")]),
        .target(name: "LintTestSupport", dependencies: ["Lint"], path: "Tests/LintTestSupport"),
        .testTarget(name: "LintTests", dependencies: ["Lint", "LintTestSupport"])
    ]
)
