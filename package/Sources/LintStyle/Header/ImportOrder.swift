//
//  ImportOrder.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct ImportOrder: Rule {
    /// Where a module comes from, in the order they are imported.
    private enum Origin: Int {
        case foundation
        case platform
        case repository
        /// Another package, or a module of the platform that is not among those known here.
        case unknown
    }
    
    // MARK: - Property
    static let description = RuleDescription(
        name: "import-order",
        sentence: "`Foundation` is imported first, then the modules of Apple, then those of the repository.",
        reason: "The imports go from what every file can stand on to what is this repository's own.",
        limitation: """
            The modules of the repository are told by the names of its source roots and by `@testable`. One that is \
            neither of these nor a common one of Apple is only held to come after `Foundation`, so that the modules of \
            other packages come last is not looked at. Nor is an import inside `#if`, or the order within one kind.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "import AppCore\nimport SwiftUI\nimport Yams\nimport Foundation",
                    "Sources/AppCore/Leaf/Leaf.swift": "struct Leaf {}",
                    "Tests/AppTests/Page/PageTests.swift": "@testable import App\nimport Testing"
                ],
                configuration: "source_roots = [\"Sources/*\", \"Tests/*\"]",
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 2)
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        import struct Foundation.URL
                        import SwiftUI
                        import Combine
                        import AppCore
                        import Yams
                        #if DEBUG
                        import OSLog
                        #endif
                        """,
                    "Sources/App/Page/Side.swift": "import Yams\nimport SwiftUI\nimport AppCore",
                    "Sources/AppCore/Leaf/Leaf.swift": "struct Leaf {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: ImportOrder? = ImportOrder()
    
    /// The common modules that come with the platforms of Apple. One left out makes the rule silent and not wrong.
    private static let platform: Set<String> = [
        "Accelerate", "Accessibility", "ActivityKit", "AppIntents", "AppKit", "ApplicationServices", "AVFoundation",
        "AVKit", "BackgroundTasks", "CFNetwork", "Charts", "CloudKit", "Combine", "Compression", "Contacts",
        "CoreAudio", "CoreBluetooth", "CoreData", "CoreFoundation", "CoreGraphics", "CoreHaptics", "CoreImage",
        "CoreLocation", "CoreMedia", "CoreML", "CoreMotion", "CoreServices", "CoreSpotlight", "CoreText", "CoreVideo",
        "CryptoKit", "Darwin", "Dispatch", "EventKit", "ImageIO", "IOKit", "JavaScriptCore", "LocalAuthentication",
        "MachO", "MapKit", "MediaPlayer", "MessageUI", "Metal", "MetalKit", "NaturalLanguage", "Network", "ObjectiveC",
        "Observation", "os", "OSLog", "PDFKit", "Photos", "PhotosUI", "QuartzCore", "QuickLook", "RealityKit",
        "SafariServices", "SceneKit", "Security", "ServiceManagement", "SpriteKit", "StoreKit", "SwiftData", "SwiftUI",
        "Synchronization", "SystemConfiguration", "Testing", "UIKit", "UniformTypeIdentifiers", "UserNotifications",
        "Vision", "WebKit", "WidgetKit", "XCTest", "XPC"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let imports = file.tree.statements.compactMap { statement in
            statement.item.as(ImportDeclSyntax.self).flatMap { declaration in
                declaration.path.first.map { (declaration: declaration, module: $0.name.text) }
            }
        }
        let origins = imports.map { origin(of: $0.module, importedBy: $0.declaration, in: file) }
        
        return imports.indices.compactMap { index in
            guard
                let late = imports.indices.prefix(index).first(where: { isAfter(origins[$0], origins[index]) })
            else { return nil }
            
            let module = imports[index].module
            
            return Finding(
                file.location(of: imports[index].declaration),
                """
                `\(module)` is imported after `\(imports[late].module)`; put it above, `Foundation` before the \
                modules of Apple and those before the repository's own
                """
            )
        }
    }
    
    // MARK: - Private
    /// Whether what is of `origin` belongs below what is of `other`. Of one that is unknown only `Foundation` is known
    /// to be above it.
    private func isAfter(_ origin: Origin, _ other: Origin) -> Bool {
        guard origin != .unknown, other != .unknown else { return origin == .unknown && other == .foundation }
        
        return origin.rawValue > other.rawValue
    }
    
    private func origin(of module: String, importedBy declaration: ImportDeclSyntax, in file: SwiftFile) -> Origin {
        switch module {
        case "Foundation": .foundation
        case _ where declaration.attributes.attribute(named: "testable") != nil: .repository
        case _ where file.units.contains(module): .repository
        case _ where Self.platform.contains(module): .platform
        default: .unknown
        }
    }
}
