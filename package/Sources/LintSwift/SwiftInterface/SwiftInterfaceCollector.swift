//
//  SwiftInterfaceCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// Walks a file for its public types, and for the names in what each type and its extensions say in public.
final class SwiftInterfaceCollector: SyntaxAnyVisitor {
    // MARK: - Property
    private(set) var types: [(name: String, location: (path: Path, line: Int))] = []
    private(set) var uses: [(String, Set<String>)] = []
    private let file: SwiftFile
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visitAny(_ node: Syntax) -> SyntaxVisitorContinueKind {
        // A body is not said to the outside.
        guard ![.codeBlock, .accessorBlock, .closureExpr].contains(node.kind) else { return .skipChildren }
        
        if let group = node.asProtocol(DeclGroupSyntax.self) {
            enter(group)
        } else if let alias = node.as(TypeAliasDeclSyntax.self), outermost(of: node) == nil {
            enter(alias)
        } else if let declaration = node.asProtocol(WithModifiersSyntax.self), isPublic(declaration) {
            use(names(in: node), at: node)
        }
        
        return .visitChildren
    }
    
    // MARK: - Public
    // MARK: - Private
    private func enter(_ group: some DeclGroupSyntax) {
        let node = Syntax(group)
        use(group.inheritanceClause.map { names(in: Syntax($0)) } ?? [], at: node)
        guard outermost(of: node) == nil else { return }
        
        if let name = group.asProtocol(NamedDeclSyntax.self)?.name, group.modifiers.isPublic {
            types.append((name.name, (file.path, file.line(of: name))))
        }
    }
    
    private func enter(_ alias: TypeAliasDeclSyntax) {
        guard alias.modifiers.isPublic else { return }
        
        types.append((alias.name.name, (file.path, file.line(of: alias.name))))
        uses.append((alias.name.name, names(in: Syntax(alias))))
    }
    
    /// Adds `names` to what the type at the top around `node`, or the one it is, uses.
    private func use(_ names: Set<String>, at node: Syntax) {
        let outer = outermost(of: node) ?? node
        guard outer.isProtocol(DeclGroupSyntax.self) else { return }
        
        uses.append((outer.asProtocol(NamedDeclSyntax.self)?.name.name ?? extendedName(of: outer), names))
    }
    
    /// Whether the outside sees `declaration`: by its own word, that of its extension, or as a part of a protocol or
    /// an enumeration, which have the level of the whole.
    private func isPublic(_ declaration: some WithModifiersSyntax) -> Bool {
        if declaration.modifiers.isPublic {
            return true
        }
        
        var parent = declaration.parent
        while let current = parent, !current.isProtocol(DeclGroupSyntax.self) {
            parent = current.parent
        }
        
        if let group = parent?.as(ExtensionDeclSyntax.self) {
            return group.modifiers.isPublic
        }
        
        return parent?.is(ProtocolDeclSyntax.self) == true || declaration.is(EnumCaseDeclSyntax.self)
    }
    
    /// The type or extension at the top that `node` is in, or none where it is not in one.
    private func outermost(of node: Syntax) -> Syntax? {
        var outermost: Syntax?
        var parent = node.parent
        while let current = parent {
            if current.isProtocol(DeclGroupSyntax.self) {
                outermost = current
            }
            
            parent = current.parent
        }
        
        return outermost
    }
    
    private func extendedName(of node: Syntax) -> String {
        node.as(ExtensionDeclSyntax.self)?.extendedType.firstToken(viewMode: .sourceAccurate)?.name ?? ""
    }
    
    /// Every name in `node` but those in a body. The value a property begins with counts, since its type may be told
    /// by nothing else.
    private func names(in node: Syntax) -> Set<String> {
        guard ![.codeBlock, .accessorBlock, .closureExpr].contains(node.kind) else { return [] }
        
        if let token = node.as(TokenSyntax.self) {
            return Set([token.identifier?.name].compactMap(\.self))
        }
        
        return node.children(viewMode: .sourceAccurate).reduce(into: []) { $0.formUnion(names(in: $1)) }
    }
}
