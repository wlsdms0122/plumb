//
//  DeclarationCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// Walks a file for the names it introduces. An extension introduces none.
final class DeclarationCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var declarations: [Declaration] = []
    private let file: SwiftFile
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.structKeyword.text)
    }
    
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.classKeyword.text)
    }
    
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.enumKeyword.text)
    }
    
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.actorKeyword.text)
    }
    
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.protocolKeyword.text)
    }
    
    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.typealiasKeyword.text)
    }
    
    override func visit(_ node: AssociatedTypeDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.associatedtypeKeyword.text)
    }
    
    override func visit(_ node: GenericParameterSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, "generic parameter")
    }
    
    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.funcKeyword.text)
    }
    
    override func visit(_ node: MacroDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, node.macroKeyword.text)
    }
    
    override func visit(_ node: EnumCaseElementSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, "case")
    }
    
    override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
        add(node.identifier, specifier(of: Syntax(node)))
    }
    
    override func visit(_ node: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.firstName, node.secondName)
    }
    
    override func visit(_ node: EnumCaseParameterSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.firstName, node.secondName)
    }
    
    override func visit(_ node: ClosureParameterSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.firstName, node.secondName)
    }
    
    override func visit(_ node: ClosureShorthandParameterSyntax) -> SyntaxVisitorContinueKind {
        addParameter(node.name, nil)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func add(_ name: TokenSyntax, _ kind: String) -> SyntaxVisitorContinueKind {
        declarations.append(Declaration(name: name.name, kind: kind, line: file.line(of: name)))
        
        return .visitChildren
    }
    
    private func addParameter(_ first: TokenSyntax?, _ second: TokenSyntax?) -> SyntaxVisitorContinueKind {
        for name in [first, second].compactMap(\.self) where name.tokenKind != .wildcard {
            _ = add(name, "parameter")
        }
        
        return .visitChildren
    }
    
    /// The `let` or `var` that a name in a pattern is bound by. A `for` without one binds by `let`.
    private func specifier(of node: Syntax) -> String {
        var parent = node.parent
        while let current = parent {
            if let variable = current.as(VariableDeclSyntax.self) {
                return variable.bindingSpecifier.text
            }
            if let binding = current.as(OptionalBindingConditionSyntax.self) {
                return binding.bindingSpecifier.text
            }
            if let binding = current.as(ValueBindingPatternSyntax.self) {
                return binding.bindingSpecifier.text
            }
            guard !current.is(CodeBlockItemSyntax.self) else { break }
            
            parent = current.parent
        }
        
        return "let"
    }
}
