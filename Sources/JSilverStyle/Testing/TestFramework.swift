//
//  TestFramework.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct TestFramework: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-framework",
        sentence: "Tests are written with swift-testing, not XCTest.",
        reason: "One framework is one way to write and to read a test. One in XCTest is moved when it is next changed.",
        limitation: """
            One that has not been changed since may wait, so this is a warning. A file that drives an application or \
            measures performance is passed by, since only XCTest can.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        import Foundation
                        import XCTest

                        final class PageTests: XCTestCase {}
                        """
                ],
                findings: [Location("Tests/AppTests/Page/PageTests.swift", line: 2)]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": "import Testing\n\n// Not import XCTest.\nstruct PageTests {}",
                "Tests/AppUITests/Page/PageTests.swift": """
                    import XCTest

                    final class PageTests: XCTestCase {
                        func testOpens() {
                            XCUIApplication().launch()
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: TestFramework? = TestFramework()
    
    /// What swift-testing has nothing for.
    private static let own: Set<String> = ["XCUIApplication", "XCUIElement", "XCTMetric", "measure"]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let imports = file.tree.statements.compactMap { $0.item.as(ImportDeclSyntax.self) }
        guard
            let framework = imports.first(where: { $0.path.first?.name.text == "XCTest" }),
            !file.tree.tokens(viewMode: .sourceAccurate).contains(where: { Self.own.contains($0.text) })
        else { return [] }
        
        return [Finding(file.location(of: framework), "it is written with XCTest; move it to swift-testing")]
    }
    
    // MARK: - Private
}
