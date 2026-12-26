//
//  OldForm.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct OldForm: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "old-form",
        sentence: "No code is kept for data in a form that is no longer written.",
        reason: """
            Such code loses its reason with time, and nobody dares to take it out. Data in an old form is written anew \
            once, and the code knows the newest form alone.
            """,
        limitation: """
            It is known by a declaration with `legacy` in its name, and one with another name is not found. A name \
            taken from outside may have the word, so this is a warning.
            """,
        severity: .warning,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "func open(_ file: File) {\n    let isLegacy = file.version < 2\n}"],
                findings: [Location("Sources/App/Page/Page.swift", line: 2)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    /// The legacy form is refused.
                    func open(_ file: File) throws {
                        guard file.version == 2 else { throw PageError.version(file.version) }

                        driver.start(.legacyInput)
                    }
                    """
            ])
        ]
    )
    
    static let standard: OldForm? = OldForm()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SourceFile) -> [Finding] {
        file.declarations.filter { $0.name.lowercased().contains("legacy") }.map { declaration in
            Finding(
                Location(file.path, line: declaration.line),
                "`\(declaration.name)` is for a form no longer written; take it out and write the old data anew"
            )
        }
    }
    
    // MARK: - Private
}
