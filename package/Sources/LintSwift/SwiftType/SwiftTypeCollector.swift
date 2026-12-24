//
//  SwiftTypeCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for the types it declares.
final class SwiftTypeCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var types: [SwiftType] = []
    private let file: SwiftFile
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .struct, DeclSyntax(node), node.memberBlock)
    }
    
    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .class, DeclSyntax(node), node.memberBlock)
    }
    
    override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .enum, DeclSyntax(node), node.memberBlock)
    }
    
    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .actor, DeclSyntax(node), node.memberBlock)
    }
    
    override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
        add(node.name, .protocol, DeclSyntax(node), node.memberBlock)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func add(
        _ name: TokenSyntax,
        _ kind: SwiftType.Kind,
        _ declaration: DeclSyntax,
        _ members: MemberBlockSyntax
    ) -> SyntaxVisitorContinueKind {
        types.append(SwiftType(name: name, kind: kind, file: file, declaration: declaration, members: members))
        
        return .visitChildren
    }
}
