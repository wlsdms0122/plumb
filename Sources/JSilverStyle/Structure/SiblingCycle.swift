//
//  SiblingCycle.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

struct SiblingCycle: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "sibling-cycle",
        sentence: "Modules side by side do not reach one another in a circle.",
        reason: """
            One module may use all of another beside it, but not the other way around as well. In a circle none of \
            them can be read, or changed, without the rest.
            """,
        limitation: """
            In Swift a module reaches another by naming a type it declares at the top of a file. A function called, \
            a member used or a type inferred is not seen, nor is a name that two files declare, or one that a type \
            around it has for a member of its own. The members of a class from outside the repository are not known, \
            so in one that inherits from it a name of theirs is taken for a type here of the same name.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Format/Format.swift": "struct Format {\n    let refusal: Refusal\n}",
                    "Sources/App/Refusal/Refusal.swift": "struct Refusal {\n\n    let format: Format\n}",
                    "Sources/App/Page/Page.swift": "struct Page {\n    let format: Format\n}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Format/Format.swift", line: 2),
                    Location("Sources/App/Refusal/Refusal.swift", line: 3)
                ]
            ),
            Example(
                [
                    "Sources/App/Format/Format.swift": "struct Format {\n    let refusal: Refusal\n}",
                    "Sources/App/Refusal/Refusal.swift": "/// What a `Format` throws.\nstruct Refusal {}",
                    "Sources/App/Page/Page.swift": "struct Page {\n    let format: Format\n    let refusal: Refusal\n}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: SiblingCycle? = SiblingCycle()
    
    // MARK: - Initializer
    // MARK: - Public
    /// One for each dependency in a circle, so that an exception for one does not hide the next module to join.
    func findings(in modules: ModuleGraph) -> [Finding] {
        let circles = modules.graph.stronglyConnectedComponents.filter { $0.count > 1 }
        
        return modules.dependencies.compactMap { dependency in
            guard
                let circle = circles.first(where: { $0.contains(dependency.source) && $0.contains(dependency.target) }),
                let use = dependency.uses.first
            else { return nil }
            
            return Finding(
                Location(use.path, line: use.line),
                """
                `\(dependency.source.name)` names `\(use.name)` of `\(dependency.target.name)`, which reaches it \
                back; the circle is \(circle.map(\.name).joined(separator: ", "))
                """
            )
        }
    }
    
    // MARK: - Private
}
