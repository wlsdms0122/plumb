//
//  NestedTypeOrder.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct NestedTypeOrder: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "nested-type-order",
        sentence: "The types inside a type come before its mark `Property`.",
        reason: """
            They are the words that the rest of the type is written in, so they are read first, and no mark is a place \
            for them.
            """,
        limitation: "A type without that mark, and types between `#if` and `#endif`, are not looked at.",
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // MARK: - Property
                            let state: State

                            /// Open from the start.
                            enum State {
                                case open
                            }

                            // MARK: - Private
                            private struct Leaf {}
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 6),
                    Location("Sources/App/Page/Page.swift", line: 11)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            /// Open from the start.
                            enum State {
                                case open
                            }

                            private struct Leaf {}

                            // MARK: - Property
                            let state: State

                            // MARK: - Private
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          // MARK: - Property
                          let width = 1

                          // swiftlint:disable:next all
                          struct S {
                            let text = "\\(1)"
                          }

                          #if DEBUG
                          struct Side {}
                          #endif
                          struct Leaf {}
                          /* The last. */
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 6),
                    Location("Sources/App/Page/Page.swift", line: 13)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          // swiftlint:disable:next all
                          struct S {
                            let text = "\\(1)"
                          }

                          struct Leaf {}

                          // MARK: - Property
                          let width = 1

                          #if DEBUG
                          struct Side {}
                          #endif
                          /* The last. */
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // MARK: - Property
                            let state: State

                            /**
                             Open from the start.

                             It closes by itself.
                             */
                            enum State {
                                case open
                            }

                            /** What is at its edge. */
                            struct Edge {}

                            /* Nothing is right below. */

                            // MARK: - Private
                            /** The last. */
                            private struct Leaf {}
                        }
                        """,
                    "Sources/App/Page/Leaf.swift": """
                        struct Leaf {
                            // MARK: - Property
                            let width = 1

                            struct Edge {} /* It goes on
                            to the next line. */
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 10),
                    Location("Sources/App/Page/Page.swift", line: 15),
                    Location("Sources/App/Page/Page.swift", line: 21),
                    Location("Sources/App/Page/Leaf.swift", line: 5)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            /**
                             Open from the start.

                             It closes by itself.
                             */
                            enum State {
                                case open
                            }

                            /** What is at its edge. */
                            struct Edge {}

                            /** The last. */
                            private struct Leaf {}

                            // MARK: - Property
                            let state: State

                            /* Nothing is right below. */

                            // MARK: - Private
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        enum State {
                            // MARK: - Property
                            var isOpen: Bool { true }
                        }

                        // MARK: - Property
                        typealias Title = String

                        let title: Title
                    }
                    """,
                "Sources/App/Page/Leaf.swift": "enum Leaf {\n    case green\n\n    enum Edge {}\n}"
            ])
        ]
    )
    
    static let standard: NestedTypeOrder? = NestedTypeOrder()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        guard let mark = type.marks.first(where: { $0.name == MarkName.property.rawValue }) else { return [] }
        
        return type.memberBlock.members.compactMap { member in
            guard
                let name = member.decl.asProtocol(NamedDeclSyntax.self)?.name,
                member.decl.asProtocol(DeclGroupSyntax.self) != nil,
                type.file.line(of: name) > mark.line
            else { return nil }
            
            return Finding(
                type.file.location(of: name),
                "`\(name.text)` is inside `\(type.name)` below its mark `\(mark.name)`; move it above the mark",
                fix: fix(member, above: mark, in: type)
            )
        }
    }
    
    // MARK: - Private
    /// Moves the lines of `member`, those of the comments right above it and the blank one after it to before `mark`.
    /// None where something else is on those lines, or a comment that is on them goes on past them.
    private func fix(_ member: MemberBlockItemSyntax, above mark: Mark, in type: SwiftType) -> Fix? {
        let file = type.file
        guard
            let opening = member.firstToken(viewMode: .sourceAccurate),
            let closing = member.lastToken(viewMode: .sourceAccurate),
            let before = opening.previousToken(viewMode: .sourceAccurate),
            let after = closing.nextToken(viewMode: .sourceAccurate)
        else { return nil }
        
        let end = file.line(of: closing)
        var start = file.line(of: opening)
        guard file.line(of: before) < start, file.line(of: after) > end else { return nil }
        
        let commentsAbove = comments(between: before, and: opening, in: file)
        // A mark goes with nothing below it, and a comment beside the code above goes with that code.
        let top = type.marks.map(\.line).filter { $0 < start }.reduce(file.line(of: before), max)
        for lines in commentsAbove.reversed() where lines.lowerBound > top && lines.upperBound >= start - 1 {
            start = lines.lowerBound
        }
        
        let isCut = (commentsAbove + comments(between: closing, and: after, in: file)).contains { lines in
            lines.contains(start - 1) && lines.contains(start) || lines.contains(end) && lines.contains(end + 1)
        }
        guard !isCut else { return nil }
        
        let isSpaced = isBlank(file.text(ofLines: end + 1 ... end + 1))
        // Without a blank line after it, the one before it goes along, so that none is left at the end.
        let isLast = !isSpaced && start - 1 > mark.line && isBlank(file.text(ofLines: start - 1 ... start - 1))
        let indentation = String(repeating: " ", count: file.text(ofLines: start ... start).prefix { $0 == " " }.count)
        let lineEnding = file.lineEnding
        let hasIndentedBlank = file.text.contains(lineEnding + indentation + lineEnding)
        // The blank line that goes along, or where there is none one like the others of the file.
        let space = isSpaced
            ? file.text(ofLines: end + 1 ... end + 1)
            : isLast
                ? file.text(ofLines: start - 1 ... start - 1)
                : (hasIndentedBlank ? indentation : "") + lineEnding
        
        return Fix([
            TextEdit(
                path: file.path,
                range: file.range(ofLines: (isLast ? start - 1 : start) ... (isSpaced ? end + 1 : end)),
                replacement: ""
            ),
            TextEdit(
                path: file.path,
                range: file.range(ofLines: mark.line ... mark.line).prefix(0),
                replacement: file.text(ofLines: start ... end) + space
            )
        ])
    }
    
    /// The lines of each comment between two tokens that follow each other.
    private func comments(
        between token: TokenSyntax,
        and next: TokenSyntax,
        in file: SwiftFile
    ) -> [ClosedRange<Int>] {
        var position = token.endPositionBeforeTrailingTrivia
        var comments: [ClosedRange<Int>] = []
        for piece in token.trailingTrivia + next.leadingTrivia {
            let end = position + piece.sourceLength
            if piece.isComment {
                comments.append(file.line(at: position) ... file.line(at: end))
            }
            position = end
        }
        
        return comments
    }
    
    private func isBlank(_ line: String) -> Bool {
        line.allSatisfy(\.isWhitespace)
    }
}
