//
//  SwiftMember.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// What a type declares in its own body.
public struct SwiftMember: Sendable {
    public enum Kind: Hashable, Sendable {
        /// One with observers is stored too.
        case storedProperty
        case computedProperty
        case initializer
        case deinitializer
        case function
        case `subscript`
        case `case`
        case type
        case typeAlias
        /// Such as the expansion of a macro.
        case other
    }
    
    // MARK: - Property
    public let kind: Kind
    public let declaration: DeclSyntax
    /// Whether it is a test, of swift-testing or of XCTest.
    public let isTest: Bool
    /// Whether it is between `#if` and `#endif`.
    public let isConditional: Bool
    /// The line it starts on, comments before it aside.
    public let line: Int
    /// The line it ends on.
    public let lastLine: Int
    /// The last mark above it.
    public let mark: Mark?
    
    public var modifiers: DeclModifierListSyntax { declaration.asProtocol(WithModifiersSyntax.self)?.modifiers ?? [] }
    public var attributes: AttributeListSyntax { declaration.asProtocol(WithAttributesSyntax.self)?.attributes ?? [] }
    
    /// The name of a function or of a property. An operator, and a declaration of several properties, has none.
    var name: TokenSyntax? {
        let variable = declaration.as(VariableDeclSyntax.self)
        let name = variable?.bindings.count == 1
            ? variable?.bindings.first?.pattern.as(IdentifierPatternSyntax.self)?.identifier
            : declaration.as(FunctionDeclSyntax.self)?.name
        
        return name?.identifier == nil ? nil : name
    }
    
    // MARK: - Initializer
    init(
        kind: Kind,
        declaration: DeclSyntax,
        isTest: Bool,
        isConditional: Bool,
        line: Int,
        lastLine: Int,
        mark: Mark?
    ) {
        self.kind = kind
        self.declaration = declaration
        self.isTest = isTest
        self.isConditional = isConditional
        self.line = line
        self.lastLine = lastLine
        self.mark = mark
    }
    
    // MARK: - Public
    // MARK: - Private
}
