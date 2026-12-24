//
//  TrailingClosure.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct TrailingClosure: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "trailing-closure",
        sentence: """
            The one closure of a call is behind the parentheses where it is the last argument and has no label, or one \
            of `by`, `where` and `while`.
            """,
        reason: "Behind them it reads as the body of the call, and no `})` is left to match.",
        limitation: """
            Without its label a closure can come to mean another parameter, or the call another function. No file \
            shows that by itself, so this is a warning, and one whose label tells what it is for, such as `onClose`, \
            is passed over. So is one where Swift takes none behind a call, as in the condition of an `if`.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        let open = pages.filter({ $0.isOpen })
                        let sorted = pages.sorted(by: { $0.place < $1.place })
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 2)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    let open = pages.filter { $0.isOpen }
                    let book = Book(open: { 1 }, close: { 2 })
                    let leaf = Leaf(onTurn: { print($0) })
                    let page = pages.first(where: { $0.isOpen }, in: book)
                    if pages.contains(where: { $0.isOpen }) {}
                    for page in pages.filter({ $0.isOpen }) where page.isLast {}
                    """
            ])
        ]
    )
    
    static let standard: TrailingClosure? = TrailingClosure()
    
    /// The labels that only join a closure to the name of the call, which says what it is for.
    private static let joiningLabels = ["by", "where", "while"]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.nodes(FunctionCallExprSyntax.self).compactMap { call in
            guard
                call.trailingClosure == nil,
                let closure = call.arguments.last,
                closure.expression.is(ClosureExprSyntax.self),
                closure.label.map({ Self.joiningLabels.contains($0.text) }) ?? true,
                !call.arguments.dropLast().contains(where: { $0.expression.is(ClosureExprSyntax.self) }),
                !isBeforeBody(call)
            else { return nil }
            
            return Finding(
                file.location(of: closure),
                "the call has one closure and it is the last argument; put it behind the parentheses"
            )
        }
    }
    
    // MARK: - Private
    /// Whether a brace after `call` would open a body: it is in the head of a statement, and in no brackets there.
    private func isBeforeBody(_ call: FunctionCallExprSyntax) -> Bool {
        for node in sequence(first: Syntax(call), next: \.parent).dropFirst() {
            switch node.kind {
            case .labeledExpr, .arrayElement, .dictionaryElement, .codeBlockItem, .memberBlockItem:
                return false
                
            case .conditionElement, .whereClause, .forStmt, .switchExpr, .repeatStmt, .catchItem, .switchCaseItem:
                return true
                
            default:
                continue
            }
        }
        
        return false
    }
}
