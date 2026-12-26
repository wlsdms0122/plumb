//
//  StaticBehavior.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct StaticBehavior: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "static-behavior",
        sentence: "A type that does something does it as an instance, not as a set of static functions.",
        reason: """
            What could be done another way is a concept, and a concept has an owner that can be handed another. A \
            static function ties each caller to one way of doing it, pure or not.
            """,
        limitation: """
            Found is a type of static members alone, with a function among them. Whether another way would make sense \
            is not for a rule to tell, so this is a warning. A type that conforms to something, or is `@main`, may \
            have to be so and is passed by, and so is one of the tests, which is what they are made with.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Text/Keyword.swift": """
                        enum Keyword {
                            static let limit = 8
                            static func extract(from text: String) -> [String] { [] }
                        }
                        """
                ],
                findings: [Location("Sources/App/Text/Keyword.swift", line: 1)]
            ),
            Example(
                [
                    "Sources/App/Text/Width.swift": """
                        enum Width {
                            #if DEBUG
                            static func width(of text: String) -> Int { text.count }
                            #endif
                        }
                        """
                ],
                findings: [Location("Sources/App/Text/Width.swift", line: 1)]
            ),
            Example([
                "Sources/App/Text/KeywordExtractor.swift": """
                    struct KeywordExtractor {
                        static let limit = 8
                        static func standard() -> KeywordExtractor { KeywordExtractor() }

                        func extract(from text: String) -> [String] { [] }
                    }
                    """,
                "Sources/App/Text/Limit.swift": "enum Limit {\n    static let words = 8\n}",
                "Sources/App/Text/Case.swift": """
                    enum Case {
                        case upper
                        static func of(_ text: String) -> Case { .upper }
                    }
                    """,
                "Sources/App/App.swift": "@main\nenum App {\n    static func main() {}\n}",
                "Tests/AppTests/Support/Sample.swift": "enum Sample {\n    static func text() -> String { \"\" }\n}"
            ])
        ]
    )
    
    static let standard: StaticBehavior? = StaticBehavior()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        let members = type.ownMembers.map(\.declaration)
        guard
            let group = type.declaration.asProtocol(DeclGroupSyntax.self),
            !type.file.isTest,
            type.kind != .protocol,
            // What inherits something may be asked for a static member by it.
            type.inheritedTypes.allSatisfy({ $0 == "Sendable" }),
            group.attributes.attribute(named: "main") == nil,
            members.allSatisfy(isOfType),
            case let functions = members.compactMap({ $0.as(FunctionDeclSyntax.self) }),
            !functions.isEmpty
        else { return [] }
        
        return [
            Finding(
                type.location,
                """
                `\(type.name)` has static functions alone (\(functions.count)); make it a struct with methods, and \
                let whoever calls them hold one
                """
            )
        ]
    }
    
    // MARK: - Private
    /// Whether `member` needs no instance: it is static, or it is a type.
    private func isOfType(_ member: DeclSyntax) -> Bool {
        if let function = member.as(FunctionDeclSyntax.self) {
            return function.modifiers.isStatic
        }
        if let variable = member.as(VariableDeclSyntax.self) {
            return variable.modifiers.isStatic
        }
        
        return member.asProtocol(DeclGroupSyntax.self) != nil || member.is(TypeAliasDeclSyntax.self)
    }
}
