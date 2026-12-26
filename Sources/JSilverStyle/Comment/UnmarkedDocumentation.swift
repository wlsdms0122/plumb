//
//  UnmarkedDocumentation.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct UnmarkedDocumentation: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "unmarked-documentation",
        sentence: "A comment that documents a declaration is written with `///` or `/** */`.",
        reason: """
            The markers say two things: `///` and `/** */` are what a type, a function or a property is, and `//` and \
            `/* */` are a remark on the code. With a remark above a declaration neither a reader nor a tool can tell \
            which it is.
            """,
        limitation: """
            Passed over are a comment that opens the file, one a blank line away or on the line of the declaration, \
            one beside documentation, an instruction to a tool, code that is commented out, and one above an extension \
            or inside a function. So is one above several declarations of one kind with no blank line between them, \
            which may be the heading of them all, and with it every other above that kind in the same body. Where each \
            heading is above one declaration alone, they are found.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        import Foundation

                        // A page as it is shown.
                        // It is made anew for each turn.
                        struct Page {
                            // In points.
                            let width: Int
                            // Turns it.
                            func turn() {}
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 6),
                    Location("Sources/App/Page/Page.swift", line: 8)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        import Foundation

                        /// A page as it is shown.
                        /// It is made anew for each turn.
                        struct Page {
                            /// In points.
                            let width: Int
                            /// Turns it.
                            func turn() {}
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          #if DEBUG
                          // In points.
                          let width: Int
                          #endif

                          // In points.
                          // swiftlint:disable:next identifier_name
                          let h: Int

                          /* In points. */
                          let depth: Int

                          /*
                           * Turns it.
                           */
                          func turn() {}
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 7),
                    Location("Sources/App/Page/Page.swift", line: 11),
                    Location("Sources/App/Page/Page.swift", line: 14)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          #if DEBUG
                          /// In points.
                          let width: Int
                          #endif

                          // In points.
                          // swiftlint:disable:next identifier_name
                          let h: Int

                          /** In points. */
                          let depth: Int

                          /**
                           * Turns it.
                           */
                          func turn() {}
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // Around the text.
                            let top: Int
                            let bottom: Int

                            // Around the page.
                            let margin: Int

                            // Begins at the first line.
                            init() {}

                            // Turns it.
                            func turn() {}
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 9),
                    Location("Sources/App/Page/Page.swift", line: 12)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // Around the text.
                            let top: Int
                            let bottom: Int

                            // Around the page.
                            let margin: Int

                            /// Begins at the first line.
                            init() {}

                            /// Turns it.
                            func turn() {}
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    // What a book is made of.
                    struct Page {
                        // MARK: - Property
                        /// In points.
                        // swiftlint:disable:next identifier_name
                        let width: Int // Never zero.

                        // Around the text.
                        let top: Int
                        let bottom: Int

                        // Around the page.
                        let margin: Int

                        // let height: Int
                        func open() {
                            // It is turned once.
                            let turned = true
                            /* Turns it once more. */
                            func turn() {}
                            // The last time.
                            turn()
                        }
                    }
                    """,
                "Sources/App/Page/Side.swift": """
                    struct Side {
                        /** In points. */
                        let width: Int

                        /* Around the text. */
                        var top: Int { 1 }
                        var bottom: Int { 1 }

                        /* swiftlint:disable:next all */
                        func open() {}
                    }
                    """,
                "Sources/App/Page/Leaf.swift": """
                    struct Leaf {
                        // load(page)
                        func open() {}

                        // self.width = 1
                        func close() {}
                    }
                    """
            ])
        ]
    )
    
    static let standard: UnmarkedDocumentation? = UnmarkedDocumentation()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in comment: SwiftComment) -> [Finding] {
        guard
            case let .declaration(declaration, isLocal: false) = comment.placement,
            comment.comment.line > 1, !comment.isDocumented,
            isProse(comment.comment.texts), !comment.isCode, !isAmongHeadings(declaration)
        else { return [] }
        
        // An instruction works in a remark alone, so one below the first line keeps all of them as they are.
        let isFixed = !comment.comment.texts.contains(where: isInstruction)
        let isLine = comment.comment.form == .line
        
        return [
            Finding(
                Location(comment.file.path, line: comment.comment.line),
                "it documents the declaration under it; write it with `\(isLine ? "///" : "/** */")`",
                fix: isFixed
                    ? Fix(comment.starts.map { start in
                        TextEdit(
                            path: comment.file.path,
                            range: start ..< start + 2,
                            replacement: isLine ? "///" : "/**"
                        )
                    })
                    : nil
            )
        ]
    }
    
    // MARK: - Private
    /// Whether a comment of `texts` is neither for a tool nor code.
    private func isProse(_ texts: [String]) -> Bool {
        let first = texts.first { !$0.isEmpty } ?? ""
        let word = first.prefix { !$0.isWhitespace }
        let isInstruction = word.dropFirst().contains(":") || word.contains("-format-")
        let keywords = [
            "let", "var", "func", "struct", "class", "enum", "case", "import", "return", "private", "public"
        ]
        let isCode = word.hasPrefix("@") || keywords.contains { $0 == word }
            || texts.contains { text in ["{", "}", ";"].contains(where: text.hasSuffix) }
        
        return !first.isEmpty && !isInstruction && !isCode
    }
    
    /// Whether `text` begins as what a tool is told does: `swiftlint:disable`, `swift-format-ignore`.
    private func isInstruction(_ text: String) -> Bool {
        let word = text.prefix { !$0.isWhitespace }
        
        return word.dropFirst().dropLast().contains(":") && !word.contains("://") || word.contains("-format-")
    }
    
    /// Whether a comment in the body that `declaration` is in, the one above it or another, heads several declarations
    /// of its kind. The comments above those are written one way.
    private func isAmongHeadings(_ declaration: DeclSyntax) -> Bool {
        guard let item = declaration.parent, let body = item.parent else { return false }
        
        let items = Array(body.children(viewMode: .sourceAccurate))
        
        return zip(items, items.dropFirst()).contains { item, next in
            guard kind(of: item) == declaration.kind, kind(of: next) == declaration.kind else { return false }
            
            return headingText(above: item).map { isProse([$0]) } == true && isRightBelow(next)
        }
    }
    
    private func kind(of item: Syntax) -> SyntaxKind? {
        item.as(MemberBlockItemSyntax.self)?.decl.kind ?? item.as(CodeBlockItemSyntax.self)?.item.kind
    }
    
    /// What the remark right above `item` says, of one in `//` its last line.
    private func headingText(above item: Syntax) -> String? {
        let pieces = item.leadingTrivia.reversed().filter { !$0.isSpaceOrTab }
        guard pieces.count > 1, lineBreaks(in: pieces[0]) == 1 else { return nil }
        
        switch pieces[1] {
        case let .lineComment(text): return String(text.drop { $0 == "/" }.drop(while: \.isWhitespace))
        case let .blockComment(text): return String(text.dropFirst(2).dropLast(2).drop { $0 == "*" || $0.isWhitespace })
        default: return nil
        }
    }
    
    /// Whether `item` is on the line after the one before it, with nothing said of it.
    private func isRightBelow(_ item: Syntax) -> Bool {
        !item.leadingTrivia.contains(where: \.isComment) && item.leadingTrivia.map(lineBreaks).reduce(0, +) < 2
    }
    
    private func lineBreaks(in piece: TriviaPiece) -> Int {
        switch piece {
        case let .newlines(count), let .carriageReturns(count), let .carriageReturnLineFeeds(count): count
        default: 0
        }
    }
}
