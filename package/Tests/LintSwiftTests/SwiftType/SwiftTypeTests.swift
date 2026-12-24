//
//  SwiftTypeTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
@testable import LintSwift
import Testing

@Suite("SwiftType")
struct SwiftTypeTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A type has the marks among its own members, `#if` or not")
    func readsOwnMarks() {
        // Given
        let text = """
            struct Page {
                enum State {
                    // MARK: - Inner
                    case open
                }

                // MARK: - Property
                let text = \"""
                    // MARK: - Text
                    \"""

                #if DEBUG
                // MARK: Debug
                func dump() {
                    // MARK: - Body
                }
                #endif

                //MARK:-  Two words
            }

            extension Page {
                // MARK: - Extension
            }
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftType.self)
        
        // Then
        #expect(sut.map(\.name) == ["Page", "State"])
        #expect(sut.map(\.kind) == [.struct, .enum])
        #expect(sut.map(\.location.line) == [1, 2])
        #expect(sut.map(\.marks) == [
            [Mark(name: "Property", line: 7), Mark(name: "Debug", line: 13), Mark(name: "Two words", line: 19)],
            [Mark(name: "Inner", line: 3)]
        ])
    }
    
    @Test("A type and its declaration have one name, without the backticks around it")
    func namesTypeAsDeclaration() {
        // Given
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Type.swift", text: "enum `Type` {}")])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftType.self)
        
        // Then
        #expect(sut.map(\.name) == ["Type"])
        #expect(sut.map(\.name) == repository.subjects(SourceFile.self).flatMap(\.declarations).map(\.name))
    }
    
    // MARK: - Public
    // MARK: - Private
}
