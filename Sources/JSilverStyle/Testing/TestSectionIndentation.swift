//
//  TestSectionIndentation.swift
//  JSilverStyle
//
//  Created by JSilver on 12/25/26.
//

import Lint
import LintSwift

struct TestSectionIndentation: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-section-indentation",
        sentence: "The comment that opens a section of a test begins as far in as the code right under it.",
        reason: "One that begins further out reads as part of the block around the code it is about.",
        limitation: """
            One with a blank line, a comment, a closing bracket or a line of an `#if` right under it is not looked at, \
            nor is one between `/*` and `*/`.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test("쪽 🙂 opens")
                            func opens() async throws {
                                try await withPage { sut in
                                // Given
                                // When: it is
                                    // opened
                                    sut.open()

                                        // Then
                                    #expect(sut.isOpen)
                                }
                            }
                        }
                        """
                ],
                findings: [
                    Location("Tests/AppTests/Page/PageTests.swift", line: 5),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 10)
                ],
                fixed: [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test("쪽 🙂 opens")
                            func opens() async throws {
                                try await withPage { sut in
                                    // Given
                                    // When: it is
                                    // opened
                                    sut.open()

                                    // Then
                                    #expect(sut.isOpen)
                                }
                            }
                        }
                        """
                ]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    struct PageTests {
                        @Test("A page opens")
                        func opens() {
                            // Given
                            let sut = Page()

                        // When

                            sut.open() // Then
                                .wait()

                            do {
                            // the page is open
                                try sut.turn()
                            // Then
                            }
                            // Then
                    #if DEBUG
                            #expect(sut.isOpen)
                    #endif
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: TestSectionIndentation? = TestSectionIndentation()
    
    /// What a line begins with that a section is not about.
    private static let others = ["//", "/*", ")", "]", "}", "#if", "#else", "#endif"]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in test: SwiftTest) -> [Finding] {
        let file = test.file
        let guide = IndentationGuide(file: file)
        
        return test.comments.compactMap { comment in
            let lines = comment.line ..< comment.line + comment.lines.count
            let code = file.text(ofLine: lines.upperBound).drop(while: \.isWhitespace)
            guard
                comment.texts.first.map({ TestSectionName.names(openedBy: $0).isEmpty }) == false,
                file.text(ofLine: comment.line).drop(while: \.isWhitespace).hasPrefix("//"),
                !code.isEmpty, !Self.others.contains(where: code.hasPrefix)
            else { return nil }
            
            let width = guide.width(ofLine: lines.upperBound)
            let strays = lines.filter { guide.width(ofLine: $0) != width }
            guard let stray = strays.first else { return nil }
            
            return Finding(
                Location(file.path, line: stray),
                "it begins \(guide.width(ofLine: stray)) in; begin it with \(width) spaces, as the code under it does",
                fix: Fix(strays.compactMap { guide.edit(indenting: $0, by: width) })
            )
        }
    }
    
    // MARK: - Private
}
