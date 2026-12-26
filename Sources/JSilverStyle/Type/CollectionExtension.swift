//
//  CollectionExtension.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct CollectionExtension: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "collection-extension",
        sentence: "A collection of a type of the repository is not extended with what the collection means.",
        reason: """
            A list that has rules of its own is a concept that goes about without a name. As a type it has a place for \
            them, and nobody hands over a list that is not one.
            """,
        limitation: """
            Whether what is added is a rule of the concept is not known, so this is a warning. One that has the \
            collection conform to a protocol is passed by.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {}",
                    "Sources/App/Page/Array+Page.swift": """
                        extension Array where Element == Page {
                            var cover: Page? { first }
                        }

                        extension [String: Page] {}
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/Array+Page.swift", line: 1),
                    Location("Sources/App/Page/Array+Page.swift", line: 5)
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page: Drawable {}",
                    "Sources/App/Page/Drawable.swift": "protocol Drawable {}",
                    "Sources/App/Page/Array+Drawable.swift": "extension Array: Drawable where Element: Drawable {}",
                    "Sources/App/Page/Array+Split.swift": """
                        extension Array {
                            func pages(of size: Int) -> [Page] { [] }
                        }
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: CollectionExtension? = CollectionExtension()
    
    private static let collections: Set<String> = [
        "Array", "ArraySlice", "ContiguousArray", "Set", "Dictionary", "Sequence", "Collection",
        "BidirectionalCollection", "RandomAccessCollection", "MutableCollection", "RangeReplaceableCollection"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in declaration: SwiftDeclaration) -> [Finding] {
        guard declaration.type == nil, Self.collections.contains(declaration.name) else { return [] }
        
        return declaration.extensions.compactMap { written in
            let elements = written.constraintNames.filter { declaration.namedTypes[$0] != nil }.sorted()
            guard !written.isPrivate, written.protocols.isEmpty, let element = elements.first else { return nil }
            
            return Finding(
                written.location,
                """
                `\(declaration.name)` of `\(element)` is given a meaning of its own here; if the collection is a \
                concept, make it a type that holds one
                """
            )
        }
    }
    
    // MARK: - Private
}
