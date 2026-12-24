//
//  VariableStorageTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
@testable import LintSwift
import SwiftSyntax
import Testing

@Suite("The storage of a variable")
struct VariableStorageTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A binding that is observed holds a value, and one that is computed or asked for holds none", arguments: [
        ("var width = 1, height: Int", ["width", "height"]),
        ("let width: Int", ["width"]),
        ("var width = 1 { didSet { draw() } }", ["width"]),
        ("var width: Int { 1 }", []),
        ("var width: Int { get { 1 } set { draw() } }", []),
        ("var width: Int { get }", [])
    ])
    func findsStoredBindings(text: String, expected: [String]) throws {
        // Given
        let sut = try variable(in: "protocol Page { \(text) }")
        
        // When
        let names = sut.storedBindings.map(\.pattern.trimmedDescription)
        
        // Then
        #expect(names == expected)
    }
    
    @Test("A member is of the type itself by `static` or `class`, whatever else is written", arguments: [
        ("static var width = 1", true),
        ("nonisolated(unsafe) private static var width = 1", true),
        ("class var width: Int { 1 }", true),
        ("private(set) var width = 1", false),
        ("var width = 1", false)
    ])
    func tellsStatic(text: String, expected: Bool) throws {
        // Given
        let sut = try variable(in: "class Page { \(text) }").modifiers
        
        // When
        let isStatic = sut.isStatic
        
        // Then
        #expect(isStatic == expected)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func variable(in text: String) throws -> VariableDeclSyntax {
        let file = SwiftFile(path: "Page.swift", root: nil, units: [], text: text)
        let group = try #require(file.tree.statements.first?.item.asProtocol(DeclGroupSyntax.self))
        
        return try #require(group.memberBlock.members.first?.decl.as(VariableDeclSyntax.self))
    }
}
