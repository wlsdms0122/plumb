//
//  TestSectionMerge.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct TestSectionMerge: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-section-merge",
        sentence: "Given, When and Then each have a comment of their own in a test.",
        reason: """
            Each has its own work. Under a comment for two of them what is done and what has to hold are one \
            expression, and the reader has to take them apart.
            """,
        limitation: """
            In a test of one expression the two may be hard to part, so this is a warning. A result can be held first: \
            `let result = Result { try sut.open() }`.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test("A closed page does not turn")
                            func refusesToTurn() {
                                // Given
                                let sut = Page(isOpen: false)

                                // When / Then
                                #expect(throws: PageError.self) { try sut.turn() }
                            }
                        }
                        """
                ],
                findings: [Location("Tests/AppTests/Page/PageTests.swift", line: 7)]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    struct PageTests {
                        @Test("A closed page does not turn")
                        func refusesToTurn() {
                            // Given
                            let sut = Page(isOpen: false)

                            // When it is closed, Then is not reached.
                            let result = Result { try sut.turn() }

                            // Then
                            #expect(throws: PageError.self) { try result.get() }
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: TestSectionMerge? = TestSectionMerge()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in test: SwiftTest) -> [Finding] {
        test.comments.flatMap { comment in
            comment.texts.enumerated().compactMap { index, text in
                let names = TestSectionName.names(openedBy: text).map(\.rawValue)
                guard names.count > 1 else { return nil }
                
                return Finding(
                    Location(test.file.path, line: comment.line + index),
                    "\(names.joined(separator: " and ")) share a comment; give each its own, and its own work"
                )
            }
        }
    }
    
    // MARK: - Private
}
