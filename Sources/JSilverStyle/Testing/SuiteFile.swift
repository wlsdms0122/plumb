//
//  SuiteFile.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct SuiteFile: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "suite-file",
        sentence: "No function, variable or extension that helps a suite stands beside it at the top of its file.",
        reason: """
            Inside the suite a helper is seen to be of that suite alone, and its name is free for another. One that \
            other suites use has a file of its own in `Support`.
            """,
        limitation: """
            An extension that adds a conformance, or a tag, cannot be inside a type and is passed by, and so is one of \
            a suite. A private extension is found as that, and a type beside a suite as the second one of its file.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        import Testing

                        private let empty = Page()

                        struct PageTests {
                            @Test("A page opens")
                            func opens() {}
                        }

                        extension Page {
                            static let empty = Page()
                        }

                        func page() -> Page { Page() }
                        """
                ],
                findings: [
                    Location("Tests/AppTests/Page/PageTests.swift", line: 3),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 10),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 14)
                ]
            ),
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        import Testing

                        struct PageTests {
                            private struct Reader {}

                            private static let empty = Page()

                            @Test("A page opens")
                            func opens() {}
                        }

                        extension Page: @retroactive CustomTestStringConvertible {
                            public var testDescription: String { title }
                        }

                        extension Tag {
                            @Tag static var page: Self
                        }

                        private struct Line {}

                        private extension Page {
                            static let empty = Page()
                        }
                        """,
                    "Tests/AppTests/Page/LeafTests.swift": """
                        import XCTest

                        final class LeafTests: XCTestCase {
                            func testOpens() {}
                        }
                        """,
                    "Tests/AppTests/Support/PageFixture.swift": "struct PageFixture {}"
                ],
                configuration: "source_roots = [\"Tests/*\"]"
            )
        ]
    )
    
    static let standard: SuiteFile? = SuiteFile()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in tests: SwiftTestFile) -> [Finding] {
        guard tests.hasTests else { return [] }
        
        return tests.helpers.compactMap { helper in
            name(of: helper).map { name in
                Finding(
                    tests.file.location(of: helper),
                    "\(name) stands beside a suite; put it in the suite, or in `Support` where other suites use it"
                )
            }
        }
    }
    
    // MARK: - Private
    /// What to call `declaration`, or none where it is no helper that a suite could hold.
    private func name(of declaration: DeclSyntax) -> String? {
        if let variable = declaration.as(VariableDeclSyntax.self) {
            return variable.bindings.first.map { "`\($0.pattern.trimmedDescription)`" }
        }
        guard let group = declaration.asProtocol((any DeclGroupSyntax).self) else {
            return declaration.asProtocol((any NamedDeclSyntax).self).map { "`\($0.name.text)`" }
        }
        guard
            let group = group.as(ExtensionDeclSyntax.self), group.inheritanceClause == nil, !group.modifiers.isPrivate
        else { return nil }
        
        let type = group.extendedType.name ?? group.extendedType.trimmedDescription
        
        return type == "Tag" || type.hasSuffix("Tests") ? nil : "the extension of `\(type)`"
    }
}
