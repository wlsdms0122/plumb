//
//  SharedInstance.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct SharedInstance: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "shared-instance",
        sentence: "No type keeps an instance for everyone to use.",
        reason: """
            Whoever reaches for a shared instance depends on it, and no signature says so. Made once where the program \
            is put together and handed down, it can be another one in a test.
            """,
        limitation: """
            Found are an actor, or a class with a variable, that keeps one of itself, and what a static property named \
            `shared` is made with. One that there can only be one of may be right, so this is a warning. An extension \
            is not looked at.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Log/Log.swift": "actor Log {\n    static let main = Log()\n}",
                    "Sources/App/Page/Page.swift": "enum Page {\n    static let shared: any Pager = Book()\n}",
                    "Sources/App/Page/Desk.swift": """
                        actor Desk {
                            #if DEBUG
                            static var main: Desk?
                            #endif
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Log/Log.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Desk.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Margin.swift": "struct Margin {\n    static let standard = Margin(width: 8)\n}",
                "Sources/App/Page/Table.swift": """
                    final class Table {
                        static let empty = Table(rows: [])
                        static let shared = "the name of a table everyone reads"

                        let rows: [String]
                    }
                    """
            ])
        ]
    )
    
    static let standard: SharedInstance? = SharedInstance()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        let variables = type.ownMembers.compactMap { $0.declaration.as(VariableDeclSyntax.self) }
        let canChange = type.kind == .actor || type.kind == .class && variables.contains(where: isInstanceVariable)
        
        return variables
            .filter { $0.modifiers.isStatic && !isTaskLocal($0) }
            .flatMap(\.storedBindings)
            .filter { isMadeAsShared($0) || canChange && isOwnInstance($0, of: type) }
            .map { binding in
                Finding(
                    type.file.location(of: binding),
                    """
                    `\(type.name).\(name(of: binding))` is one instance for everyone; make it where the program is put \
                    together and hand it down
                    """
                )
            }
    }
    
    // MARK: - Private
    private func name(of binding: PatternBindingSyntax) -> String {
        binding.pattern.trimmedDescription
    }
    
    /// Whether an instance has it and it can change. An object with none such is a value, like a constant.
    private func isInstanceVariable(_ variable: VariableDeclSyntax) -> Bool {
        variable.bindingSpecifier.tokenKind == .keyword(.var)
            && !variable.modifiers.isStatic
            && !variable.storedBindings.isEmpty
    }
    
    /// Whether each task may have another one.
    private func isTaskLocal(_ variable: VariableDeclSyntax) -> Bool {
        variable.attributes.attribute(named: "TaskLocal") != nil
    }
    
    private func isMadeAsShared(_ binding: PatternBindingSyntax) -> Bool {
        name(of: binding) == "shared" && binding.initializer?.value.is(FunctionCallExprSyntax.self) == true
    }
    
    private func isOwnInstance(_ binding: PatternBindingSyntax, of type: SwiftType) -> Bool {
        let annotation = binding.typeAnnotation?.type
        let written = annotation?.as(OptionalTypeSyntax.self)?.wrappedType.name
            ?? annotation?.as(ImplicitlyUnwrappedOptionalTypeSyntax.self)?.wrappedType.name
            ?? annotation?.name
        let called = binding.initializer?.value.as(FunctionCallExprSyntax.self)?.calledExpression.trimmedDescription
        
        return [written, called].compactMap(\.self).contains { [type.name, "Self"].contains($0) }
    }
}
