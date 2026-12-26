//
//  CommentLength.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct CommentLength: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "comment-length",
        sentence: "A comment has no more than five lines.",
        reason: """
            A comment says what the code cannot: a fact it does not show, or why it has to be so. That is short. A \
            long one mostly tells how the code came to be, or repeats it.
            """,
        limitation: """
            A long comment may be right, so this is a warning. The one a file opens with is its header and is not \
            looked at. The lines at its ends that have a marker alone are not counted.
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
                            /**
                             * The height was fixed at first.
                             *
                             * Then a page could be turned,
                             * and the height was read from
                             * the screen. That was wrong
                             * on a second screen.
                             */
                            let height: Int
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ]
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
                    // for each turn,
                    // and is let go
                    // of with it. No
                    // two are one.
                    struct Page {}

                    /**
                     * One side of a page.
                     * It is as wide as the
                     * page, and as high as
                     * that. Two of them are
                     * one leaf.
                     */
                    struct Side {}
                    """
            ])
        ]
    )
    
    static let standard: CommentLength? = CommentLength()
    
    /// The most lines a comment has.
    private static let limit = 5
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        file.comments
            .filter { $0.line > 1 && length(of: $0) > Self.limit }
            .map { comment in
                Finding(
                    Location(file.path, line: comment.line),
                    """
                    \(length(of: comment)) lines of comment; keep what the code cannot say, in \(Self.limit) or \
                    fewer, and leave its history to the commits
                    """
                )
            }
    }
    
    // MARK: - Private
    /// How many lines `comment` has from the first that says something to the last.
    private func length(of comment: Comment) -> Int {
        guard
            let first = comment.texts.firstIndex(where: { !$0.isEmpty }),
            let last = comment.texts.lastIndex(where: { !$0.isEmpty })
        else { return 0 }
        
        return last - first + 1
    }
}
