//
//  ValueTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
@testable import Lint

@Suite("Value")
struct ValueTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A string is written with the escapes TOML has, the short one where there is one")
    func escapesStrings() {
        // Given
        let sut = Value.string("a\u{8}\u{9}\u{A}\u{C}\u{D}\u{0}\u{1F}\u{7F}\u{85}\"\\é")
        
        // When
        let text = sut.text
        
        // Then
        #expect(text == #""a\b\t\n\f\r\u0000\u001F\u007F\u0085\"\\é""#)
    }
    
    // MARK: - Public
    // MARK: - Private
}
