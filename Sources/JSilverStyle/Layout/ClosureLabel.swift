//
//  ClosureLabel.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct ClosureLabel: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "closure-label",
        sentence: "A call with a closure among its arguments has no closure behind its parentheses.",
        reason: """
            With more than one closure the labels tell which does what. The one behind the parentheses has lost its \
            own, and reads as the body of a call that has two.
            """,
        limitation: "A call with all its closures behind it, the first without a label, is passed over.",
        severity: .error,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "animate(change: { page.turn() }) {\n    page.close()\n}"],
                findings: [Location("Sources/App/Page/Page.swift", line: 1)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    animate(change: { page.turn() }, completion: { page.close() })
                    animate(for: 1) { page.turn() }
                    animate {
                        page.turn()
                    } completion: {
                        page.close()
                    }
                    """
            ])
        ]
    )
    
    static let standard: ClosureLabel? = ClosureLabel()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.nodes(FunctionCallExprSyntax.self).compactMap { call in
            guard
                let closure = call.trailingClosure,
                call.arguments.contains(where: { $0.expression.is(ClosureExprSyntax.self) })
            else { return nil }
            
            return Finding(
                file.location(of: closure),
                "the call has another closure; put this one in the parentheses too, with its label"
            )
        }
    }
    
    // MARK: - Private
}
