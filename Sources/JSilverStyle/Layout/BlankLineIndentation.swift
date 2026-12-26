//
//  BlankLineIndentation.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct BlankLineIndentation: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "blank-line-indentation",
        sentence: """
            A blank line is as far in as the lines of what holds both sides of it, and has no space outside all \
            brackets.
            """,
        reason: """
            A blank line in a body is a part of that body, and one between two `case`s is of the `switch` and of \
            neither. It is as Xcode writes it, so typing in one and leaving it changes nothing.
            """,
        limitation: """
            A blank line is passed over where the lines around it are not indented as their brackets have it, and \
            inside a string literal. A comment above a `case` is of the one before where it is further in than the \
            label.
            """,
        severity: .error,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "struct Page {\n    let a = 1\n\n    let b = 1\n}\n    \nopen()"],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 6)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": "struct Page {\n    let a = 1\n    \n    let b = 1\n}\n\nopen()"
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          #if DEBUG

                          let width = 1

                          #endif
                          /* In

                             points. */

                          let text = "\\(width)"

                          // swiftlint:disable:next all
                          let h = 1
                        }

                        struct Leaf {
                            #if DEBUG

                            let width = 1

                            #endif
                            /* In

                               points. */

                            // swiftlint:disable:next all
                            let text = "\\(width)"
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 19),
                    Location("Sources/App/Page/Page.swift", line: 21),
                    Location("Sources/App/Page/Page.swift", line: 26)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          #if DEBUG

                          let width = 1

                          #endif
                          /* In

                             points. */

                          let text = "\\(width)"

                          // swiftlint:disable:next all
                          let h = 1
                        }

                        struct Leaf {
                            #if DEBUG
                        \("    ")
                            let width = 1
                        \("    ")
                            #endif
                            /* In

                               points. */
                        \("    ")
                            // swiftlint:disable:next all
                            let text = "\\(width)"
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Leaf.swift": "let text = \"\"\"\n    one\n\n    two\n    \"\"\"\n\nopen()",
                "Sources/App/Page/Name.swift": "pages\n    .map { _ in\n        a()\n        \n        return 1\n    }",
                "Sources/App/Page/Size.swift": "switch 1 {\ncase 1:\n    a()\n    \n    b()\n\ndefault: c()\n}"
            ]),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        do {
                            switch page {
                            case 1:
                                a()
                        \("        ")
                            // It is the last.
                            case 2:
                                b()
                        \("        ")
                                c()

                                // Then nothing.

                            #if DEBUG
                            case 3:
                                switch leaf {
                                case 1: a()
                        \("    ")
                                @unknown default: b()
                                }
                        \("        ")
                            #endif
                        \("        ")
                            default:
                                #if DEBUG
                                a()
                        \("    ")
                                #endif
                        \("        ")
                            }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 11),
                    Location("Sources/App/Page/Page.swift", line: 13),
                    Location("Sources/App/Page/Page.swift", line: 18),
                    Location("Sources/App/Page/Page.swift", line: 21),
                    Location("Sources/App/Page/Page.swift", line: 23),
                    Location("Sources/App/Page/Page.swift", line: 27),
                    Location("Sources/App/Page/Page.swift", line: 29)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        do {
                            switch page {
                            case 1:
                                a()
                        \("    ")
                            // It is the last.
                            case 2:
                                b()
                        \("        ")
                                c()
                        \("        ")
                                // Then nothing.
                        \("    ")
                            #if DEBUG
                            case 3:
                                switch leaf {
                                case 1: a()
                        \("        ")
                                @unknown default: b()
                                }
                        \("    ")
                            #endif
                        \("    ")
                            default:
                                #if DEBUG
                                a()
                        \("        ")
                                #endif
                        \("    ")
                            }
                        }
                        """
                ]
            )
        ]
    )
    
    static let standard: BlankLineIndentation? = BlankLineIndentation()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let guide = IndentationGuide(file: file)
        let pairs = file.bracketPairs
        
        return blankLines(in: file).compactMap { range, token in
            let pair = pairs.first { $0.contains(range.lowerBound) }
            let line = file.line(at: AbsolutePosition(utf8Offset: range.lowerBound))
            guard
                let width = pair.map({ width(ofLine: line, before: token, in: $0, guide: guide) }) ?? 0,
                file.text(in: range) != guide.spaces(width)
            else { return nil }
            
            return Finding(
                Location(file.path, line: line),
                width == 0
                    ? "a blank line here has no space; take it out"
                    : "a blank line here has \(width) spaces, as what holds both sides of it; it has \(range.count)",
                fix: Fix([TextEdit(path: file.path, range: range, replacement: guide.spaces(width))])
            )
        }
    }
    
    // MARK: - Private
    /// How far in the blank line `line` is, with `token` the next in `pair`, or none where the file leaves it open.
    private func width(
        ofLine line: Int,
        before token: TokenSyntax,
        in pair: BracketPair,
        guide: IndentationGuide
    ) -> Int? {
        guard let inner = guide.innerWidth(of: pair) else { return nil }
        guard let node = pair.opening.parent?.as(SwitchExprSyntax.self) else { return inner }
        
        let isInCase = sequence(first: Syntax(token)) { $0.parent }.prefix { $0.id != node.id }.contains { node in
            node.is(SwitchCaseSyntax.self) && node.firstToken(viewMode: .sourceAccurate) != token
        }
        let comment = guide.comments(before: token).first { $0.lowerBound > line }
        let isAboveRemark = comment.map { guide.width(ofLine: $0.lowerBound) > inner } ?? false
        
        return isInCase || isAboveRemark ? inner + IndentationGuide.step : inner
    }
    
    /// The bytes of each line that is white space alone, what ends it aside, and the token after it.
    private func blankLines(in file: SwiftFile) -> [(range: Range<Int>, token: TokenSyntax)] {
        file.tree.tokens(viewMode: .sourceAccurate).flatMap { token -> [(range: Range<Int>, token: TokenSyntax)] in
            var lines: [Range<Int>] = []
            var position = token.position.utf8Offset
            // Where the line began, as long as it is white space alone.
            var start: Int? = position == 0 ? 0 : nil
            for piece in token.leadingTrivia {
                let length = piece.sourceLength.utf8Length
                switch piece {
                case let .newlines(count), let .carriageReturns(count), let .carriageReturnLineFeeds(count):
                    let width = length / count
                    for index in 0 ..< count {
                        let end = position + index * width
                        if let start {
                            lines.append(start ..< end)
                        }
                        start = end + width
                    }
                
                case .spaces, .tabs:
                    break
                
                default:
                    start = nil
                }
                position += length
            }
            if token.tokenKind == .endOfFile, let start, start < position {
                lines.append(start ..< position)
            }
            
            return lines.isEmpty || isInsideString(token) ? [] : lines.map { ($0, token) }
        }
    }
    
    private func isInsideString(_ token: TokenSyntax) -> Bool {
        sequence(first: Syntax(token)) { $0.parent }.dropFirst().contains { node in
            node.as(StringLiteralExprSyntax.self).map { $0.position != token.position } ?? false
        }
    }
}
