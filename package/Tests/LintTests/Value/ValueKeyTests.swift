//
//  ValueKeyTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
@testable import Lint

@Suite("ValueKey")
struct ValueKeyTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A key is the words of a property in small letters", arguments: [
        ("limit", "limit"),
        ("allowedNames", "allowed_names"),
        ("maxURLLength", "max_url_length"),
        ("maxURL", "max_url"),
        ("utf8Only", "utf8_only"),
        ("aBC", "a_bc")
    ])
    func joinsWords(property: String, key: String) {
        // Given
        // When
        let sut = ValueKey(property: property)
        
        // Then
        #expect(sut?.stringValue == key)
    }
    
    @Test("A name that is no property of the grammar has no key", arguments: ["", "Limit", "_limit", "max_length", "폭"])
    func hasNoKey(property: String) {
        // Given
        // When
        let sut = ValueKey(property: property)
        
        // Then
        #expect(sut == nil)
    }
    
    // MARK: - Public
    // MARK: - Private
}
