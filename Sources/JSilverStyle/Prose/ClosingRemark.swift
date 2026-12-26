//
//  ClosingRemark.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintMarkdown

struct ClosingRemark: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "closing-remark",
        sentence: "No sentence ends by saying what it comes to, with `which is what`.",
        reason: """
            The sentence has said its fact, and the clause after it draws a lesson from it. A reader who followed \
            needs no lesson, and a lesson after every fact is how a machine writes.
            """,
        limitation: """
            It knows the remark by those words, so one put in others is not found, and one that adds a fact is.
            """,
        severity: .warning,
        examples: [
            Example(
                ["README.md": "# App\n\nA page is read once, which is what makes turning it quick.\n"],
                findings: [Location("README.md", line: 3)]
            ),
            Example([
                "README.md": "# App\n\nA page is read once. Which is what, `which is what`, is said below.\n",
                "document/Guide.md": "# Guide\n\nTurning a page is quick, because it is read once.\n"
            ])
        ]
    )
    
    static let standard: ClosingRemark? = ClosingRemark()
    
    private static let finder = PhraseFinder(["which is what", "and that is what", "and that's what"])
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: MarkdownFile) -> [Finding] {
        file.paragraphs.flatMap { paragraph in
            let words = WordReader().words(in: paragraph.lines.map(\.text))
            
            return Self.finder.matches(in: words)
                .filter { $0.index > 0 && words[$0.index].text.first?.isLowercase == true }
                .map { match in
                    Finding(
                        Location(file.path, line: paragraph.lines[words[match.index].line].number),
                        "`\(match.phrase)` draws a lesson from the sentence; end it before, or say the fact it adds"
                    )
                }
        }
    }
    
    // MARK: - Private
}
