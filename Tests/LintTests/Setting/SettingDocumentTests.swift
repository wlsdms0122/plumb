//
//  SettingDocumentTests.swift
//  LintTests
//
//  Created by JSilver on 12/25/26.
//

import Lint
import Testing

@Suite("SettingDocument")
struct SettingDocumentTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("What a document writes is read again from its text")
    func readsItsText() throws {
        // Given
        let form = try SettingForm(values: [("names", nil), ("text", nil)], of: "toy")
        let text = "names = { \"a.b\" = 1.0, c = [true] }\ntext = \"a\\n\\\"b\\\"\""
        
        // When
        let sut = try SettingDocument(text, of: form, named: "toy")
        
        // Then
        #expect(sut.text == text)
        #expect(try SettingDocument(sut.text, of: form, named: "toy") == sut)
        #expect(sut.momentKey == nil)
    }
    
    @Test("A date or a time is found wherever it is", arguments: [
        ("limit = 2026-12-25", "limit"),
        ("limit = [1, 07:32:00]", "limit[1]"),
        ("limit = { a = [{ b = 2026-12-25T07:32:00Z }] }", "limit.a[0].b")
    ])
    func findsMoment(text: String, key: String) throws {
        // Given
        let form = try SettingForm(values: [("limit", nil)], of: "toy")
        
        // When
        let sut = try SettingDocument(text, of: form, named: "toy")
        
        // Then
        #expect(sut.momentKey == key)
    }
    
    // MARK: - Public
    // MARK: - Private
}
