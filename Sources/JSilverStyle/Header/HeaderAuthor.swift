//
//  HeaderAuthor.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct HeaderAuthor: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "header-author",
        sentence: "The header of a Swift file in a source root has a line that begins with `Created by` and a name.",
        reason: "The line says whom to ask about the file, also where it is read without its history.",
        limitation: "A file can do without the line, so this is a warning. Whether the name is right is not known.",
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "//\n//  Page.swift\n//  App\n//\n\nstruct Page {}",
                    "Sources/App/Page/Side.swift": "// Created by the reader.\n\n// Created by\nenum Side {}",
                    "Sources/App/Page/Width.swift": "struct Width {}\n// Created by JSilver on 1/2/26."
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Width.swift", line: 1)
                ]
            ),
            Example(
                [
                    "Package.swift": "// swift-tools-version: 6.0\n\nimport PackageDescription",
                    "Sources/App/Page/Page.swift": """
                        //
                        //  Page.swift
                        //  App
                        //
                        //  Created by JSilver on 1/2/26.
                        //

                        struct Page {}
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: HeaderAuthor? = HeaderAuthor()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        guard file.root != nil, !hasAuthor(file) else { return [] }
        
        return [
            Finding(
                Location(file.path, line: 1),
                "the header does not say who made the file; add a line `//  Created by <name> on <date>.`"
            )
        ]
    }
    
    // MARK: - Private
    /// Whether one of the comments the file opens with, up to the first line that is none, names an author.
    private func hasAuthor(_ file: SwiftFile) -> Bool {
        var line = 1
        while case let text = file.text(ofLine: line), text.hasPrefix("//") {
            let words = text.drop { $0 == "/" }.split(whereSeparator: \.isWhitespace)
            if words.count > 2, words[0] == "Created", words[1] == "by" {
                return true
            }
            line += 1
        }
        
        return false
    }
}
