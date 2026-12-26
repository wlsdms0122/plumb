//
//  FileName.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct FileName: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "file-name",
        sentence: "A file that declares a type at its top has the name of the type.",
        reason: "The name of a file is how a type is looked for.",
        limitation: "A `main.swift` and a script are named after what they do, and are not looked at.",
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Sheet.swift": "import Foundation\n\nstruct Page {}",
                    "Sources/App/Page/Page+Leaf.swift": "extension Page {}\n\nstruct Leaf {}"
                ],
                findings: [
                    Location("Sources/App/Page/Sheet.swift", line: 3),
                    Location("Sources/App/Page/Page+Leaf.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": "struct Leaf {}\n\nstruct Page {}",
                "Sources/App/Page/Page+Leaf.swift": "extension Page {\n    struct Leaf {}\n}",
                "Sources/App/Page/print.swift": "func print(_ page: Page) {}",
                "Sources/App/main.swift": "struct App {}",
                "tool/draw.swift": "struct Pen {}\n\nprint(Pen())"
            ])
        ]
    )
    
    static let standard: FileName? = FileName()
    
    // MARK: - Initializer
    // MARK: - Public
    /// One for the first type alone: the others have to leave the file whatever its name.
    func findings(in outline: SwiftOutline) -> [Finding] {
        let name = SourceName(outline.file.path)
        guard
            let first = outline.types.first, !outline.isScript,
            name.feature != nil || !outline.types.contains(where: { $0.name == name.type })
        else { return [] }
        
        return [Finding(
            first.location,
            name.feature == nil
                ? "`\(first.name)` is in `\(outline.file.path.name)`; name the file `\(first.name).swift`"
                : "`\(first.name)` is in a file of an extension; move it to `\(first.name).swift`"
        )]
    }
    
    // MARK: - Private
}
