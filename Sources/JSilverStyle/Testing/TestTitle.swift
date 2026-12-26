//
//  TestTitle.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct TestTitle: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-title",
        sentence: "`@Test` is given one line that says what holds.",
        reason: """
            The line is the contract the test keeps, and what a report shows when it is broken. The name of a function \
            is too short to say it.
            """,
        limitation: "What the line says, and in which language, is not looked at.",
        severity: .error,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test
                            func opens() {}

                            @Test(.timeLimit(.minutes(1)))
                            func turns() {}

                            @Test("")
                            func closes() {}

                            @Test("A page folds\\nand opens")
                            func folds() {}
                        }
                        """
                ],
                findings: [
                    Location("Tests/AppTests/Page/PageTests.swift", line: 3),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 6),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 9),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 12)
                ]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    struct PageTests {
                        @Test("A page opens at each size", arguments: [1, 2])
                        func opens(size: Int) {}

                        @Test(
                            \"""
                            A page that is long to tell of \\
                            is still told in one line
                            \""",
                            .timeLimit(.minutes(1))
                        )
                        func turns() {}
                    }
                    """
            ])
        ]
    )
    
    static let standard: TestTitle? = TestTitle()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in test: SwiftTest) -> [Finding] {
        guard let title = test.title, title.contains(where: { !$0.isWhitespace }) else {
            return [Finding(test.location, "`\(test.name)` does not say what holds; say it, `@Test(\"A page opens\")`")]
        }
        
        return title.contains(where: \.isNewline)
            ? [Finding(test.location, "what `\(test.name)` says holds is more than a line; say it in one")]
            : []
    }
    
    // MARK: - Private
}
