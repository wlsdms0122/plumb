//
//  SettingFormTests.swift
//  LintTests
//
//  Created by JSilver on 12/25/26.
//

import Lint
import Testing

@Suite("SettingForm")
struct SettingFormTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("What the standard gives is kept on one line, and a rule has a standard where it has no values")
    func keepsStandard() throws {
        // Given
        // When
        let sut = try SettingForm(values: [("b", "[\n  1,\n  2\n]"), ("a", "'c'")], of: "toy")
        let bare = try SettingForm(values: [("limit", nil)], of: "toy")
        let empty = try SettingForm(values: [], of: "toy")
        
        // Then
        #expect(sut.keys == ["a", "b"])
        #expect(sut.standard == ["a": "\"c\"", "b": "[1, 2]"])
        #expect([sut, bare, empty].map(\.hasStandard) == [true, false, true])
    }
    
    @Test("What no style has is refused", arguments: [
        ([("maxURL", "1")], StyleError.invalidKey(rule: "toy", key: "maxURL")),
        ([("limit", "1"), ("limit", "2")], .duplicateKey(rule: "toy", key: "limit")),
        ([("reason", "1")], .reservedKey(rule: "toy", key: "reason")),
        ([("limit", "1"), ("name", nil)], .invalidStandard(rule: "toy", key: "name")),
        ([("limit", "one")], .invalidStandard(rule: "toy", key: "limit")),
        ([("limit", "1\nname = 2")], .invalidStandard(rule: "toy", key: "limit")),
        ([("limit", "[{ a = 2026-12-25 }]")], .invalidStandard(rule: "toy", key: "limit"))
    ] as [([(String, String?)], StyleError)])
    func refuses(values: [(key: String, standard: String?)], expected: StyleError) {
        // Given
        let sut = SettingForm.self
        
        // When
        let error = #expect(throws: StyleError.self) { try sut.init(values: values, of: "toy") }
        
        // Then
        #expect(error == expected)
    }
    
    // MARK: - Public
    // MARK: - Private
}
