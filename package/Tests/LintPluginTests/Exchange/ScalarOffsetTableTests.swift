//
//  ScalarOffsetTableTests.swift
//  LintPluginTests
//
//  Created by JSilver on 12/25/26.
//

@testable import LintPlugin
import Testing

@Suite("ScalarOffsetTable")
struct ScalarOffsetTableTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Each scalar value counts, both halves of a line's end and of a composed letter too")
    func counts() {
        // Given
        let text = "\u{FEFF}a\r\ne\u{301}한😀"
        
        // When
        let sut = ScalarOffsetTable(text)
        
        // Then
        let bytes = [0, 3, 4, 5, 6, 7, 9, 12, 16]
        #expect((0 ... 9).map(sut.bytes) == bytes + [nil])
        #expect(bytes.map(sut.scalars) == Array(0 ... 8))
        #expect([1, 8, 15, 17].map(sut.scalars) == [nil, nil, nil, nil])
    }
    
    // MARK: - Public
    // MARK: - Private
}
