//
//  StrayDocumentation.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct StrayDocumentation: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "stray-documentation",
        sentence: "`///` is written above a declaration that is no variable of a body, and nowhere else.",
        reason: """
            `///` is what a type, a function or a property is. Above a statement or after code there is nothing for it \
            to be about, and what it says of a variable in the body of a function is a remark, as `//` holds them.
            """,
        limitation: """
            Passed over is one that may yet be about a declaration: a blank line away from it, among its attributes, \
            or above an extension, a parameter or an `#if`. So is a block comment.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            let width = 1 /// In points.

                            func open() {
                                /// It is turned
                                /// once.
                                turn()
                                /// The side that is up.
                                let side = 1
                            }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 8)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            let width = 1 // In points.

                            func open() {
                                // It is turned
                                // once.
                                turn()
                                // The side that is up.
                                let side = 1
                            }
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func open() {
                            #if DEBUG
                            /// It is turned.
                            turn()
                            #endif
                            /// In points.
                            /// swiftlint:disable:next all
                            let width = 1
                            /** In points. */
                            let text = \"""
                              \\(run {
                                /// Later.
                                load()
                              })
                              \"""
                          }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 7),
                    Location("Sources/App/Page/Page.swift", line: 13)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func open() {
                            #if DEBUG
                            // It is turned.
                            turn()
                            #endif
                            // In points.
                            // swiftlint:disable:next all
                            let width = 1
                            /** In points. */
                            let text = \"""
                              \\(run {
                                // Later.
                                load()
                              })
                              \"""
                          }
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    /// A page as it is shown.
                    @MainActor
                    struct Page {
                        /// The sides it has.
                        enum Side {
                            /// The one that is up.
                            case front
                        }

                        /// Turns it.
                        func open(
                            /// The side to turn to.
                            side: Side
                        ) {
                            /// Turns it once.
                            func turn() {}
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: StrayDocumentation? = StrayDocumentation()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in comment: SwiftComment) -> [Finding] {
        guard comment.comment.isDocumentation, comment.comment.form == .line, isStray(comment.placement) else {
            return []
        }
        
        // One with more slashes keeps them after the two.
        return [
            Finding(
                Location(comment.file.path, line: comment.comment.line),
                "`///` documents a type, a function or a property, and it stands at none of them here; write `//`",
                fix: Fix(comment.starts.map { start in
                    TextEdit(path: comment.file.path, range: start ..< start + 3, replacement: "//")
                })
            )
        ]
    }
    
    // MARK: - Private
    private func isStray(_ placement: SwiftComment.Placement) -> Bool {
        switch placement {
        case let .declaration(declaration, isLocal):
            return isLocal && declaration.kind == .variableDecl
            
        case .unsettled:
            return false
            
        case .elsewhere:
            return true
        }
    }
}
