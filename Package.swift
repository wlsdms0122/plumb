// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "plumb",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "Lint", targets: ["Lint"]),
        .library(name: "LintSwift", targets: ["LintSwift"]),
        .library(name: "LintMarkdown", targets: ["LintMarkdown"]),
        .library(name: "LintHistory", targets: ["LintHistory"]),
        .library(name: "JSilverStyle", targets: ["JSilverStyle"]),
        .library(name: "LintPlugin", targets: ["LintPlugin"]),
        .library(name: "LintCommandLine", targets: ["LintCommandLine"]),
        .executable(name: "plumb", targets: ["plumb"]),
        .executable(name: "plumb-jsilver", targets: ["plumb-jsilver"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "604.0.0"),
        .package(url: "https://github.com/LebJe/TOMLKit.git", from: "0.6.0")
    ],
    targets: [
        .target(name: "LintProcess"),
        .target(name: "Lint", dependencies: ["LintProcess", .product(name: "TOMLKit", package: "TOMLKit")]),
        .target(
            name: "LintSwift",
            dependencies: [
                "Lint",
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax")
            ]
        ),
        .target(name: "LintMarkdown", dependencies: ["Lint"]),
        .target(name: "LintHistory", dependencies: ["Lint", "LintProcess"]),
        .target(
            name: "JSilverStyle",
            dependencies: [
                "Lint",
                "LintSwift",
                "LintMarkdown",
                "LintHistory",
                .product(name: "SwiftSyntax", package: "swift-syntax")
            ]
        ),
        .target(name: "LintPlugin", dependencies: ["Lint", "LintProcess"]),
        .target(name: "LintCommandLine", dependencies: ["Lint", "LintPlugin"]),
        .executableTarget(name: "plumb", dependencies: ["Lint", "LintCommandLine"]),
        .executableTarget(name: "plumb-jsilver", dependencies: ["JSilverStyle", "Lint", "LintPlugin"]),
        .target(name: "LintTestSupport", dependencies: ["Lint"], path: "Tests/LintTestSupport"),
        .executableTarget(
            name: "ToyPlugin",
            dependencies: ["Lint", "LintPlugin", "LintTestSupport"],
            path: "Tests/ToyPlugin"
        ),
        .testTarget(name: "LintProcessTests", dependencies: ["LintProcess"]),
        .testTarget(name: "LintTests", dependencies: ["Lint", "LintTestSupport"]),
        .testTarget(
            name: "LintSwiftTests",
            dependencies: ["Lint", "LintSwift", .product(name: "SwiftSyntax", package: "swift-syntax")]
        ),
        .testTarget(name: "LintMarkdownTests", dependencies: ["Lint", "LintMarkdown"]),
        .testTarget(name: "LintHistoryTests", dependencies: ["Lint", "LintHistory", "LintTestSupport"]),
        .testTarget(
            name: "JSilverStyleTests",
            dependencies: ["Lint", "LintHistory", "LintSwift", "JSilverStyle", "LintTestSupport"]
        ),
        .testTarget(name: "LintPluginTests", dependencies: ["Lint", "LintPlugin", "LintTestSupport", "ToyPlugin"]),
        .testTarget(
            name: "LintCommandLineTests",
            dependencies: ["Lint", "LintCommandLine", "LintTestSupport", "ToyPlugin"]
        ),
        .testTarget(
            name: "PlumbTests",
            dependencies: ["JSilverStyle", "Lint", "LintProcess", "LintTestSupport", "plumb", "plumb-jsilver"]
        )
    ]
)
