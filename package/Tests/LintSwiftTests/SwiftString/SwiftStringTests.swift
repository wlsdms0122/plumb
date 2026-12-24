//
//  SwiftStringTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
import LintSwift

@Suite("SwiftString")
struct SwiftStringTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A literal knows what it is handed to where it is an argument by itself", arguments: [
        ("@Test(\"a\") func b() {}", "Test nil 0"),
        ("#expect(b, \"a\")", "expect nil 1"),
        ("Issue.record(\"a\")", "Issue.record nil 0"),
        ("b(c: \"a\")", "b c 0"),
        ("b(\"a\" + c)", "none"),
        ("b([\"a\"])", "none"),
        ("let b = \"a\"", "none")
    ])
    func readsArgument(text: String, argument: String) throws {
        // Given
        let repository = repository(["A.swift": text])
        
        // When
        let sut = try #require(repository.subjects(SwiftString.self).first)
        
        // Then
        #expect(sut.text == "a")
        #expect((sut.argument.map { "\($0.callee) \($0.label ?? "nil") \($0.index)" } ?? "none") == argument)
    }
    
    @Test("What is interpolated is no part of the text, and a literal in it is one by itself")
    func leavesOutInterpolation() {
        // Given
        let text = "let a = \"b\\(c(\"d\"))e\"\nlet f = \"\"\"\n    g\n    h\n    \"\"\""
        
        // When
        let sut = repository(["A.swift": text]).subjects(SwiftString.self)
        
        // Then
        #expect(sut.map(\.text) == ["b e", "d", "g\nh"])
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository(_ files: [Path: String]) -> Repository {
        Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            languages: [SwiftLanguage()]
        )
    }
}
