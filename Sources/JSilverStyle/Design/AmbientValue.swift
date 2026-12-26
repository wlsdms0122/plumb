//
//  AmbientValue.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct AmbientValue: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "ambient-value",
        sentence: "No value is found in the surroundings, in a `static var` or a `@TaskLocal`.",
        reason: """
            Code that looks a value up does not say what it depends on. Which value answers is settled by when it is \
            asked, and being right today is then luck and not a property of the code.
            """,
        limitation: """
            One kept only to save working it out again may be right, so this is a warning. A variable at the top of a \
            file is not found, nor is a computed property that looks something up.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        enum Page {
                            @TaskLocal static var current: Int?
                            nonisolated(unsafe) private static var count = 0
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    protocol Leaf {
                        static var name: String { get }
                    }

                    struct Page: Leaf {
                        static let limit = 3
                        static var name: String { "page" }

                        var count = 0
                    }
                    """
            ])
        ]
    )
    
    static let standard: AmbientValue? = AmbientValue()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.tree.tokens(viewMode: .sourceAccurate)
            .filter { $0.tokenKind == .keyword(.var) }
            .compactMap { $0.parent?.as(VariableDeclSyntax.self) }
            .filter(\.modifiers.isStatic)
            .flatMap { variable in
                variable.storedBindings.map { binding in
                    Finding(file.location(of: binding), message(for: binding, in: variable))
                }
            }
    }
    
    // MARK: - Private
    private func message(for binding: PatternBindingSyntax, in variable: VariableDeclSyntax) -> String {
        let name = binding.pattern.trimmedDescription
        
        return variable.attributes.attribute(named: "TaskLocal") != nil
            ? "`\(name)` is found in the task and no signature says so; hand it down from where it is known"
            : "`\(name)` is one variable for the whole process; let an instance hold it, or make it a `let`"
    }
}
