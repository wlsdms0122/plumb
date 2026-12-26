//
//  ExtensionFile.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct ExtensionFile: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "extension-file",
        sentence: "An extension of a type from another file is in a file named after both, `{Type}+{Feature}.swift`.",
        reason: """
            An extension gives a type something from outside it. The name of the file says which type and what, and \
            nobody looks for either in the file of another type.
            """,
        limitation: """
            A private extension, which cannot leave its file, and one in a script are not looked at. Nor is one in a \
            file with a test, where it helps the suite. A file may name a type inside another by either name.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}\n\nextension Int {\n    var isOdd: Bool { true }\n}",
                    "Sources/App/Page/Page+Digest.swift": "extension Page {}\n\nextension Leaf {}",
                    "Sources/App/Page/Extensions.swift": "extension [Page] {}"
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page+Digest.swift", line: 3),
                    Location("Sources/App/Page/Extensions.swift", line: 1)
                ]
            ),
            Example([
                "Sources/App/Page/Page+Digest.swift": "extension Page {}\n\nextension Page.Leaf {}",
                "Sources/App/Page/Page.Leaf+Digest.swift": "extension Page.Leaf {}",
                "Sources/App/Page/Array+Page.swift": "extension [Page] {}",
                "Sources/App/Leaf/Leaf.swift": "struct Leaf {}\n\nprivate extension Int {}",
                "Tests/AppTests/Page/PageTests.swift": """
                    struct PageTests {
                        @Test("A page opens")
                        func opens() {}
                    }

                    extension Page: @retroactive CustomTestStringConvertible {}
                    """
            ])
        ]
    )
    
    static let standard: ExtensionFile? = ExtensionFile()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in outline: SwiftOutline) -> [Finding] {
        let name = SourceName(outline.file.path)
        guard !outline.isScript, !outline.hasTests else { return [] }
        
        return outline.extensions
            .filter { written in
                let isOwn = outline.types.contains { type in
                    written.typeName == type.name || written.typeName.hasPrefix("\(type.name).")
                }
                
                return !written.isPrivate && !isOwn && (name.feature == nil || !name.isNaming(written.typeName))
            }
            .map { written in
                Finding(
                    written.location,
                    """
                    `\(written.typeName)` is extended in `\(outline.file.path.name)`; move the extension to \
                    `\(written.typeName)+{Feature}.swift`, with what it adds for the feature
                    """
                )
            }
    }
    
    // MARK: - Private
}
