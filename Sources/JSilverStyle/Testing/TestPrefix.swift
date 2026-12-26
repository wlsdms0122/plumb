//
//  TestPrefix.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct TestPrefix: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-prefix",
        sentence: "The name of a test does not begin with `test`.",
        reason: "`@Test` says that it is a test. The name is left to say what happens.",
        severity: .error,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test("A page opens once")
                            func testOpensOnce() {}

                            @Test("A page is read from a URL")
                            func testURLIsRead() {}

                            @Test("A page closes")
                            func test_closes() {}

                            @Test("A page turns back")
                            func testTurnBack() { turnBack() }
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
                        @Test("A testament is a page")
                        func testamentIsPage() {}

                        func testPage() {}
                    }
                    """
            ])
        ]
    )
    
    static let standard: TestPrefix? = TestPrefix()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in test: SwiftTest) -> [Finding] {
        guard test.name.hasPrefix("test") else { return [] }
        
        let rest = test.name.dropFirst("test".count)
        guard rest.first?.isLowercase != true else { return [] }
        
        let advice = name(from: rest).map { "call it `\($0)`" } ?? "name it by what happens"
        
        return [Finding(test.location, "`\(test.name)` begins with `test`, which `@Test` says; \(advice)")]
    }
    
    // MARK: - Private
    /// `rest` as a name by itself, or none where it is not one. Where it begins with two capitals, as `AURL` does, the
    /// first word cannot be told.
    private func name(from rest: Substring) -> String? {
        // No keyword has a capital inside it.
        guard
            rest.first?.isUppercase == true, rest.dropFirst().first?.isUppercase == false,
            rest.dropFirst().contains(where: \.isUppercase), !rest.hasPrefix("That"),
            rest.allSatisfy({ $0.isLetter || $0.isNumber })
        else { return nil }
        
        return rest.prefix(1).lowercased() + rest.dropFirst()
    }
}
