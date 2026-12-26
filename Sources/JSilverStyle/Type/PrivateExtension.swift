//
//  PrivateExtension.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct PrivateExtension: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "private-extension",
        sentence: "What one file alone needs of a type from elsewhere is not a private extension of that type.",
        reason: """
            Only the type in the file needs it, so it is part of how that type does its work, and it belongs among the \
            private methods there.
            """,
        limitation: """
            One with what works only as a member of the type is passed by: an operator, an `@Entry` or an \
            `appendInterpolation`. So is one in a script or in a file with no type to put it in.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            let title: String
                        }

                        private extension String {
                            var isBlank: Bool { allSatisfy(\\.isWhitespace) }
                        }
                        """,
                    "Sources/App/Page/Page+Digest.swift": "extension Page {}\n\nfileprivate extension Int {}"
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page+Digest.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        // MARK: - Private
                        private func isBlank(_ title: String) -> Bool { title.allSatisfy(\\.isWhitespace) }
                    }

                    private extension Regex {
                        static func ~= (pattern: Regex, text: String) -> Bool { false }
                    }

                    private extension EnvironmentValues {
                        @Entry var pageWidth = 0
                    }

                    private extension String.StringInterpolation {
                        mutating func appendInterpolation(page: Page) {}
                    }
                    """,
                "Sources/App/Page/Page+Digest.swift": "extension Page {}\n\nprivate extension Page {}",
                "Sources/App/main.swift": "private extension Int {}\n\nprint(1)"
            ])
        ]
    )
    
    static let standard: PrivateExtension? = PrivateExtension()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in outline: SwiftOutline) -> [Finding] {
        let owners = outline.types.map(\.name) + outline.extensions.filter { !$0.isPrivate }.map(\.typeName)
        guard !outline.isScript, let owner = owners.first else { return [] }
        
        return outline.extensions
            .filter { written in
                written.isPrivate && !isOfTypeAlone(written)
                    && !owners.contains { written.typeName == $0 || written.typeName.hasPrefix("\($0).") }
            }
            .map { written in
                Finding(
                    written.location,
                    """
                    only this file uses what `\(written.typeName)` is given here; make it a private method of \
                    `\(owner)` that takes the `\(written.typeName)`
                    """
                )
            }
    }
    
    // MARK: - Private
    /// Whether something in `written` works only where it is a member of the type.
    private func isOfTypeAlone(_ written: SwiftExtension) -> Bool {
        written.declaration.memberBlock.members.contains { member in
            if let function = member.decl.as(FunctionDeclSyntax.self) {
                return function.name.identifier == nil || function.name.text == "appendInterpolation"
            }
            
            return member.decl.as(VariableDeclSyntax.self)?.attributes.attribute(named: "Entry") != nil
        }
    }
}
