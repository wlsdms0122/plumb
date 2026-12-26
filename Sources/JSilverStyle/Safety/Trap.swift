//
//  Trap.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct Trap: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "trap",
        sentence: "No code ends the process with `fatalError`, `precondition` or one of their kind.",
        reason: """
            The process belongs to whoever runs the code, not to the code. What comes from outside is refused by an \
            error, and what cannot be is for the type to rule out, or for `assert`, which a release leaves out.
            """,
        limitation: """
            An index out of range and an overflow end the process too, and are not seen. A function of the repository \
            that has the name of one of these is taken for it.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        func open(_ index: Int) {
                            precondition(index >= 0)
                            guard index < 3 else { Swift.fatalError("no page") }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 3)
                ]
            ),
            Example(
                [
                    "Sources/App/Page/PageView.swift": """
                        final class PageView: NSView {
                            required init?(coder: NSCoder) {
                                fatalError("init(coder:) has not been implemented")
                            }
                        }

                        final class LeafView: NSView {
                            required init?(coder: NSCoder) { nil }
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/PageView.swift", line: 3)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    func open(_ index: Int) throws {
                        guard index < 3 else { throw PageError.missing(index) }

                        assert(index >= 0, "a precondition(index >= 0) would stay in a release")
                        report.fatalError(index)
                    }
                    """
            ])
        ]
    )
    
    static let standard: Trap? = Trap()
    
    /// Those that a release keeps.
    private static let functions: Set<String> = [
        "fatalError",
        "precondition",
        "preconditionFailure",
        "dispatchPrecondition"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.tree.tokens(viewMode: .sourceAccurate)
            .filter { Self.functions.contains($0.text) && isCalled($0) }
            .map { name in
                Finding(
                    file.location(of: name),
                    """
                    `\(name.text)` ends the process; throw, or return nil from an initializer that can, and use \
                    `assert` for what cannot be
                    """
                )
            }
    }
    
    // MARK: - Private
    /// Whether `name` is that of the function a call calls, alone or with the module before it.
    private func isCalled(_ name: TokenSyntax) -> Bool {
        guard let reference = name.parent?.as(DeclReferenceExprSyntax.self) else { return false }
        
        var called = Syntax(reference)
        if let member = reference.parent?.as(MemberAccessExprSyntax.self), member.declName == reference {
            guard ["Swift", "Dispatch"].contains(member.base?.trimmedDescription) else { return false }
            
            called = Syntax(member)
        }
        
        return called.parent?.as(FunctionCallExprSyntax.self)?.calledExpression.id == called.id
    }
}
