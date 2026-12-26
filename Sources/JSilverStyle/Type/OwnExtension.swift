//
//  OwnExtension.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct OwnExtension: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "own-extension",
        sentence: "A file does not extend a type that it declares, but for what the declaration cannot hold.",
        reason: """
            An extension gives a type something from outside it. What a type is made of is in its declaration, and \
            cutting that into blocks only parts what is read together.
            """,
        limitation: """
            The declaration cannot hold what a protocol does by default, what a type has under a `where`, nor that it \
            conforms to something under a condition: a `where`, an `#if` or an `@available`. Those are passed by, and \
            so is one that makes the type a literal alone, which has a file of its own to go to.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            struct Leaf {}
                        }

                        private extension Page {
                            func turn() {}
                        }

                        extension Page.Leaf: Drawable {
                            func draw() {}
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ]
            ),
            Example([
                "Sources/App/Page/Drawable.swift": """
                    protocol Drawable {
                        func draw()
                    }

                    extension Drawable {
                        func draw() {}
                    }
                    """,
                "Sources/App/Page/Stack.swift": """
                    struct Stack<Element> {}

                    extension Stack: Sendable where Element: Sendable {}
                    extension Stack: Equatable where Element: Equatable {}
                    extension Stack: Copyable where Element: Copyable {}
                    extension Stack: Drawable where Element: Drawable {}
                    extension Stack where Element == Int {
                        var sum: Int { 0 }
                    }
                    """,
                "Sources/App/Page/Page+Drawable.swift": "extension Page: Drawable {}",
                "Sources/App/Page/Name.swift": "struct Name {}\n\nextension Name: ExpressibleByStringInterpolation {}"
            ])
        ]
    )
    
    static let standard: OwnExtension? = OwnExtension()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in outline: SwiftOutline) -> [Finding] {
        let types = outline.types + outline.nestedTypes
        
        return outline.extensions.compactMap { written in
            guard
                types.contains(where: { $0.fullName == written.typeName }),
                !types.contains(where: { $0.fullName == written.typeName && $0.kind == .protocol }),
                !isBeyondDeclaration(written)
            else { return nil }
            
            return Finding(written.location, message(for: written))
        }
    }
    
    // MARK: - Private
    /// Whether the declaration of the type is not where to say what `written` says.
    private func isBeyondDeclaration(_ written: SwiftExtension) -> Bool {
        guard !written.protocols.isEmpty else { return written.declaration.genericWhereClause != nil }
        
        return written.isConditional || written.protocols.allSatisfy { ConformanceKind($0) == .literal }
    }
    
    private func message(for written: SwiftExtension) -> String {
        let name = written.typeName
        guard !written.protocols.isEmpty else {
            return """
                `\(name)` is extended in the file that declares it; put what is here in the declaration, or in a type \
                of its own if it is the work of another
                """
        }
        
        let protocols = written.protocols.joined(separator: ", ")
        let isValue = written.protocols.allSatisfy { ConformanceKind($0) == .value }
        let place = isValue
            ? "on the declaration"
            : "on the declaration, or in `\(name)+{Feature}.swift` if it is from outside"
        
        return "`\(name)` is extended in the file that declares it; put \(protocols) \(place)"
    }
}
