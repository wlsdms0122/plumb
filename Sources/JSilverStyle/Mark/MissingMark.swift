//
//  MissingMark.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct MissingMark: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "missing-mark",
        sentence: """
            A type at the top of a file has the marks `Property`, `Initializer`, `Public` and `Private`, with \
            something under them or not.
            """,
        reason: """
            An empty mark says that a type has nothing of the kind. Without the mark a reader has to go through the \
            members to know.
            """,
        limitation: """
            An enum of cases with a type or an alias beside them, and an enum whose members are all static, may have \
            marks or not. That a type needs `Lifecycle` or `Test` is not found.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            /// What the reader sees first.
                            let title: String
                            init(title: String) {
                                self.title = title
                            }

                            func open() {}
                        }
                        """,
                    "Sources/App/Page/Leaf.swift": "struct Leaf {}"
                ],
                findings: [
                    Location("Sources/App/Page/Leaf.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 1)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // MARK: - Property
                            /// What the reader sees first.
                            let title: String
                        \("    ")
                            // MARK: - Initializer
                            init(title: String) {
                                self.title = title
                            }

                            // MARK: - Public
                            func open() {}
                        \("    ")
                            // MARK: - Private
                        }
                        """,
                    "Sources/App/Page/Leaf.swift": """
                        struct Leaf {
                            // MARK: - Property
                            // MARK: - Initializer
                            // MARK: - Public
                            // MARK: - Private
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          #if DEBUG
                          let width = 1
                          #endif
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 1)]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          /* In points. */
                          let width = 1
                          // swiftlint:disable:next all
                          let h = "\\(1)"

                          /** Opens
                              it. */
                          func open() {}
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 1)],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          // MARK: - Property
                          /* In points. */
                          let width = 1
                          // swiftlint:disable:next all
                          let h = "\\(1)"

                          // MARK: - Initializer
                          // MARK: - Public
                          /** Opens
                              it. */
                          func open() {}
                        \("  ")
                          // MARK: - Private
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        final class Page: Screen {
                            // MARK: - Property
                            let title = ""

                            // MARK: - Lifecycle
                            override func appear() {}
                            // MARK: - Private
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 1)],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        final class Page: Screen {
                            // MARK: - Property
                            let title = ""

                            // MARK: - Initializer
                            // MARK: - Lifecycle
                            override func appear() {}
                        \("    ")
                            // MARK: - Public
                            // MARK: - Private
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page: Screen {
                            func appear() {}
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 1)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        struct Margin {
                            let width: Int
                        }

                        // MARK: - Property
                        // MARK: - Initializer
                        // MARK: - Public
                        // MARK: - Private
                    }
                    """,
                "Sources/App/Page/Paging.swift": "protocol Paging {}",
                "Sources/App/Page/Side.swift": "enum Side {\n    case left\n    case right\n}",
                "Sources/App/Page/Spacing.swift": "enum Spacing {\n    static let narrow = 4\n}"
            ])
        ]
    )
    
    static let standard: MissingMark? = MissingMark()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        guard type.isTopLevel, case .expected = MarkUse(of: type) else { return [] }
        
        let held = Set(type.marks.map(\.name))
        let missing = MarkName.allCases.filter { !$0.isOptional && !held.contains($0.rawValue) }
        guard !missing.isEmpty else { return [] }
        
        let names = missing.map { "`\($0.rawValue)`" }.joined(separator: ", ")
        
        return [
            Finding(
                type.location,
                """
                `\(type.name)` has no mark for \(names); write `// MARK: - \(missing[0].rawValue)` and so on, empty or \
                not
                """,
                fix: MarkWriter().fix(adding: missing, to: type)
            )
        ]
    }
    
    // MARK: - Private
}
