//
//  DeprecatedDeclaration.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct DeprecatedDeclaration: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "deprecated-declaration",
        sentence: "Nothing is kept under `deprecated` or `renamed` for those who still use it.",
        reason: """
            The old form costs more for as long as it stays than it costs its users once to follow. Only the newest is \
            kept, though it breaks them.
            """,
        limitation: """
            A repository may have promised to keep the old form, so this is a warning. One kept without saying so in \
            `@available` is not found.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        @available(*, deprecated, message: "Use turn.")
                        func flip() {}

                        @available(*, unavailable, renamed: "Page")
                        typealias Sheet = Page
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 4)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    @available(macOS 15, *)
                    func turn() {}

                    @available(*, unavailable, message: "deprecated")
                    func fold() {}

                    @available(macOS, introduced: 14, obsoleted: 15)
                    func turnOnSonoma() {}
                    """
            ])
        ]
    )
    
    static let standard: DeprecatedDeclaration? = DeprecatedDeclaration()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.tree.tokens(viewMode: .sourceAccurate)
            .filter { $0.tokenKind == .atSign }
            .compactMap { $0.parent?.as(AttributeSyntax.self) }
            .filter(keepsOldForm)
            .map { attribute in
                Finding(file.location(of: attribute), "an old form is kept here; take it out and move its users on")
            }
    }
    
    // MARK: - Private
    private func keepsOldForm(_ attribute: AttributeSyntax) -> Bool {
        guard case let .availability(arguments) = attribute.arguments else { return false }
        
        return arguments.contains { argument in
            switch argument.argument {
            case let .token(token): token.text == "deprecated"
            case let .availabilityLabeledArgument(labeled): ["deprecated", "renamed"].contains(labeled.label.text)
            case .availabilityVersionRestriction: false
            }
        }
    }
}
