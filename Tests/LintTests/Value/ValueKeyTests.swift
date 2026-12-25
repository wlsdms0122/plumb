//
//  ValueKeyTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

@testable import Lint
import Testing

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
    
    @Test("A key is words of small letters and digits, each of which begins with a letter", arguments: [
        ("limit", true), ("max_url_length", true), ("utf8_only", true),
        ("", false), ("_limit", false), ("limit_", false), ("max__url", false), ("maxURL", false), ("utf_8", false),
        ("a.b", false), ("폭", false)
    ])
    func tellsKeys(key: String, isValid: Bool) {
        // Given
        let sut = ValueKey.self
        
        // When
        let result = sut.isValid(key)
        
        // Then
        #expect(result == isValid)
    }
    
    // MARK: - Public
    // MARK: - Private
}
