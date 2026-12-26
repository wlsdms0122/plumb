//
//  DeinitializerLast.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct DeinitializerLast: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "deinitializer-last",
        sentence: "A deinitializer is the last thing in its type, below `Private` and what is there.",
        reason: "A type is read from how it is made to how it works. How it ends is read when all of that is known.",
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        final class Page {
                            // MARK: - Property
                            // MARK: - Initializer
                            init() {}

                            deinit {}

                            // MARK: - Public
                            // MARK: - Private
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/Page.swift", line: 6)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    final class Page {
                        final class Leaf {
                            deinit {}
                        }

                        // MARK: - Property
                        // MARK: - Initializer
                        // MARK: - Public
                        // MARK: - Private
                        private func close() {}

                        deinit { close() }
                    }
                    """
            ])
        ]
    )
    
    static let standard: DeinitializerLast? = DeinitializerLast()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        let last = max(type.ownMembers.last?.line ?? 0, type.marks.last?.line ?? 0)
        
        return type.ownMembers.filter { $0.kind == .deinitializer && $0.line < last }.map { member in
            Finding(
                Location(type.file.path, line: member.line),
                "more of `\(type.name)` follows its `deinit`; move it to the end of the type"
            )
        }
    }
    
    // MARK: - Private
}
