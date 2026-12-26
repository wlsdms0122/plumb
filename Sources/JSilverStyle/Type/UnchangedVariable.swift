//
//  UnchangedVariable.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct UnchangedVariable: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "unchanged-variable",
        sentence: "A stored property that nothing changes after its first value is a `let`.",
        reason: "A `var` says that the value will be another one later. Whoever reads it looks for where.",
        limitation: """
            A property is taken for changed where a file calls a method on it, or changes anything else of its name. \
            One with a private setter is looked for in its file alone, any other in the whole repository. One that is \
            public can be changed from outside of that and is passed by, and so is one that a protocol from there may \
            ask for, one with an attribute, an observer or a `lazy`, and one that decoding may give a value. An \
            optional that begins as `nil` is changed by its first value. What a macro makes, a private property that \
            a class in another file overrides, and what reading a value may change in it are not seen, so this is a \
            warning.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": "struct Page {\n    var title: String\n    var width = 1\n}",
                    "Sources/App/Page/Leaf.swift": "let page = Page(title: \"\", width: 2)\nprint(page.title)"
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 2)]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        final class Page {
                            private var width = 1
                            public private(set) var title: String
                            private(set) static var count = 0

                            init(title: String) {
                                self.title = title
                            }

                            func area(_ height: Int) -> Int { width * height }
                        }
                        """,
                    "Sources/App/Book/Book.swift": "func open(_ book: Book) {\n    book.width = 2\n}"
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 4)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page: Titled {
                        var title: String
                        var width: Int
                        var shadow: Int?
                        public var height: Int
                    }
                    """,
                "Sources/App/Page/Titled.swift": "protocol Titled {\n    var title: String { get set }\n}",
                "Sources/App/Page/Leaf.swift": "func widen(_ page: inout Page) {\n    page.width += 1\n}",
                "Sources/App/Book/Book.swift": "class Book {\n    var side = 1\n    var spine = 1\n}",
                "Sources/App/Book/Novel.swift": """
                    final class Novel: Book {
                        override var spine: Int { 2 }

                        override init() {
                            super.init()
                            side = 2
                        }
                    }
                    """
            ]),
            Example([
                "Sources/App/Page/Page.swift": """
                    final class Page {
                        private var width = 1
                        private var lines: [String] = []
                        private var title: String
                        private var isOpen: Bool?
                        private var observer: NSObjectProtocol?
                        private var height = 1 { didSet { print(height) } }
                        private var size = Size()

                        init(title: String) {
                            self.title = title
                            if title.isEmpty {
                                self.title = "None"
                            }
                            observer = center.addObserver { [weak self] _ in self?.turn() }
                        }

                        func turn() {
                            width += 1
                            lines.append("turned")
                            size.width = 2
                        }
                    }
                    """,
                "Sources/App/Page/Leaf.swift": """
                    private struct Leaf {
                        private var version = 1
                    }

                    extension Leaf: Codable {}
                    """,
                "Sources/App/Page/Side.swift": "private struct Leaf {}",
                "Sources/App/Page/Sheet.swift": """
                    class Sheet {
                        fileprivate var width = 1
                    }

                    final class WideSheet: Sheet {
                        override init() {
                            super.init()
                            width = 2
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: UnchangedVariable? = UnchangedVariable()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in usage: SwiftMemberUsage) -> [Finding] {
        guard isPossibleConstant(usage.member), !usage.isChanged, !usage.isReplaced, isSettledHere(usage) else {
            return []
        }
        
        return [Finding(usage.location, "nothing changes `\(usage.name)` after its first value; make it a `let`")]
    }
    
    // MARK: - Private
    /// Whether `member` is a stored `var` without an observer or a modifier that no `let` has, as `lazy` and `weak`.
    private func isPossibleConstant(_ member: SwiftMember) -> Bool {
        guard
            member.kind == .storedProperty, let variable = member.declaration.as(VariableDeclSyntax.self),
            variable.bindingSpecifier.tokenKind == .keyword(.var), variable.bindings.first?.accessorBlock == nil
        else { return false }
        
        return variable.modifiers.allSatisfy(isPlain)
    }
    
    private func isPlain(_ modifier: DeclModifierSyntax) -> Bool {
        let access: [TokenKind] = [
            .keyword(.private), .keyword(.fileprivate), .keyword(.internal), .keyword(.package), .keyword(.public)
        ]
        
        return access.contains(modifier.name.tokenKind)
            || modifier.detail == nil && [.keyword(.static), .keyword(.final)].contains(modifier.name.tokenKind)
    }
    
    /// Whether nothing outside the repository can change it or ask that it can be changed.
    private func isSettledHere(_ usage: SwiftMemberUsage) -> Bool {
        usage.member.modifiers.isSetterPrivate
            || !usage.member.modifiers.isPublic && !usage.isPossibleRequirement
    }
}
