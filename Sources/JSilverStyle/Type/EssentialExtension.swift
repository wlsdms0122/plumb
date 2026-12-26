//
//  EssentialExtension.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct EssentialExtension: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "essential-extension",
        sentence: "An extension in the module of its type brings in something that the type does not know.",
        reason: """
            An extension is where a type takes on something from outside it. One that is made of what the type already \
            knows is a part of the type that was cut off, for the length of a file or for the look of it.
            """,
        limitation: """
            What is outside is told by the names of types and by imports. A function called, or a type inferred, is \
            not seen, so what comes from outside through those alone is found too, and that is why this is a warning. \
            An error thrown, and the plain types of the standard library, count for nothing from outside. One in the \
            file of its type is not looked at.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {\n    let start: Point\n    let end: Point\n}",
                    "Sources/App/Page/Page+Size.swift": """
                        extension Page {
                            var width: Double { end.x - start.x }

                            func middle() throws -> Point {
                                guard width > 0 else { throw PageError.empty }

                                return Point(x: width / 2)
                            }
                        }
                        """,
                    "Sources/App/Page/PageError.swift": "enum PageError: Error {\n    case empty\n}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Page/Page+Size.swift", line: 1)]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page<Item> {\n    enum Side {\n        case front\n    }\n}",
                    "Sources/App/Page/Page+Turn.swift": """
                        extension Page {
                            @discardableResult
                            func turn(to item: Item) -> Side { .front }
                        }
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [Location("Sources/App/Page/Page+Turn.swift", line: 1)]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {\n    let title: String\n}",
                    "Sources/App/Page/Page+Drawable.swift": "extension Page: Drawable {\n    func draw() {}\n}",
                    "Sources/App/Page/Page+Screen.swift": "extension Page {\n    init(_ screen: Screen) {}\n}",
                    "Sources/App/Page/Page+Digest.swift": """
                        import CryptoKit

                        extension Page {
                            var digest: String { hash(title) }
                        }
                        """,
                    "Sources/App/Print/Model/Extension/Page+Print.swift": """
                        extension Page {
                            var printed: String { title }
                        }
                        """
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: EssentialExtension? = EssentialExtension()
    
    /// The types of the standard library that any type is made of.
    private static let plainTypes: Set<String> = [
        "Any", "AnyObject", "Array", "ArraySlice", "Bool", "Character", "Dictionary", "Double", "Float", "Int", "Int32",
        "Int64", "Never", "Optional", "Range", "ClosedRange", "Result", "Self", "Set", "String", "Substring", "UInt",
        "UInt8", "UInt16", "UInt32", "UInt64", "Void", "Error", "Sendable", "Equatable", "Hashable", "Comparable",
        "Sequence", "Collection"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in declaration: SwiftDeclaration) -> [Finding] {
        guard let type = declaration.type else { return [] }
        
        let known = type.typeNames.union(type.declaredTypeNames).union(Self.plainTypes)
            .union(declaration.name.split(separator: ".").map(String.init))
        
        return declaration.extensions.compactMap { written in
            guard
                !written.isPrivate, written.protocols.isEmpty, isInModule(written, of: type),
                written.file.imports.subtracting(type.file.imports).isSubset(of: ["Foundation"])
            else { return nil }
            
            let outside = written.typeNames.subtracting(known).filter { name in
                declaration.namedTypes[name].map { !$0.isError && !isInside($0, declaration) } ?? true
            }
            guard outside.isEmpty else { return nil }
            
            return Finding(
                written.location,
                """
                nothing here is from outside `\(declaration.name)`; put it in \
                \(type.kind == .protocol ? "the file of the protocol" : "the declaration"), or in a type of its own if \
                it is the work of another
                """
            )
        }
    }
    
    // MARK: - Private
    /// Whether `type` is one in that of `declaration`, by an extension or not.
    private func isInside(_ type: SwiftType, _ declaration: SwiftDeclaration) -> Bool {
        type.fullName?.hasPrefix("\(declaration.name).") == true
    }
    
    /// Whether the two are in files of one module. No module is inside another, so the folder of one holds the other's.
    private func isInModule(_ written: SwiftExtension, of type: SwiftType) -> Bool {
        guard
            written.file.root == type.file.root, written.file.path != type.file.path,
            let folder = written.file.path.parent, let home = type.file.path.parent
        else { return false }
        
        return folder.isUnder(home) || home.isUnder(folder)
    }
}
