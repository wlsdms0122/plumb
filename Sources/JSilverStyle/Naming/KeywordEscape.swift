//
//  KeywordEscape.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct KeywordEscape: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "keyword-escape",
        sentence: "A name that is a keyword is written between backticks, not with a `_` after it.",
        reason: "The backticks leave the name as it is. With a `_` it is another name, at every place that uses it.",
        limitation: "A name that is misspelled to be no keyword, as `klass` is, is not found.",
        severity: .error,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "func pages(where where_: String) {}"],
                findings: [Location("Sources/App/Page/Page.swift", line: 1)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    func pages(where `where`: String) {}
                    let _default = 1
                    let page_ = 1
                    """
            ])
        ]
    )
    
    static let standard: KeywordEscape? = KeywordEscape()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in name: SwiftName) -> [Finding] {
        guard
            name.text.hasSuffix("_"), !name.isInherited,
            let keyword = SwiftKeyword(String(name.text.dropLast()))
        else { return [] }
        
        return [
            Finding(name.location, "`\(name.text)` goes around a keyword; write `\(keyword.text)` between backticks")
        ]
    }
    
    // MARK: - Private
}
