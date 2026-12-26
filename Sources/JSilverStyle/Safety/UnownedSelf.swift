//
//  UnownedSelf.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct UnownedSelf: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "unowned-self",
        sentence: "A closure that does not hold `self` captures it weakly, not `unowned`.",
        reason: """
            `unowned` promises that the closure never outlives the object, and ends the process where it does. With \
            `[weak self]` and `guard let self` there is nothing to promise.
            """,
        limitation: """
            A closure that only the object itself holds cannot outlive it, so this is a warning. One that holds \
            `self` strongly is not looked at.
            """,
        severity: .warning,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "timer.onFire = { [unowned self] in\n    turn()\n}"],
                findings: [Location("Sources/App/Page/Page.swift", line: 1)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    timer.onFire = { [weak self, unowned timer] in
                        guard let self else { return }

                        turn(by: timer)
                    }
                    """
            ])
        ]
    )
    
    static let standard: UnownedSelf? = UnownedSelf()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.tree.tokens(viewMode: .sourceAccurate)
            .filter { $0.tokenKind == .keyword(.unowned) && isOfSelf($0) }
            .map { unowned in
                Finding(
                    file.location(of: unowned),
                    "`self` is captured unowned; capture it weakly and `guard let self else { return }`"
                )
            }
    }
    
    // MARK: - Private
    private func isOfSelf(_ unowned: TokenSyntax) -> Bool {
        unowned.parent?.parent?.as(ClosureCaptureSyntax.self)?
            .tokens(viewMode: .sourceAccurate)
            .contains { $0.tokenKind == .keyword(.self) } ?? false
    }
}
