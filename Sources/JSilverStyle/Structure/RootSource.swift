//
//  RootSource.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct RootSource: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "root-source",
        sentence: "A source root holds folders alone, and every source is in one of them.",
        reason: """
            The root is the whole unit and no concept of it. A source right in it says of itself only that it is \
            somewhere in the unit, though it is the one of a concept as much as any other.
            """,
        limitation: """
            It cannot tell a source that has to stand in the root. One that does is named under `[[exceptions]]` in \
            `plumb.toml`, with the reason.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/App.swift": "struct App {}",
                    "Sources/App/Page/Page.swift": "struct Page {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/App.swift")]
            ),
            Example(
                [
                    "Package.swift": "let name = \"App\"",
                    "Sources/App/App/App.swift": "struct App {}",
                    "Sources/App/Info.plist": "<plist/>"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: RootSource? = RootSource()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in folder: Folder) -> [Finding] {
        guard folder.path == folder.root else { return [] }
        
        return folder.sources.map { source in
            Finding(
                Location(source),
                """
                it is right in the source root `\(folder.path.name)`; put it in the folder of the concept it is of, or \
                in `Support` where it is what tests share
                """
            )
        }
    }
    
    // MARK: - Private
}
