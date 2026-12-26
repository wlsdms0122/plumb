//
//  LiteralConformance.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct LiteralConformance: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "literal-conformance",
        sentence: "That a type is written as a literal is said by an extension in a file `{Type}+Literal.swift`.",
        reason: """
            A literal is a convenience of writing the value in Swift. It comes from outside the type, which is whole \
            without it.
            """,
        limitation: """
            A type that is private cannot be extended in another file, and a class may have to take the literal in its \
            declaration. A number and a set are written as literals by what they are. All of these are passed by.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page: Equatable, ExpressibleByStringLiteral {
                            init(stringLiteral value: String) {}
                        }
                        """,
                    "Sources/App/Page/Leaf+Text.swift": "extension Leaf: ExpressibleByStringLiteral {}"
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Leaf+Text.swift", line: 1)
                ]
            ),
            Example([
                "Sources/App/Page/Page+Literal.swift": "extension Page: ExpressibleByStringLiteral {}",
                "Sources/App/Page/Side.swift": "private struct Side {}\n\nextension Side: ExpressibleByNilLiteral {}",
                "Sources/App/Page/Page+Argument.swift": "extension Page: ExpressibleByArgument {}",
                "Sources/App/Page/Name.swift": "protocol Name: ExpressibleByStringLiteral {}",
                "Sources/App/Page/Width.swift": "struct Width: SignedNumeric, ExpressibleByIntegerLiteral {}"
            ])
        ]
    )
    
    static let standard: LiteralConformance? = LiteralConformance()
    
    /// The protocols that ask for a literal themselves.
    private static let literalProtocols: Set<String> = [
        "Numeric", "SignedNumeric", "BinaryInteger", "SignedInteger", "UnsignedInteger", "FixedWidthInteger",
        "FloatingPoint", "BinaryFloatingPoint", "SetAlgebra", "OptionSet", "StringProtocol"
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in outline: SwiftOutline) -> [Finding] {
        let isLiteralFile = SourceName(outline.file.path).feature == "Literal"
        let types = outline.types + outline.nestedTypes
        let declared = types
            .filter { !$0.isPrivate && [.struct, .enum].contains($0.kind) }
            .filter { $0.inheritedTypes.contains(where: isLiteral) }
            .filter { Self.literalProtocols.isDisjoint(with: $0.inheritedTypes) }
            .map { finding(at: $0.location, $0.fullName ?? $0.name) }
        let extended = outline.extensions
            .filter { !isLiteralFile && $0.protocols.contains(where: isLiteral) }
            .filter { written in !types.contains { $0.isPrivate && $0.fullName == written.typeName } }
            .map { finding(at: $0.location, $0.typeName) }
        
        return declared + extended
    }
    
    // MARK: - Private
    private func isLiteral(_ name: String) -> Bool {
        ConformanceKind(name) == .literal
    }
    
    private func finding(at location: Location, _ name: String) -> Finding {
        Finding(location, "`\(name)` is made a literal here; do that in an extension in `\(name)+Literal.swift`")
    }
}
