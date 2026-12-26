//
//  DocumentPointer.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct DocumentPointer: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "document-pointer",
        sentence: "A comment does not point to a document of the repository by its path or by the number of a section.",
        reason: """
            Documents are moved, split and numbered anew, and no comment goes along. The fact itself, said here in a \
            line, stays true as long as the code does.
            """,
        limitation: """
            It looks for a name that ends with `.md` and for a number with a period in it after `section`. One \
            without, as in `section 2`, may be that of a list on a screen. Where the code of the file names such files \
            too, they are what it is about, and nothing is found. A standard published elsewhere keeps its numbers, so \
            a section of one is passed over.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        /// Laid out as `document/design-system.md` says.
                        struct Page {
                            /// The order is that of section 4.2.
                            let sides: [Int]
                            /// 순서는 4.2절을 따른다.
                            let order: [Int]
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 5)
                ]
            ),
            Example([
                "Sources/App/Note/Note.swift": """
                    /// Read from `note/README.md`.
                    struct Note {
                        let name = "README.md"
                    }
                    """,
                "Sources/App/Page/Page.swift": """
                    /// Escaped as RFC 9110 has it in section 5.6.
                    struct Page {
                        /// The section that is 2.5 points wide, above section 0.
                        let margin: Int
                        /// Every `<name>.md` is a page, written as in `section 2`.
                        let name: String
                    }
                    """
            ])
        ]
    )
    
    static let standard: DocumentPointer? = DocumentPointer()
    
    private static let standards: Set<String> = [
        "RFC", "ISO", "IEC", "IEEE", "ECMA", "ECMA-262", "ITU", "W3C", "WHATWG", "Unicode", "UAX", "UTS", "SMPTE",
        "CommonMark"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        let documents = file.comments.map { document(in: $0.texts) }
        let isAboutDocuments = documents.contains { $0 != nil } && isAboutDocuments(file)
        
        return zip(file.comments, documents).compactMap { comment, document in
            let pointer = (isAboutDocuments ? nil : document)
                ?? section(in: comment.texts).flatMap { namesStandard(comment.texts) ? nil : $0 }
            
            return pointer.map { name, line in
                Finding(
                    Location(file.path, line: comment.line + line),
                    "it points to \(name), which moves without it; say the fact itself here, or nothing"
                )
            }
        }
    }
    
    // MARK: - Private
    /// Whether the code of `file` works with documents, so that its comments name them too.
    private func isAboutDocuments(_ file: SourceFile) -> Bool {
        file.text.ranges(of: ".md").count
            > file.comments.flatMap(\.lines).map { $0.ranges(of: ".md").count }.reduce(0, +)
    }
    
    private func namesStandard(_ lines: [String]) -> Bool {
        lines.contains { line in
            line.split { !$0.isLetter && !$0.isNumber && $0 != "-" }.map(String.init)
                .contains(where: Self.standards.contains)
        }
    }
    
    /// The first path of a document in `lines`, and the line it is on.
    private func document(in lines: [String]) -> (name: String, line: Int)? {
        for (index, line) in lines.enumerated() {
            if let name = line.split(whereSeparator: \.isWhitespace).lazy.compactMap(document).first {
                return (name, index)
            }
        }
        
        return nil
    }
    
    /// The path `word` is of a document, an address and a pattern for paths aside.
    private func document(_ word: Substring) -> String? {
        let start = word.drop { !$0.isLetter && !$0.isNumber && !"./<*{".contains($0) }
        guard
            let end = start.firstRange(of: ".md"),
            start[end.upperBound...].first.map({ !$0.isLetter && !$0.isNumber }) ?? true,
            !start.contains("://"), !start.contains(where: "<*{".contains)
        else { return nil }
        
        return "`\(start[..<end.upperBound])`"
    }
    
    /// The first section that `lines` name by its number, `section 4.2` or `4.2절`, and the line it is on.
    private func section(in lines: [String]) -> (name: String, line: Int)? {
        let words = WordReader().words(in: lines)
        for (index, word) in words.enumerated() {
            let number = word.text.prefix { $0.isASCII && $0.isNumber || $0 == "." }
            let rest = word.text.dropFirst(number.count)
            guard !number.isEmpty else { continue }
            
            if rest.hasPrefix("절") {
                return ("\(number)절", word.line)
            }
            let isOfSection = index > 0 && ["section", "sections"].contains(words[index - 1].text.lowercased())
            if rest.isEmpty, number.contains("."), isOfSection {
                return ("section \(number)", word.line)
            }
        }
        
        return nil
    }
}
