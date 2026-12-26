//
//  ReturnSpacing.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct ReturnSpacing: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "return-spacing",
        sentence: "The `return` that ends the body of a function has a blank line before it.",
        reason: "What comes back is what the body is for. The blank line sets it apart from how it is worked out.",
        limitation: "The body of a closure, and a `return` anywhere but at the end of a body, are not looked at.",
        severity: .error,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "func size() -> Int {\n    load()\n    // In points.\n    return 1\n}"],
                findings: [Location("Sources/App/Page/Page.swift", line: 4)],
                fixed: [
                    "Sources/App/Page/Page.swift":
                        "func size() -> Int {\n    load()\n    \n    // In points.\n    return 1\n}"
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func size() -> Int {
                            load()
                            /* In
                               points. */
                            // swiftlint:disable:next all
                            return 1
                          }
                          func name() -> String {
                            load()
                            return "\\(size())"
                          }
                          var width: Int {
                            #if DEBUG
                            load()
                            return 1
                            #else
                            return 2
                            #endif
                          }
                          func side() -> Int {
                            load() /* and then
                            */ ; return 1
                          }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 7),
                    Location("Sources/App/Page/Page.swift", line: 11)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func size() -> Int {
                            load()
                        \("    ")
                            /* In
                               points. */
                            // swiftlint:disable:next all
                            return 1
                          }
                          func name() -> String {
                            load()
                        \("    ")
                            return "\\(size())"
                          }
                          var width: Int {
                            #if DEBUG
                            load()
                            return 1
                            #else
                            return 2
                            #endif
                          }
                          func side() -> Int {
                            load() /* and then
                            */ ; return 1
                          }
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    func area(of page: Page) -> Int {
                        guard page.isOpen else {
                            page.log()
                            return 0
                        }

                        // In points.
                        return page.width * page.height
                    }
                    var width: Int {
                        // In points.
                        return 1
                    }
                    """
            ])
        ]
    )
    
    static let standard: ReturnSpacing? = ReturnSpacing()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.nodes(CodeBlockItemListSyntax.self).filter(isBody).compactMap { statements in
            guard
                statements.count > 1,
                let node = statements.last?.item.as(ReturnStmtSyntax.self),
                file.startsLine(node)
            else { return nil }
            
            let gap = Gap(before: node.returnKeyword, in: file)
            guard !hasBlankLine(gap) else { return nil }
            
            return Finding(
                file.location(of: node),
                "it follows what is above without a break; put a blank line before it",
                fix: fix(of: node, gap: gap, in: file)
            )
        }
    }
    
    // MARK: - Private
    private func isBody(_ statements: CodeBlockItemListSyntax) -> Bool {
        let bodied: [SyntaxKind] = [.functionDecl, .initializerDecl, .accessorDecl]
        guard let block = statements.parent?.as(CodeBlockSyntax.self) else {
            return statements.parent?.is(AccessorBlockSyntax.self) == true
        }
        
        return block.parent.map { bodied.contains($0.kind) } ?? false
    }
    
    /// Whether a line between the first and the last of `gap` is white space alone.
    private func hasBlankLine(_ gap: Gap) -> Bool {
        gap.text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .dropFirst()
            .dropLast()
            .contains { $0.allSatisfy(\.isWhitespace) }
    }
    
    /// A blank line where the statement before ends, so that a comment on the `return` stays with it.
    private func fix(of node: ReturnStmtSyntax, gap: Gap, in file: SwiftFile) -> Fix? {
        guard let end = gap.text.firstIndex(where: \.isNewline) else { return nil }
        
        let start = gap.range.lowerBound + gap.text[...end].utf8.count
        let indentation = file.text(in: file.indentationRange(ofLine: file.line(of: node)))
        
        return Fix([TextEdit(path: file.path, range: start ..< start, replacement: indentation + file.lineEnding)])
    }
}
