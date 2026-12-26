//
//  BoldDensity.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintMarkdown

struct BoldDensity: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "bold-density",
        sentence: "A paragraph has no more than five stretches in bold.",
        reason: """
            Bold is what a reader takes up first, so it is for the rule and how strong it is. Where much is bold, what \
            is taken up is whatever happened to be.
            """,
        limitation: """
            It counts, and does not tell a rule from a remark: one stretch in bold can be too many, and a paragraph \
            that gives several terms their names can need them all.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "README.md": """
                        # App

                        A **page** is **one side** of a __leaf__, and it is **always** turned **once**, by **hand**.
                        """
                ],
                findings: [Location("README.md", line: 3)]
            ),
            Example([
                "README.md": """
                    # App

                    - **Page.** One side of a leaf.
                    - **Leaf.** What is turned, `a ** b ** c ** d ** e ** f ** g ** h`.
                    - **Book.** All of them.
                    - **Shelf.** Where it stands.

                    A shelf has a **height**, a **width** and a **depth**, and its **size** is the three.
                    """
            ])
        ]
    )
    
    static let standard: BoldDensity? = BoldDensity()
    
    /// The most stretches in bold that a paragraph has.
    private static let limit = 5
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: MarkdownFile) -> [Finding] {
        file.paragraphs.compactMap { paragraph in
            let count = boldCount(in: paragraph.text)
            guard count > Self.limit else { return nil }
            
            return Finding(
                Location(file.path, line: paragraph.lines[0].number),
                "\(count) stretches in bold in one paragraph; keep it for the rule, in \(Self.limit) or fewer"
            )
        }
    }
    
    // MARK: - Private
    private func boldCount(in text: String) -> Int {
        // Every other piece is code.
        let prose = text.split(separator: "`", omittingEmptySubsequences: false).enumerated()
            .filter { $0.offset.isMultiple(of: 2) }
            .map(\.element)
            .joined(separator: "x")
        
        return ["**", "__"].map { prose.ranges(of: $0).count / 2 }.reduce(0, +)
    }
}
