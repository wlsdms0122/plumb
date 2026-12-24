//
//  FindingTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint

@Suite("Finding")
struct FindingTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A message is one line")
    func keepsMessageOnOneLine() {
        // Given
        let message = "it is wrong\r\nso mend it\n"
        
        // When
        let sut = Finding(Location("a.txt"), message)
        
        // Then
        #expect(sut.message == "it is wrong so mend it")
    }
    
    // MARK: - Public
    // MARK: - Private
}
