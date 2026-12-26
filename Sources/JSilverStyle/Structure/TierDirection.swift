//
//  TierDirection.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct TierDirection: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "tier-direction",
        sentence: "Of folders side by side that are named in `tier_folders`, none reaches one that is named after it.",
        reason: """
            A tier is made of those below it. One that reaches up cannot be understood, or used, without what is \
            built on it.
            """,
        limitation: """
            In Swift a tier reaches another by naming a type it declares at the top of a file. A function called, a \
            member used or a type inferred is not seen, nor is a name that two files declare. A folder that is not in \
            `tier_folders` is passed by, and so is what reaches a tier through it.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Core/Text/Text.swift": "struct Text {\n    let page: Page\n    let next: Page\n}",
                    "Sources/App/Service/Page/Page.swift": "struct Page {\n    let text: Text\n}"
                ],
                configuration: """
                    source_roots = ["Sources/*"]

                    [rules.tier-direction]
                    tier_folders = ["Core", "Service"]
                    """,
                findings: [Location("Sources/App/Core/Text/Text.swift", line: 2)]
            ),
            Example(
                [
                    "Sources/App/AppError/AppError.swift": "enum AppError {\n    case page(Page)\n}",
                    "Sources/App/Core/Text/Text.swift": "/// What a `Page` shows.\nstruct Text {}",
                    "Sources/App/Service/Page/Page.swift": "struct Page {\n    let text: Text\n    let leaf: Leaf\n}",
                    "Sources/App/Service/Leaf/Leaf.swift": "struct Leaf {}"
                ],
                configuration: """
                    source_roots = ["Sources/*"]

                    [rules.tier-direction]
                    tier_folders = ["Core", "Service"]
                    """
            )
        ]
    )
    
    /// Whether a unit has tiers, and which, is the repository's own.
    static let standard: TierDirection? = nil
    
    /// The names of the folders, the lowest first.
    let tierFolders: [String]
    
    // MARK: - Initializer
    // MARK: - Public
    /// One for each type that a file names, at the first place it does.
    func findings(in modules: ModuleGraph) -> [Finding] {
        modules.dependencies.flatMap { dependency -> [Finding] in
            let source = dependency.source.name
            let target = dependency.target.name
            guard
                let lower = tierFolders.firstIndex(of: source),
                let upper = tierFolders.firstIndex(of: target),
                lower < upper
            else { return [] }
            
            // The uses are by path and line, so the first of each name in a file comes first.
            var seen: [Path: Set<String>] = [:]
            
            return dependency.uses
                .filter { seen[$0.path, default: []].insert($0.name).inserted }
                .map { use in
                    Finding(
                        Location(use.path, line: use.line),
                        """
                        `\(source)` is below `\(target)` and names its `\(use.name)`; take what it needs as a value \
                        or a protocol of its own, or move one of the two
                        """
                    )
                }
        }
    }
    
    // MARK: - Private
}
