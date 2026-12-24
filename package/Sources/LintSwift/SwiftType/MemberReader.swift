//
//  MemberReader.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Reads what a type declares in its own body.
struct MemberReader {
    // MARK: - Property
    private let file: SwiftFile
    /// Those among the members, in order.
    private let marks: [Mark]
    /// Whether the type is one of XCTest, which finds its tests by their names.
    private let isTestCase: Bool
    
    // MARK: - Initializer
    init(file: SwiftFile, marks: [Mark], isTestCase: Bool) {
        self.file = file
        self.marks = marks
        self.isTestCase = isTestCase
    }
    
    // MARK: - Public
    /// In order, those between `#if` and `#endif` included.
    func members(in list: MemberBlockItemListSyntax) -> [SwiftMember] {
        members(in: list, isConditional: false)
    }
    
    // MARK: - Private
    private func members(in list: MemberBlockItemListSyntax, isConditional: Bool) -> [SwiftMember] {
        list.flatMap { item -> [SwiftMember] in
            guard let condition = item.decl.as(IfConfigDeclSyntax.self) else {
                return [member(item.decl, isConditional: isConditional)]
            }
            
            return condition.clauses.flatMap { clause -> [SwiftMember] in
                guard case let .decls(inner) = clause.elements else { return [] }
                
                return members(in: inner, isConditional: true)
            }
        }
    }
    
    private func member(_ declaration: DeclSyntax, isConditional: Bool) -> SwiftMember {
        let line = file.line(of: declaration)
        
        return SwiftMember(
            kind: kind(of: declaration),
            declaration: declaration,
            isTest: isTest(declaration),
            isConditional: isConditional,
            line: line,
            lastLine: file.lastLine(of: declaration),
            mark: marks.last { $0.line < line }
        )
    }
    
    /// Whether `declaration` is a test of swift-testing by its attribute, or one of XCTest by its name.
    private func isTest(_ declaration: DeclSyntax) -> Bool {
        guard let function = declaration.as(FunctionDeclSyntax.self) else { return false }
        
        let isNamed = isTestCase && function.name.name.hasPrefix("test")
            && function.signature.parameterClause.parameters.isEmpty
            && !function.modifiers.isPrivate && !function.modifiers.isStatic
        
        return isNamed || function.attributes.attribute(named: "Test") != nil
    }
    
    private func kind(of declaration: DeclSyntax) -> SwiftMember.Kind {
        if let variable = declaration.as(VariableDeclSyntax.self) {
            return variable.storedBindings.count == variable.bindings.count ? .storedProperty : .computedProperty
        }
        
        switch declaration.kind {
        case .initializerDecl: return .initializer
        case .deinitializerDecl: return .deinitializer
        case .functionDecl: return .function
        case .subscriptDecl: return .subscript
        case .enumCaseDecl: return .case
        case .structDecl, .classDecl, .enumDecl, .actorDecl, .protocolDecl: return .type
        case .typeAliasDecl, .associatedTypeDecl: return .typeAlias
        default: return .other
        }
    }
}
