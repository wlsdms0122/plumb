//
//  ValueConformance.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct ValueConformance: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "value-conformance",
        sentence: """
            That a type is `Equatable`, `Hashable`, `Comparable`, `Codable` or `CustomStringConvertible` is said by \
            its declaration, not by an extension.
            """,
        reason: """
            What makes two values equal, how one is ordered, written and shown is what the value is. An extension is \
            for what comes from outside it.
            """,
        limitation: """
            A type of another target can only be extended, and so can one that conforms under a condition. Both are \
            passed by, and so is a type that its target declares twice. An extension in the file of the type is found \
            as that, whatever it says.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {\n    let title: String\n}",
                    "Sources/App/Page/Page+Codable.swift": "extension Page: Codable {}",
                    "Sources/App/Page/Page+Text.swift": """
                        extension Page: Drawable, CustomStringConvertible {
                            var description: String { title }
                        }
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/Page+Codable.swift", line: 1),
                    Location("Sources/App/Page/Page+Text.swift", line: 1)
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page: Equatable {}",
                    "Sources/App/Page/Page+Drawable.swift": "extension Page: Drawable {}",
                    "Sources/App/Page/Leaf.swift": "struct Leaf {}\n\nextension Leaf: Equatable {}",
                    "Sources/App/Page/Stack.swift": """
                        struct Stack<Element> {}

                        extension Stack: Equatable where Element: Equatable {}
                        """,
                    "Sources/Server/Page/Page+Encodable.swift": "extension Page: Encodable {}",
                    "Sources/Server/Page/URL+Comparable.swift": "extension URL: Comparable {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: ValueConformance? = ValueConformance()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in declaration: SwiftDeclaration) -> [Finding] {
        guard let type = declaration.type, type.kind != .protocol else { return [] }
        
        return declaration.extensions.compactMap { written in
            let values = written.protocols.filter { ConformanceKind($0) == .value }
            guard
                !values.isEmpty, !written.isConditional,
                written.file.root == type.file.root, written.file.path != type.file.path
            else { return nil }
            
            return Finding(
                written.location,
                """
                an extension makes `\(declaration.name)` \(values.joined(separator: ", ")); write that on the \
                declaration of `\(declaration.name)`, and what it takes in the body
                """
            )
        }
    }
    
    // MARK: - Private
}
