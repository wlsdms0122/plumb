//
//  TypeDeclarationCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for the names it gives to types, and for its extensions.
final class TypeDeclarationCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var declarations: [TypeDeclaration] = []
    private(set) var extensions: [ExtensionDeclSyntax] = []
    private let file: SwiftFile
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .nominal, node)
    }
    
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .nominal, node)
    }
    
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .nominal, node)
    }
    
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .nominal, node)
    }
    
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .nominal, node)
    }
    
    override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .alias, node)
    }
    
    override func visit(_ node: AssociatedTypeDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .parameter, node)
    }
    
    /// One of a type is known in all its extensions, as a member is. One of a function is known in it alone.
    override func visit(_ node: GenericParameterSyntax) -> SyntaxVisitorContinueKind {
        guard let owner = node.parent?.parent?.parent else { return .visitChildren }
        
        let name = node.name.name
        let type = owner.isProtocol(DeclGroupSyntax.self) ? owner.fullTypeName : nil
        declarations.append(TypeDeclaration(
            name: name,
            fullName: type.map { "\($0).\(name)" },
            kind: .parameter,
            node: Syntax(node),
            file: file,
            isPrivate: owner.isKnownInFileAlone,
            scope: file.range(of: owner)
        ))
        
        return .visitChildren
    }
    
    override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
        extensions.append(node)
        
        return .visitChildren
    }
    
    // MARK: - Public
    // MARK: - Private
    private func add(
        _ name: TokenSyntax,
        _ kind: TypeDeclaration.Kind,
        _ node: some DeclSyntaxProtocol
    ) -> SyntaxVisitorContinueKind {
        declarations.append(TypeDeclaration(
            name: name.name,
            fullName: node.fullTypeName,
            kind: kind,
            node: Syntax(node),
            file: file,
            isPrivate: node.isKnownInFileAlone,
            scope: scope(of: Syntax(node))
        ))
        
        return .visitChildren
    }
    
    /// The body that `node` is declared in, or the whole file.
    private func scope(of node: Syntax) -> Range<Int> {
        var parent = node.parent
        while let current = parent {
            if let group = current.asProtocol(DeclGroupSyntax.self) {
                return file.range(of: group.memberBlock)
            }
            if current.isBody {
                return file.range(of: current)
            }
            
            parent = current.parent
        }
        
        return 0 ..< file.text.utf8.count + 1
    }
}
