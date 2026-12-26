//
//  TypePlural.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct TypePlural: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "type-plural",
        sentence: "The name of a type is not a plural.",
        reason: """
            A value of the type is one thing, and a plural reads as an array of them. What the places that hold one \
            call it is mostly its name.
            """,
        limitation: """
            A type that is a set of names by nature is rightly a plural. It is known to be one where it conforms to \
            something called a `Key` or a `Set`, as `CodingKey` and `OptionSet` are, so this is a warning. A command \
            is named after what is typed and is not looked at, nor is an acronym at the end of a name, as in `TLS`. A \
            plural is told by its last letters.
            """,
        severity: .warning,
        examples: [
            Example(
                ["Sources/App/Page/Pages.swift": "struct Pages {\n    let folder: String\n}"],
                findings: [Location("Sources/App/Page/Pages.swift", line: 1)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        enum CodingKeys: CodingKey { case leaves }
                        struct Edges: OptionSet { let rawValue: Int }
                        enum Status { case open }

                        let leaves: [String]
                    }

                    struct PageSettings {}
                    struct PageDNS {}
                    struct ListPages: ParsableCommand {}
                    """,
                "Tests/AppTests/Page/PageTests.swift": "struct PageTests {}"
            ])
        ]
    )
    
    static let standard: TypePlural? = TypePlural()
    
    /// The words that end as a plural does and name one thing.
    private static let singulars: Set<String> = [
        "alias", "analytics", "atlas", "bias", "canvas", "chaos", "credentials", "gas", "graphics", "lens", "metrics",
        "news", "options", "physics", "preferences", "series", "settings", "species", "statistics", "stats"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in name: SwiftName) -> [Finding] {
        guard
            [.struct, .class, .enum, .actor, .protocol].contains(name.kind),
            !name.inheritedTypes.contains(where: isPluralByNature),
            let word = name.words.last, isPlural(word),
            name.text.suffix(word.count) != word.uppercased()
        else { return [] }
        
        return [
            Finding(name.location, "`\(name.text)` reads as many and is one type; name it after what a value of it is")
        ]
    }
    
    // MARK: - Private
    private func isPluralByNature(_ inheritedType: String) -> Bool {
        ["Key", "Set", "Command"].contains { inheritedType.hasSuffix($0) }
    }
    
    private func isPlural(_ word: String) -> Bool {
        // A suite is named after its subject and `Tests`.
        guard word.count > 2, word.hasSuffix("s"), word != "tests", !Self.singulars.contains(word) else { return false }
        
        return !["ss", "us", "is"].contains { word.hasSuffix($0) }
    }
}
