//
//  PlaceTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint

@Suite("Place")
struct PlaceTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A path that would read as the place of a content is written apart from one", arguments: [
        (Place.path(.root), "."),
        (.path("a/b"), "a/b"),
        (.path("commit:1a/b"), "./commit:1a/b"),
        (.path("Commit:1a"), "Commit:1a"),
        (.path("a/commit:1a"), "a/commit:1a"),
        (.content(word: "commit", name: "1a"), "commit:1a"),
        (.content(word: "commit"), "commit:")
    ])
    func spells(sut: Place, text: String) {
        // Given
        // When
        let written = sut.text
        
        // Then
        #expect(written == text)
    }
    
    @Test("What is no path is under the root and nothing else")
    func isUnderRoot() {
        // Given
        let sut = Place.content(word: "commit", name: "1a")
        
        // When
        let isUnder = [sut.isUnder(.root), sut.isUnder("commit:1a")]
        
        // Then
        #expect(isUnder == [true, false])
    }
    
    @Test("Places are in the order of their bytes")
    func ordersByBytes() {
        // Given
        let sut: [Place] = [.path("é"), .path("a/b"), .path("B"), .path("a.b"), .path("z"), .content(word: "a")]
        
        // When
        let sorted = sut.sorted().map(\.text)
        
        // Then
        #expect(sorted == ["B", "a.b", "a/b", "a:", "z", "é"])
    }
    
    // MARK: - Public
    // MARK: - Private
}
