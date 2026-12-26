//
//  CommentHistory.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct CommentHistory: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "comment-history",
        sentence: "A comment does not say when the code was written, what it was before or who asked for it.",
        reason: """
            How the code came to be is not needed to read it, and turns false as the code goes on. Who asked and when \
            do not say why it is right. The history is in the commits.
            """,
        limitation: """
            It knows history by a date and by phrases such as `used to`, so what is told in other words is not found, \
            and a date that the code is about is. The comment a file opens with is its header and is not looked at.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            /// The page used
                            /// to be read from the screen.
                            let width: Int
                            /// Never zero (2026-08-29).
                            let height: Int
                            /// 예전에는 화면에서 읽었다.
                            let depth: Int
                            /// Left out as requested by the designer.
                            let shadow: Int?
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 7),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    //
                    //  Page.swift
                    //
                    //  Created by JSilver on 2026-12-24.
                    //

                    struct Page {
                        /// It is used to lay the text out.
                        let width: Int
                        /// As written in the document: `"2026-08-29"`.
                        let date: String
                        /// Whether the page was moved from its place in the past and is no longer shown.
                        let isGone: Bool
                    }
                    """
            ])
        ]
    )
    
    static let standard: CommentHistory? = CommentHistory()
    
    private static let finder = PhraseFinder([
        "used to", "previously a", "previously an", "previously it", "previously this", "previously we", "formerly",
        "originally", "historically", "back when", "was renamed", "were renamed", "renamed from",
        "we changed", "we moved", "we removed", "before this change", "the old version", "the old implementation",
        "the old code", "the old way", "as requested", "requested by", "per review",
        "예전~", "이전에는", "이전엔", "원래는", "원랜", "기존에는", "기존엔", "오너~", "리뷰에서", "리뷰어~", "지적~"
    ])
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        file.comments.filter { $0.line > 1 }.compactMap { comment in
            let words = WordReader().words(in: comment.texts)
            let phrase = Self.finder.matches(in: words).first { match in
                match.phrase != "used to" || !isUse(at: match.index, in: words)
            }
            let date = words.firstIndex { isDate($0.text) }
            guard let index = [phrase?.index, date].compactMap(\.self).min() else { return nil }
            
            let found = index == date ? words[index].text : phrase?.phrase.filter { $0 != "~" } ?? ""
            
            return Finding(
                Location(file.path, line: comment.line + words[index].line),
                "`\(found)` tells how the code came to be; say what holds now, and leave the rest to the commits"
            )
        }
    }
    
    // MARK: - Private
    /// Whether the `used to` at `index` says what something is for, as in "is used to draw".
    private func isUse(at index: Int, in words: [Word]) -> Bool {
        guard index > 0, !words[index - 1].endsClause else { return true }
        
        let auxiliaries: Set<String> = [
            "is", "are", "was", "were", "be", "been", "being", "get", "gets", "not", "only", "also", "and", "or", "then"
        ]
        
        return auxiliaries.contains(words[index - 1].text.lowercased())
    }
    
    /// Whether `text` is a day or a month of a year: `2026-08-29`, `2026-08`, `2026.8.29`, `8/29/26`.
    private func isDate(_ text: String) -> Bool {
        guard text.first?.isNumber == true else { return false }
        
        for separator in ["-", ".", "/"] {
            let parts = text.split(separator: separator, omittingEmptySubsequences: false)
            let numbers = parts.compactMap { part in part.allSatisfy(\.isNumber) ? Int(part) : nil }
            guard numbers.count == parts.count, (2 ... 3).contains(numbers.count) else { continue }
            
            if (2000 ... 2099).contains(numbers[0]), (1 ... 12).contains(numbers[1]) {
                return numbers.count == 3 ? (1 ... 31).contains(numbers[2]) : separator == "-" && parts[1].count == 2
            }
            if separator == "/", numbers.count == 3, (1 ... 12).contains(numbers[0]), (1 ... 31).contains(numbers[1]) {
                return parts[2].count == 2 || parts[2].count == 4
            }
        }
        
        return false
    }
}
