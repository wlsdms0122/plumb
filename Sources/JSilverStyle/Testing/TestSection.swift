//
//  TestSection.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct TestSection: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-section",
        sentence: "The body of a test has the comments `// Given`, `// When` and `// Then`, first met in that order.",
        reason: """
            What is there, what is done and what has to hold are read apart, in every test the same way. A section \
            with nothing in it says that there is nothing.
            """,
        limitation: """
            What stands under each is not looked at. A comment that begins with one of the words for another reason is \
            taken for it.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test("A page is open")
                            func isOpen() {
                                // When
                                let sut = Page()

                                // Then
                                #expect(sut.isOpen)
                            }

                            @Test("A page has no title")
                            func hasNoTitle() {
                                // When
                                // Given
                                let sut = Page()

                                // Then
                                #expect(sut.title == nil)
                            }
                        }
                        """
                ],
                findings: [
                    Location("Tests/AppTests/Page/PageTests.swift", line: 3),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 12)
                ]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    struct PageTests {
                        @Test("A page is open")
                        func isOpen() {
                            // Given
                            let sut = Page()

                            // When
                            // Then
                            #expect(sut.isOpen)
                        }

                        @Test("A page closes and opens again")
                        func reopens() {
                            // Given: a page as it is made
                            let sut = Page()

                            // When
                            sut.close()

                            // Then
                            #expect(!sut.isOpen)

                            // When
                            sut.open()

                            // Then
                            #expect(sut.isOpen)
                        }

                        @Test("A page has a width")
                        func hasWidth() {
                            // Given, When, Then
                            #expect(Page().width > 0)
                        }

                        func close(_ page: Page) {}
                    }
                    """
            ])
        ]
    )
    
    static let standard: TestSection? = TestSection()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in test: SwiftTest) -> [Finding] {
        let met = test.comments.flatMap(\.texts).flatMap(TestSectionName.names(openedBy:))
        let missing = TestSectionName.allCases.filter { !met.contains($0) }
        guard missing.isEmpty else {
            let names = missing.map { "`// \($0.rawValue)`" }.joined(separator: ", ")
            
            return [Finding(test.location, "`\(test.name)` has no \(names); mark each part, an empty one too")]
        }
        
        let order = TestSectionName.allCases.compactMap(met.firstIndex)
        
        return order == order.sorted()
            ? []
            : [Finding(test.location, "the sections of `\(test.name)` are out of order; put Given, When, Then")]
    }
    
    // MARK: - Private
}
