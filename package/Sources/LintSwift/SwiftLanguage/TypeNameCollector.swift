//
//  TypeNameCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for the names of types it declares and for those of the types it is inside of.
final class TypeNameCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var names = TypeNames()
    /// The types around the node that is visited, each by the names it goes by.
    private var enclosing: [[String]] = []
    
    // MARK: - Initializer
    init() {
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(node.name, node, node.modifiers, node.inheritanceClause)
    }
    
    override func visitPost(_ node: StructDeclSyntax) {
        enclosing.removeLast()
    }
    
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(node.name, node, node.modifiers, node.inheritanceClause)
    }
    
    override func visitPost(_ node: ClassDeclSyntax) {
        enclosing.removeLast()
    }
    
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(node.name, node, node.modifiers, node.inheritanceClause)
    }
    
    override func visitPost(_ node: EnumDeclSyntax) {
        enclosing.removeLast()
    }
    
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(node.name, node, node.modifiers, node.inheritanceClause)
    }
    
    override func visitPost(_ node: ActorDeclSyntax) {
        enclosing.removeLast()
    }
    
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(node.name, node, node.modifiers, node.inheritanceClause)
    }
    
    override func visitPost(_ node: ProtocolDeclSyntax) {
        enclosing.removeLast()
    }
    
    override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
        enter(identifiers(in: node.extendedType), node.inheritanceClause)
    }
    
    override func visitPost(_ node: ExtensionDeclSyntax) {
        enclosing.removeLast()
    }
    
    /// What it stands for is where its members are, as those of a type are in what it inherits.
    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        names.supertypes[node.name.name, default: []].formUnion(identifiers(in: node.initializer.value))
        
        return declare(node.name, node, node.modifiers)
    }
    
    override func visit(_ node: AssociatedTypeDeclSyntax) -> SyntaxVisitorContinueKind {
        declare(node.name, node, node.modifiers)
    }
    
    /// One of a type is known in all its extensions, as a member is. One of a function is known in it alone.
    override func visit(_ node: GenericParameterSyntax) -> SyntaxVisitorContinueKind {
        names.declared.insert(node.name.name)
        if let owner = node.parent?.parent?.parent, owner.isProtocol(DeclGroupSyntax.self) {
            addMember(node.name.name)
        }
        
        return .visitChildren
    }
    
    // MARK: - Public
    // MARK: - Private
    private func declare(
        _ name: TokenSyntax,
        _ node: some SyntaxProtocol,
        _ modifiers: DeclModifierListSyntax
    ) -> SyntaxVisitorContinueKind {
        let isPrivate = modifiers.contains { modifier in
            modifier.detail == nil && [.keyword(.private), .keyword(.fileprivate)].contains(modifier.name.tokenKind)
        }
        
        names.declared.insert(name.name)
        addMember(name.name)
        if !isPrivate, isTopLevel(Syntax(node)) {
            names.shared.insert(name.name)
        }
        
        return .visitChildren
    }
    
    /// Adds `name` to the members of the type that is visited.
    private func addMember(_ name: String) {
        for type in enclosing.last ?? [] {
            names.members[type, default: []].insert(name)
        }
    }
    
    private func enter(
        _ name: TokenSyntax,
        _ node: some SyntaxProtocol,
        _ modifiers: DeclModifierListSyntax,
        _ inheritance: InheritanceClauseSyntax?
    ) -> SyntaxVisitorContinueKind {
        _ = declare(name, node, modifiers)
        
        return enter([name.name], inheritance)
    }
    
    private func enter(_ types: [String], _ inheritance: InheritanceClauseSyntax?) -> SyntaxVisitorContinueKind {
        let inherited = inheritance.map { $0.inheritedTypes.flatMap { identifiers(in: $0.type) } } ?? []
        for type in types {
            names.supertypes[type, default: []].formUnion(inherited)
        }
        enclosing.append(types)
        
        return .visitChildren
    }
    
    private func identifiers(in type: TypeSyntax) -> [String] {
        type.tokens(viewMode: .sourceAccurate).compactMap { $0.identifier?.name }
    }
    
    /// Whether nothing but `#if` is around `node`.
    private func isTopLevel(_ node: Syntax) -> Bool {
        var parent = node.parent
        while let current = parent {
            switch current.kind {
            case .codeBlockItem, .codeBlockItemList, .ifConfigClause, .ifConfigClauseList, .ifConfigDecl:
                parent = current.parent
                
            default:
                return current.is(SourceFileSyntax.self)
            }
        }
        
        return false
    }
}
