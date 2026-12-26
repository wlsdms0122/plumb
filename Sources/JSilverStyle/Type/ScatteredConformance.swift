//
//  ScatteredConformance.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct ScatteredConformance: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "scattered-conformance",
        sentence: "The extensions that have types conform to one protocol are in one module.",
        reason: """
            Each of them says how a type does what the protocol is about. Side by side they are read as one thing, and \
            the types stay free of it.
            """,
        limitation: """
            Only a protocol of the same source root is looked at, and only conformances by extension in a file of its \
            own: one in the file of a type is what the type is.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Traversal/Traversable.swift": "/// Visited in order.\nprotocol Traversable {}",
                    "Sources/App/Page/Page+Traversable.swift": "extension Page: Traversable {}",
                    "Sources/App/Leaf/Model/Extension/Leaf+Traversable.swift": "extension Leaf: Traversable {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Traversal/Traversable.swift", line: 2)]
            ),
            Example(
                [
                    "Sources/App/Traversal/Traversable.swift": "protocol Traversable {}",
                    "Sources/App/Traversal/Traverser+Traversable.swift": "extension Traverser: Traversable {}",
                    "Sources/App/Traversal/Model/Extension/Page+Traversable.swift": "extension Page: Traversable {}",
                    "Sources/App/Leaf/Leaf.swift": "struct Leaf: Traversable {}",
                    "Sources/App/Sheet/Sheet.swift": "struct Sheet {}\n\nextension Sheet: Traversable {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: ScatteredConformance? = ScatteredConformance()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in declaration: SwiftDeclaration) -> [Finding] {
        guard let type = declaration.type, type.kind == .protocol, type.file.root != nil else { return [] }
        
        let folders = declaration.conformances
            .filter { $0.file.root == type.file.root && SourceName($0.file.path).isExtension }
            .compactMap(\.file.path.parent)
        // Of the folders of one module the outermost stands for it.
        let modules = Set(folders).filter { folder in !folders.contains { folder.isInside($0) } }.sorted()
        guard modules.count > 1 else { return [] }
        
        let places = modules.map { "`\($0)`" }.joined(separator: ", ")
        
        return [Finding(
            type.location,
            """
            extensions have types conform to `\(declaration.name)` in \(places); put them together, in the module of \
            `\(declaration.name)` or in one for them
            """
        )]
    }
    
    // MARK: - Private
}
