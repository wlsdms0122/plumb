//
//  LineLength.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct LineLength: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "line-length",
        sentence: "A line has no more than `limit` characters.",
        reason: "A line is read in one look. One that runs on hides its end, and mostly does more than one thing.",
        limitation: """
            A long line may read best as it is, so this is a warning. A line of a text in quotes counts as any other, \
            though breaking it may change the text. One with a word that does not fit in any case, such as an address, \
            is passed over.
            """,
        severity: .warning,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "let width = 1\nlet area = width * height // of a page"],
                configuration: "[rules.line-length]\nlimit = 30",
                findings: [Location("Sources/App/Page/Page.swift", line: 2)]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        // https://example.com/a/page/of/its/own
                        let height = 1 // déjà vu café
                        """
                ],
                configuration: "[rules.line-length]\nlimit = 30"
            )
        ]
    )
    
    static let standard: LineLength? = LineLength(limit: 120)
    
    /// The most characters a line has, the white space it begins with included.
    let limit: Int
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        lines(of: file.text).enumerated().compactMap { index, line in
            // No character is less than a byte.
            guard line.utf8.count > limit, line.count > limit, canBreak(line) else { return nil }
            
            return Finding(
                Location(file.path, line: index + 1),
                "\(line.count) characters; break the line, or say it in \(limit) or fewer"
            )
        }
    }
    
    // MARK: - Private
    /// The lines of `text` without what ends them.
    private func lines(of text: String) -> [Substring] {
        text.utf8.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).map { bytes in
            let line = Substring(bytes)
            
            return line.last == "\r" ? line.dropLast() : line
        }
    }
    
    /// Whether every word of `line` fits where the line begins.
    private func canBreak(_ line: Substring) -> Bool {
        let indentation = line.prefix(while: \.isWhitespace).count
        
        return line.split(whereSeparator: \.isWhitespace).allSatisfy { indentation + $0.count <= limit }
    }
}
