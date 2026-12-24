//
//  BlankLineIndentation.swift
//  LintStyle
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
        sentence: "A blank line has the indentation of the brackets it is in, and no space outside all of them.",
        reason: """
            A blank line in a body is a part of that body. It is as Xcode writes it, so typing in one and leaving it \
            changes nothing.
            """,
        limitation: """
            A blank line is passed over where the lines around it are not indented as their brackets have it, and \
            inside a string literal. One before a `case` is of what is above it, and is as far in as that.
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
                "Sources/App/Page/Size.swift": "switch 1 {\ncase 1:\n    a()\n    \ndefault: b()\n}"
            ]),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        do {
                            switch 1 {
                            case 1: a()
                        \("    ")
                            default: b()
                            }
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 4)],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        do {
                            switch 1 {
                            case 1: a()
                        \("        ")
                            default: b()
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
        
        return blankLines(in: file).compactMap { range in
            let pair = pairs.first { $0.contains(range.lowerBound) }
            let location = Location(file.path, line: file.line(at: AbsolutePosition(utf8Offset: range.lowerBound)))
            let text = file.text(in: range)
            guard let width = pair.map(guide.innerWidth) ?? 0, text != guide.spaces(width) else { return nil }
            
            return Finding(
                location,
                width == 0
                    ? "a blank line outside all brackets has no space; take it out"
                    : "a blank line here has \(width) spaces, as the lines around it; it has \(range.count)",
                fix: Fix([TextEdit(path: file.path, range: range, replacement: guide.spaces(width))])
            )
        }
    }
    
    // MARK: - Private
    /// The bytes of each line that is white space alone, what ends it aside.
    private func blankLines(in file: SwiftFile) -> [Range<Int>] {
        file.tree.tokens(viewMode: .sourceAccurate).flatMap { token -> [Range<Int>] in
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
            
            return lines.isEmpty || isInsideString(token) ? [] : lines
        }
    }
    
    private func isInsideString(_ token: TokenSyntax) -> Bool {
        sequence(first: Syntax(token)) { $0.parent }.dropFirst().contains { node in
            node.as(StringLiteralExprSyntax.self).map { $0.position != token.position } ?? false
        }
    }
}
