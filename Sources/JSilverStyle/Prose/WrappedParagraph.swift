//
//  WrappedParagraph.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintMarkdown

struct WrappedParagraph: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "wrapped-paragraph",
        sentence: "A paragraph of a Markdown document is one line.",
        reason: """
            Where a line ends is up to the window it is read in. Broken by hand, a paragraph has to be broken again \
            for each word that changes, and the change is lost among the lines that only moved.
            """,
        limitation: """
            Passed over is a break that is asked for, by two spaces, a `\\` or a `<br>`, and one between a colon and a \
            line of nothing but code. So are lines that are each a link or an image, or each a field: `Status: draft`. \
            The comments of code are not looked at. A text kept from somebody else, as a license is, is not told \
            apart; make an exception for its file, or ignore it.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "README.md": """
                        # App

                        A page is one side
                        of a leaf.

                        - It is turned
                          once.
                        > It has a
                        > number.
                        """
                ],
                findings: [
                    Location("README.md", line: 3),
                    Location("README.md", line: 6),
                    Location("README.md", line: 8)
                ],
                fixed: [
                    "README.md": """
                        # App

                        A page is one side of a leaf.

                        - It is turned once.
                        > It has a number.
                        """
                ]
            ),
            Example([
                "README.md": """
                    ---
                    title: App
                    summary: Pages
                    ---
                    [![build](build.svg)](build)
                    [![license](license.svg)](license)

                    Status: draft
                    Superseded-By: none

                    One side of a leaf.\\
                    The other side.

                    1. It is turned by its number:
                       `turn 1`

                    | Page | Side |
                    |---|---|
                    | 1 | front |

                    ```
                    turn
                    turn
                    ```

                    [build]: https://example.com/build
                    [license]: https://example.com/license

                    ::: tip
                    It is turned once.
                    :::
                    """,
                "Guide.md": "+++\ntitle = \"App\"\nsummary = \"Pages\"\n+++\n\nA page is one side of a leaf.\n"
            ])
        ]
    )
    
    static let standard: WrappedParagraph? = WrappedParagraph()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: MarkdownFile) -> [Finding] {
        file.paragraphs.compactMap { paragraph in
            let texts = paragraph.lines.map(\.text)
            let breaks = zip(paragraph.lines, paragraph.lines.dropFirst()).filter { line, next in
                !line.endsInBreak && !(line.text.hasSuffix(":") && isCode(next.text))
            }
            guard let first = breaks.first, !texts.allSatisfy(isLink), !texts.allSatisfy(isField) else { return nil }
            
            return Finding(
                Location(file.path, line: first.0.number),
                "the paragraph goes on over \(paragraph.lines.count) lines; put it on one",
                fix: Fix(breaks.map { line, next in
                    TextEdit(path: file.path, range: line.range.upperBound ..< next.range.lowerBound, replacement: " ")
                })
            )
        }
    }
    
    // MARK: - Private
    /// Whether `text` is nothing but links and images.
    private func isLink(_ text: String) -> Bool {
        (text.hasPrefix("[") || text.hasPrefix("![")) && text.hasSuffix(")") && text.contains("](")
    }
    
    /// Whether `text` is a name of up to three words and its value.
    private func isField(_ text: String) -> Bool {
        guard let colon = text.firstRange(of: ": ") else { return false }
        
        let name = text[..<colon.lowerBound].split(separator: " ")
        
        return (1 ... 3).contains(name.count) && name.allSatisfy { word in
            word.allSatisfy { $0.isLetter || $0.isNumber || "-_*".contains($0) }
        }
    }
    
    private func isCode(_ text: String) -> Bool {
        text.count > 2 && text.hasPrefix("`") && text.hasSuffix("`") && !text.dropFirst().dropLast().contains("`")
    }
}
