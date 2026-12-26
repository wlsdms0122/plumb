//
//  CommentDirection.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct CommentDirection: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "comment-direction",
        sentence: "A comment does not say what the code ought to become.",
        reason: """
            Where the code should go is an opinion, and is false of the code that is there. Work that is not done is a \
            ticket, which somebody closes; a comment stays.
            """,
        limitation: """
            It knows a plan by `TODO` and phrases such as `for now`, so one in other words is not found. What must \
            hold while the program runs is a contract, and `should` and `must` alone are not looked for.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // TODO: read it from the screen
                            let width: Int
                            /// One for all pages, for
                            /// now.
                            let height: Int
                            /// 나중에 화면에서 읽도록 바꾼다.
                            let depth: Int
                            // FIXME(jsilver): it is never zero
                            let margin: Int
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 7),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        /// What the page should be turned to. It must not be zero.
                        let side: Int
                        /// The `TODO` list that the page shows, each with a number such as XXX-XXXX.
                        let list: [String]
                    }
                    """
            ])
        ]
    )
    
    static let standard: CommentDirection? = CommentDirection()
    
    private static let finder = PhraseFinder([
        "for now", "ideally", "someday", "some day", "in a future version", "in a future release",
        "in future versions", "it would be better", "would be nicer", "it would be nice", "should be refactored",
        "should be rewritten", "should be renamed", "should be extracted", "needs to be refactored",
        "needs refactoring", "not implemented yet", "not yet implemented", "not supported yet", "not yet supported",
        "temporary workaround", "temporary hack", "나중에~", "앞으로는", "언젠가~", "임시로", "추후~"
    ])
    private static let tags: Set<String> = ["TODO", "FIXME", "XXX"]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        file.comments.compactMap { comment in
            let words = WordReader().words(in: comment.texts)
            let phrase = Self.finder.matches(in: words).first
            let tag = words.firstIndex { isTag($0.text) }
            guard let index = [phrase?.index, tag].compactMap(\.self).min() else { return nil }
            
            let found = index == tag ? words[index].text : phrase?.phrase.filter { $0 != "~" } ?? ""
            
            return Finding(
                Location(file.path, line: comment.line + words[index].line),
                "`\(found)` says what the code is to become; say what it is, and put the work in a ticket"
            )
        }
    }
    
    // MARK: - Private
    /// Whether `text` is one of the tags, by itself or with what it is about: `TODO`, `TODO:read`, `TODO(name)`.
    private func isTag(_ text: String) -> Bool {
        let name = text.prefix(while: \.isLetter)
        let next = text.dropFirst(name.count).first
        
        return Self.tags.contains(String(name)) && next.map { ":(".contains($0) } ?? true
    }
}
