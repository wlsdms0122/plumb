//
//  CommentLength.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct CommentLength: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "comment-length",
        sentence: "A comment has no more than `limit` lines.",
        reason: """
            A comment says what the code cannot: a fact it does not show, or why it has to be so. That is short. A \
            long one mostly tells how the code came to be, or repeats it.
            """,
        limitation: """
            A long comment may be right, so this is a warning. The one a file opens with is its header and is not \
            looked at.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // The width was fixed at first.
                            // Then a page could be turned,
                            // and the width was read from
                            // the screen. That was wrong
                            // on a second screen, so now
                            // it is given.
                            let width: Int
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 2)]
            ),
            Example(
                ["Sources/App/Page/Page.swift": "let width = 1\n\n// In points.\n// Never zero.\nlet height = 1"],
                configuration: "[rules.comment-length]\nlimit = 1",
                findings: [Location("Sources/App/Page/Page.swift", line: 3)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    //
                    //  Page.swift
                    //  App
                    //
                    //  Created by JSilver.
                    //  All rights reserved.
                    //

                    /// A page as it is
                    /// shown, not as it
                    /// is stored.
                    // MARK: - Page
                    // It is made anew
                    // for each turn.
                    struct Page {}
                    """
            ])
        ]
    )
    
    static let standard: CommentLength? = CommentLength(limit: 5)
    
    /// The most lines a comment has.
    let limit: Int
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        file.comments
            .filter { $0.line > 1 && $0.lines.count > limit }
            .map { comment in
                Finding(
                    Location(file.path, line: comment.line),
                    """
                    \(comment.lines.count) lines of comment; keep what the code cannot say, in \(limit) or fewer, \
                    and leave its history to the commits
                    """
                )
            }
    }
    
    // MARK: - Private
}
