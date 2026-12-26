//
//  ExtensionFeatureName.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct ExtensionFeatureName: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "extension-feature-name",
        sentence: "What a file `{Type}+{Feature}.swift` calls its feature says what is added: it is no `Extension`.",
        reason: """
            An extension is there for one thing from outside the type. A name that fits any extension says that nobody \
            asked what this one is for, and the next thing without a place goes there too.
            """,
        limitation: "A feature of that very name, as a helper process, is found too.",
        severity: .warning,
        examples: [
            Example(
                ["Sources/App/Text/String+Extension.swift": "extension String {}"],
                findings: [Location("Sources/App/Text/String+Extension.swift")]
            ),
            Example([
                "Sources/App/Text/String+Width.swift": "extension String {}",
                "Sources/App/Text/Extension.swift": "struct Extension {}"
            ])
        ]
    )
    
    static let standard: ExtensionFeatureName? = ExtensionFeatureName()
    
    /// The names that say nothing of what is added.
    private static let emptyNames: Set<String> = [
        "Extension", "Extensions", "Helper", "Helpers", "Utility", "Utilities", "Util", "Utils", "Additions",
        "Convenience", "Common", "Misc", "Private", "Internal", "Public"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let name = SourceName(file.path)
        guard let feature = name.feature, Self.emptyNames.contains(feature) else { return [] }
        
        return [Finding(
            Location(file.path),
            "`\(feature)` does not say what `\(name.type)` is given here; name the file after that"
        )]
    }
    
    // MARK: - Private
}
