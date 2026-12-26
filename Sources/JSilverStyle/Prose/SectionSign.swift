//
//  SectionSign.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct SectionSign: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "section-sign",
        sentence: "No text has a section sign.",
        reason: "Nobody says it aloud or types it. The word and the number say the same: rule 7.1.",
        limitation: """
            One right beside a quotation mark, a backtick, a slash, a bar or a square bracket is a value that code \
            handles and is passed over, and so is one with nothing but space around it in quotation marks. A text kept \
            from somebody else is not told apart; make an exception for its file, or ignore it.
            """,
        severity: .error,
        examples: [
            Example(
                ["README.md": "# App\n\nThe order is that of \u{A7}4.2 and \u{A7} 5.\n"],
                findings: [Location("README.md", line: 3)]
            ),
            Example([
                "README.md": "# App\n\nThe order is that of rule 4.2.\n",
                "Sources/App/Page/Page.swift": "let glyphs = \"\u{A7}\u{B1}\"\n"
            ])
        ]
    )
    
    static let standard: SectionSign? = SectionSign()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: File) -> [Finding] {
        MarkFinder("\u{A7}").lines(in: file).map { line in
            Finding(Location(file.path, line: line), "a section sign; write the word for it, as in rule 7.1")
        }
    }
    
    // MARK: - Private
}
