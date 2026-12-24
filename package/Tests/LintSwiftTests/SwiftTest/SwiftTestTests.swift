//
//  SwiftTestTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
@testable import LintSwift

@Suite("SwiftTest")
struct SwiftTestTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A test is a function with the attribute, in a type or not, by the string it is given")
    func readsTests() {
        // Given
        let text = """
            @Test("A page opens", arguments: [1])
            func opens(size: Int) {}

            extension PageTests {
                #if DEBUG
                @Testing.Test(.disabled("Later"))
                func `default`() {}
                #endif

                @MainActor @Test(\"""
                    A page \\
                    turns
                    \""")
                func turns() {}

                @Testable
                func helps() {}
            }
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "PageTests.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftTest.self)
        
        // Then
        #expect(sut.map(\.name) == ["opens", "default", "turns"])
        #expect(sut.map(\.title) == ["A page opens", nil, "A page turns"])
        #expect(sut.map(\.location.line) == [2, 7, 14])
    }
    
    @Test("The comments of a test are those of its body, at their lines")
    func readsBodyComments() {
        // Given
        let text = """
            // Before
            @Test("A page opens") // Beside
            func opens() { // Given
                // When
                run { /* Then */ }
                // Last
            }
            // After
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "PageTests.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftTest.self)
        
        // Then
        #expect(sut.flatMap(\.comments).flatMap(\.texts) == ["Given", "When", "Then", "Last"])
        #expect(sut.flatMap(\.comments).map(\.line) == [3, 4, 5, 6])
    }
    
    // MARK: - Public
    // MARK: - Private
}
