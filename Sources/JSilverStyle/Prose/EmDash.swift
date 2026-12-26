//
//  EmDash.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct EmDash: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "em-dash",
        sentence: "No text has an em dash.",
        reason: """
            It joins what a period, a colon or a comma would have told apart, and leaves the reader to work out how \
            the two belong together. It is also the first mark people know the prose of a machine by.
            """,
        limitation: """
            One right beside a quotation mark, a backtick, a slash, a bar or a square bracket is a value that code \
            handles and is passed over, and so is one with nothing but space around it in quotation marks. A text kept \
            from somebody else is not told apart; make an exception for its file, or ignore it.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "README.md": "# App\n\nA page \u{2014} one side of a leaf \u{2014} is turned.\n",
                    "Sources/App/Page/Page.swift": """
                        /// A side\u{2014}or two.
                        let text = "Gone \u{2014} try again"
                        """,
                    "Sources/App/Page/Side.swift": "// Between \"one\" \u{2014} \"two\".\n"
                ],
                findings: [
                    Location("README.md", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Side.swift", line: 1)
                ]
            ),
            Example([
                "README.md": "# App\n\nPages 3\u{2013}5 are well-made - and `\u{2014}` stands for none.\n",
                "Sources/App/Page/Page.swift": "let none = \"\u{2014}\"\nlet parts = text.split(\" \u{2014} \")\n"
            ])
        ]
    )
    
    static let standard: EmDash? = EmDash()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: File) -> [Finding] {
        MarkFinder("\u{2014}").lines(in: file).map { line in
            Finding(
                Location(file.path, line: line),
                "an em dash; end the sentence there, or use a colon, a comma or parentheses"
            )
        }
    }
    
    // MARK: - Private
}
