//
//  NestedTypeOrder.swift
//  LintStyle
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
                fix: fix(member, above: mark, in: type.file)
            )
        }
    }
    
    // MARK: - Private
    /// Moves the lines of `member`, those of the comment right above it and the blank one after it to before `mark`.
    /// None where something else is on those lines, or a block comment is above them.
    private func fix(_ member: MemberBlockItemSyntax, above mark: Mark, in file: SwiftFile) -> Fix? {
        guard
            let opening = member.firstToken(viewMode: .sourceAccurate),
            let closing = member.lastToken(viewMode: .sourceAccurate),
            let before = opening.previousToken(viewMode: .sourceAccurate),
            let after = closing.nextToken(viewMode: .sourceAccurate),
            !opening.leadingTrivia.contains(where: isBlockComment)
        else { return nil }
        
        let end = file.line(of: closing)
        var start = file.line(of: opening)
        guard file.line(of: before) < start, file.line(of: after) > end else { return nil }
        
        let top = max(mark.line, file.line(of: before)) + 1
        while start > top, isComment(file.text(ofLines: start - 1 ... start - 1)) {
            start -= 1
        }
        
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
    
    private func isBlockComment(_ piece: TriviaPiece) -> Bool {
        switch piece {
        case .blockComment, .docBlockComment: true
        default: false
        }
    }
    
    /// Whether a line is a comment that goes with what is below it. A mark goes with none.
    private func isComment(_ line: String) -> Bool {
        let text = line.drop(while: \.isWhitespace)
        
        return text.hasPrefix("//") && !text.dropFirst(2).drop(while: \.isWhitespace).hasPrefix("MARK:")
    }
    
    private func isBlank(_ line: String) -> Bool {
        line.allSatisfy(\.isWhitespace)
    }
}
