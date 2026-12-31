//
//  FolderSize.swift
//  JSilverStyle
//
//  Created by JSilver on 12/31/26.
//

import Lint

struct FolderSize: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "folder-size",
        sentence: "A folder holds at most `limit` source files right in it.",
        reason: """
            The files of a module are of one concept, and one with this many is mostly several that were never told \
            apart. Nobody finds a file in the list, or sees which of them belong together.
            """,
        limitation: "Only sources count, and a folder outside every source root is not looked at.",
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/Leaf.swift": "struct Leaf {}",
                    "Sources/App/Page/Cover.swift": "struct Cover {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]\n[rules.folder-size]\nlimit = 2",
                findings: [Location("Sources/App/Page")]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/Leaf.swift": "struct Leaf {}",
                    "Sources/App/Page/leaf.json": "{}",
                    "Sources/App/Page/Model/Width.swift": "struct Width {}",
                    "tool/one.swift": "",
                    "tool/two.swift": "",
                    "tool/three.swift": ""
                ],
                configuration: "source_roots = [\"Sources/*\"]\n[rules.folder-size]\nlimit = 2"
            )
        ]
    )
    
    static let standard: FolderSize? = FolderSize(limit: 30)
    
    /// The most source files a folder holds right in it.
    let limit: Int
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in folder: Folder) -> [Finding] {
        guard folder.root != nil, folder.sources.count > limit else { return [] }
        
        return [
            Finding(
                Location(folder.path),
                """
                \(folder.sources.count) source files, more than \(limit); find the concepts among them, and give each \
                a folder
                """
            )
        ]
    }
    
    // MARK: - Private
}
