//
//  SuiteName.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct SuiteName: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "suite-name",
        sentence: "A suite is named after what it tests, with `Tests` at the end.",
        reason: "The name says which type is held to something here, and finds its tests from the type.",
        limitation: """
            Whether what comes before `Tests` is what the suite tests is not looked at, nor is the name of a suite \
            inside another type.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        import Testing

                        struct PageSuite {
                            @Test("A page opens")
                            func opens() {}
                        }
                        """,
                    "Tests/AppTests/Page/Tests.swift": "@Suite(\"Page\")\nstruct Tests {}",
                    "Tests/AppTests/Leaf/LeafSuite.swift": """
                        struct LeafSuite {
                            struct Turn {
                                @Test("A leaf turns")
                                func turns() {}
                            }
                        }
                        """
                ],
                findings: [
                    Location("Tests/AppTests/Leaf/LeafSuite.swift", line: 1),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 3),
                    Location("Tests/AppTests/Page/Tests.swift", line: 2)
                ]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    import Testing

                    @Suite("Page")
                    struct PageTests {
                        @Suite("Turning a page")
                        struct Turn {
                            @Test("A page turns")
                            func turns() {}
                        }
                    }

                    struct PageFixture {
                        func opens() {}
                    }
                    """
            ])
        ]
    )
    
    static let standard: SuiteName? = SuiteName()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in suite: SwiftSuite) -> [Finding] {
        let name = suite.type.name
        guard suite.type.isTopLevel, !name.hasSuffix("Tests") || name == "Tests" else { return [] }
        
        return [Finding(suite.type.location, "`\(name)` is a suite; name it after what it tests, `<Subject>Tests`")]
    }
    
    // MARK: - Private
}
