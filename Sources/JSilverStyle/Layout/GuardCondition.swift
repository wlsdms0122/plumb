//
//  GuardCondition.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct GuardCondition: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "guard-condition",
        sentence: "A condition of a `guard` that begins a line begins four spaces further in than the `guard`.",
        reason: """
            A step in says that the line is part of the guard. Lined up under the first condition it is as far in as \
            the words before that one are long, and moves when they change.
            """,
        limitation: """
            The lines after the first of one condition are not looked at, nor is a `guard` in a string literal.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        func open(_ name: String?) {
                            guard let name,
                                  let page = find(
                                      name
                                  )
                            else { return }
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 3)],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        func open(_ name: String?) {
                            guard let name,
                                let page = find(
                                    name
                                )
                            else { return }
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        func open(_ name: String?) {
                          guard let name,
                                /* It is
                                   open. */
                                // swiftlint:disable:next all
                                name.contains(where: {
                        #if DEBUG
                                  $0 == "a"
                        #endif
                                })
                          else { return }
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 6)],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        func open(_ name: String?) {
                          guard let name,
                              /* It is
                                 open. */
                              // swiftlint:disable:next all
                              name.contains(where: {
                        #if DEBUG
                                $0 == "a"
                        #endif
                              })
                          else { return }
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Leaf.swift": """
                    let text = \"""
                        \\({
                            guard let name,
                                  name.isOpen else { return 0 }
                            return 1
                        }())
                        \"""
                    """,
                "Sources/App/Page/Page.swift": """
                    func open(_ name: String?) {
                        guard
                            let name,
                            !name.isEmpty
                        else { return }
                        if let page = find(name),
                           page.isOpen {
                            page.close()
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: GuardCondition? = GuardCondition()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let guide = IndentationGuide(file: file)
        
        return file.nodes(GuardStmtSyntax.self).filter { node in
            file.startsLine(node) && !guide.isInsideString(node)
        }.flatMap { node in
            let width = guide.width(of: node) + IndentationGuide.step
            
            // The `filter` of a syntax collection takes what it keeps out of the tree, and its places with it.
            return Array(node.conditions)
                .filter { file.startsLine($0) && !guide.isIndented($0, by: width) }
                .map { condition in
                    Finding(
                        file.location(of: condition),
                        "the condition begins \(guide.width(of: condition)) in; begin it with \(width) spaces",
                        fix: Fix(guide.edits(moving: condition, to: width))
                    )
                }
        }
    }
    
    // MARK: - Private
}
