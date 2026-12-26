//
//  WideAccess.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct WideAccess: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "wide-access",
        sentence: "A member that only its own type names is private.",
        reason: """
            What is not private is what the type offers. A member that nobody outside takes up is how the type does \
            its work, and shown as an offer it is read, and kept, for nothing.
            """,
        limitation: """
            It looks for the name anywhere else in the repository, whatever it means there, so a member whose name is \
            used for something else is not found. Neither is one that is public, one that nothing names at all, a \
            stored property that an initializer made for the type takes, and one of a type that inherits from outside \
            the repository, which may be what asks for it.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page: Equatable {
                            func turn() { fold(by: 1) }

                            func fold(by count: Int) {}
                        }
                        """,
                    "Sources/App/Leaf/Leaf.swift": "func open(_ page: Page) {\n    page.turn()\n}"
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 4)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page: Drawable {
                        let title: String

                        func draw() { fold() }

                        func fold() { draw() }

                        func close() {}

                        private func turn() { turn() }
                    }
                    """,
                "Sources/App/Page/Side.swift": """
                    struct Side: CustomStringConvertible {
                        var description: String { "side" }

                        private func show() { print(description) }
                    }
                    """,
                "Sources/App/Page/Sheet.swift": "class Sheet: NSView {\n    func layout() { layout() }\n}",
                "Sources/App/Page/Drawable.swift": "protocol Drawable {\n    func draw()\n    func fold()\n}"
            ])
        ]
    )
    
    static let standard: WideAccess? = WideAccess()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in usage: SwiftMemberUsage) -> [Finding] {
        let modifiers = usage.member.modifiers
        guard
            usage.isNamedInside, !usage.isNamedOutside, !modifiers.isPrivate, !modifiers.isPublic,
            !usage.type.isPrivate, !usage.isPossibleRequirement, !isMain(usage), !isGiven(usage)
        else { return [] }
        
        return [Finding(usage.location, "nothing but `\(usage.type.name)` names `\(usage.name)`; make it private")]
    }
    
    // MARK: - Private
    /// Whether it is where a program begins, which the system calls.
    private func isMain(_ usage: SwiftMemberUsage) -> Bool {
        usage.name == "main" && usage.member.kind == .function
    }
    
    /// Whether the type is made by an initializer that takes its stored properties, and is as private as they are.
    private func isGiven(_ usage: SwiftMemberUsage) -> Bool {
        usage.type.kind == .struct
            && usage.member.kind == .storedProperty
            && !usage.member.modifiers.isStatic
            && !usage.type.ownMembers.contains { $0.kind == .initializer }
    }
}
