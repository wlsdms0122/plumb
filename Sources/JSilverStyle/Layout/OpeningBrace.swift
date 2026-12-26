//
//  OpeningBrace.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct OpeningBrace: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "opening-brace",
        sentence: """
            The brace that opens a body is on the line of what the body belongs to, or on one of its own after \
            conditions or a list of types that take more than one line.
            """,
        reason: """
            A brace alone on a line says nothing that the end of the line before it does not. After conditions on \
            lines of their own it is what keeps them apart from the body.
            """,
        limitation: "A brace on a line of its own after a `where` that begins a line is passed over.",
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page
                        {
                            func open(
                                at place: Int
                            )
                            {
                                guard place > 0 else
                                { return }
                            }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 6),
                    Location("Sources/App/Page/Page.swift", line: 8)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            func open(
                                at place: Int
                            ) {
                                guard place > 0 else { return }
                            }
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page
                        {
                          #if DEBUG
                          func open() // swiftlint:disable:this all
                          {
                          }
                          #endif

                          func close()
                          /* and then */
                          {
                          }

                          func turn()
                          {
                            print("\\(run { load() })")
                          }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 11),
                    Location("Sources/App/Page/Page.swift", line: 15)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          #if DEBUG
                          func open() // swiftlint:disable:this all
                          {
                          }
                          #endif

                          func close()
                          /* and then */
                          {
                          }

                          func turn() {
                            print("\\(run { load() })")
                          }
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page:
                        Hashable,
                        Sendable
                    {
                        func open(_ name: String?) {
                            if
                                let name,
                                !name.isEmpty
                            {
                                load(
                                    { name }
                                )
                            }
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: OpeningBrace? = OpeningBrace()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.tree.tokens(viewMode: .sourceAccurate).compactMap { brace in
            guard brace.tokenKind == .leftBrace, let body = brace.parent, isOfBody(body) else { return nil }
            
            let gap = Gap(before: brace, in: file)
            guard gap.hasLineBreak, !standsAlone(body, in: file) else { return nil }
            
            return Finding(
                file.location(of: brace),
                "the brace opens what the line above begins; put it at the end of that line",
                fix: gap.isBlank ? Fix([TextEdit(path: file.path, range: gap.range, replacement: " ")]) : nil
            )
        }
    }
    
    // MARK: - Private
    /// Whether `node` belongs to what is before it. A closure does where it is behind its call.
    private func isOfBody(_ node: Syntax) -> Bool {
        guard node.is(ClosureExprSyntax.self) else { return true }
        
        return node.parent?.as(FunctionCallExprSyntax.self)?.trailingClosure?.id == node.id
    }
    
    /// Whether what `body` belongs to takes lines of its own before it.
    private func standsAlone(_ body: Syntax, in file: SwiftFile) -> Bool {
        guard let owner = body.parent else { return false }
        
        if let node = owner.as(IfExprSyntax.self) {
            return node.body.id == body.id && spansLines(node.conditions, after: node.ifKeyword, in: file)
        }
        if let node = owner.as(WhileStmtSyntax.self) {
            return spansLines(node.conditions, after: node.whileKeyword, in: file)
        }
        if let node = owner.as(ForStmtSyntax.self) {
            return spansLines(node.sequence, after: node.forKeyword, in: file)
                || node.whereClause.map { spansLines($0, after: node.forKeyword, in: file) } == true
        }
        if let types = owner.asProtocol((any DeclGroupSyntax).self)?.inheritanceClause,
           let previous = types.previousToken(viewMode: .sourceAccurate), spansLines(types, after: previous, in: file) {
            return true
        }
        
        return owner.asProtocol((any WithGenericParametersSyntax).self)?.genericWhereClause.map(file.startsLine) == true
            || owner.as(ExtensionDeclSyntax.self)?.genericWhereClause.map(file.startsLine) == true
    }
    
    private func spansLines(_ node: some SyntaxProtocol, after token: TokenSyntax, in file: SwiftFile) -> Bool {
        file.line(of: token) < file.lastLine(of: node)
    }
}
