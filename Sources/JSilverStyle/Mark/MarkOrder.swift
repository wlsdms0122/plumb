//
//  MarkOrder.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct MarkOrder: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "mark-order",
        sentence: """
            The marks of a type are `Property`, `Initializer`, `Lifecycle`, `Test`, `Public` and `Private`, in that \
            order, each once.
            """,
        reason: "Every type is read the same way: what it holds, how it is made, what it offers, how it does it.",
        limitation: """
            It reads the marks, not whether a member is under the right one. An extension is not looked at, nor is a \
            type that has marks for nothing.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // MARK: - Property
                            let title: String

                            // MARK: - Public
                            func open() {}

                            // MARK: - Initializer
                            // MARK: - Helper
                            // MARK: - Public
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 8),
                    Location("Sources/App/Page/Page.swift", line: 9),
                    Location("Sources/App/Page/Page.swift", line: 10)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        enum State {
                            // MARK: - Public
                        }

                        // MARK: - Property
                        let help = \"""
                            // MARK: - Private
                            \"""

                        // MARK: - Initializer
                        // MARK: - Lifecycle
                        // MARK: - Public
                        // MARK: - Private
                    }
                    """,
                "Sources/App/Page/Paging.swift": "protocol Paging {\n    // MARK: - Event\n    func open()\n}"
            ])
        ]
    )
    
    static let standard: MarkOrder? = MarkOrder()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        guard !MarkUse(of: type).isNeedless else { return [] }
        
        let order = MarkName.allCases.map(\.rawValue)
        var last: (place: Int, name: String)?
        
        return type.marks.compactMap { mark in
            guard let place = order.firstIndex(of: mark.name) else {
                return finding(mark, in: type, "`\(mark.name)` is not a mark; use \(order.joined(separator: ", "))")
            }
            guard let previous = last, place <= previous.place else {
                last = (place, mark.name)
                return nil
            }
            
            return place == previous.place
                ? finding(mark, in: type, "`\(mark.name)` is marked twice in `\(type.name)`; put the two together")
                : finding(mark, in: type, "`\(mark.name)` comes before `\(previous.name)` in `\(type.name)`")
        }
    }
    
    // MARK: - Private
    private func finding(_ mark: Mark, in type: SwiftType, _ message: String) -> Finding {
        Finding(Location(type.file.path, line: mark.line), message)
    }
}
