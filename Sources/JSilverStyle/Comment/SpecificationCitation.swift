//
//  SpecificationCitation.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct SpecificationCitation: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "specification-citation",
        sentence: """
            Nothing names a specification by its number, `prefix` and digits, but the specification and its \
            conformance cases, which are in `folders`.
            """,
        reason: """
            The code is the whole program, not the implementation of one specification. That it holds to all of them \
            is taken for granted, so a number tells the reader nothing about the code.
            """,
        limitation: "A specification named in words, or by a link without its number, is not found.",
        severity: .error,
        examples: [
            Example(
                [
                    "README.md": "# App\n\nThe order is that of APP-12.",
                    "Sources/App/Page/Page.swift": "/// See APP-3.\nstruct Page {}"
                ],
                configuration: """
                    [rules.specification-citation]
                    prefix = "APP"
                    folders = ["spec"]
                    """,
                findings: [
                    Location("README.md", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 1)
                ]
            ),
            Example(
                [
                    "README.md": "# App\n\nSee SNAPP-12, APP-x and APP-3b.",
                    "spec/APP-3/SPEC.md": "# APP-3\n\nIt replaces APP-1.",
                    "test/conformance/page/case.json": "{ \"about\": \"APP-3\" }"
                ],
                configuration: """
                    [rules.specification-citation]
                    prefix = "APP"
                    folders = ["spec", "test/conformance"]
                    """
            )
        ]
    )
    
    /// The prefix is the repository's own.
    static let standard: SpecificationCitation? = nil
    
    /// What the number comes after: `APP` in `APP-12`.
    let prefix: String
    /// The folders of the specification and of its conformance cases.
    let folders: [Path]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: File) -> [Finding] {
        guard file.text?.contains("\(prefix)-") == true, !folders.contains(where: file.path.isUnder) else { return [] }
        
        return file.lines.enumerated().compactMap { index, line in
            citation(in: line).map { citation in
                Finding(
                    Location(file.path, line: index + 1),
                    "it names \(citation); say what holds here in its own words"
                )
            }
        }
    }
    
    // MARK: - Private
    private func citation(in line: Substring) -> String? {
        var rest = line
        while let match = rest.firstRange(of: "\(prefix)-") {
            let number = rest[match.upperBound...].prefix { $0.isASCII && $0.isNumber }
            let after = rest[number.endIndex...].first
            let before = line[..<match.lowerBound].last
            if !number.isEmpty, !isWord(before), !isWord(after) {
                return "\(prefix)-\(number)"
            }
            rest = rest[match.upperBound...]
        }
        
        return nil
    }
    
    private func isWord(_ character: Character?) -> Bool {
        character.map { $0.isLetter || $0.isNumber || $0 == "_" } ?? false
    }
}
