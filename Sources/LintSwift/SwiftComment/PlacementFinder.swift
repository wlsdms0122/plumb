//
//  PlacementFinder.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Tells what the comments of a file stand above.
struct PlacementFinder {
    // MARK: - Property
    /// The declarations whose documentation is the comment above them.
    private let documentedKinds: Set<SyntaxKind> = [
        .actorDecl, .associatedTypeDecl, .classDecl, .deinitializerDecl, .enumCaseDecl, .enumDecl, .functionDecl,
        .initializerDecl, .macroDecl, .operatorDecl, .precedenceGroupDecl, .protocolDecl, .structDecl, .subscriptDecl,
        .typeAliasDecl, .variableDecl
    ]
    /// What a declaration is made of, and what may hold or make one.
    private let unsettledKinds: Set<SyntaxKind> = [
        .accessorDecl, .closureParameter, .enumCaseElement, .enumCaseParameter, .extensionDecl, .functionParameter,
        .genericParameter, .ifConfigClause, .ifConfigDecl, .macroExpansionDecl, .macroExpansionExpr
    ]
    
    // MARK: - Initializer
    // MARK: - Public
    /// The placement of each of `entries`, which are in the order they are written.
    func placements(of entries: [CommentCollector.Entry], in file: SwiftFile) -> [SwiftComment.Placement] {
        var placements: [SwiftComment.Placement] = []
        // What the comment at hand is above: another comment before the same token, or else the token.
        var below: (token: TokenSyntax, line: Int, placement: SwiftComment.Placement)?
        for entry in entries.reversed() {
            guard let token = entry.token else {
                placements.append(.elsewhere)
                continue
            }
            
            let next = below.flatMap { $0.token.id == token.id ? $0 : nil }
                ?? (token: token, line: file.line(of: token), placement: placement(above: token))
            let isRightAbove = entry.comment.line + entry.comment.lines.count == next.line
            let placement = isRightAbove ? next.placement : placementApart(from: next.placement)
            placements.append(placement)
            below = (token: token, line: entry.comment.line, placement: placement)
        }
        
        return placements.reversed()
    }
    
    // MARK: - Private
    private func placement(above token: TokenSyntax) -> SwiftComment.Placement {
        let isInHead = token.parent.map { parent in
            parent.is(DeclSyntax.self) || parent.is(DeclModifierSyntax.self) || parent.is(AttributeSyntax.self)
        } ?? false
        var node = token.parent
        while let current = node {
            let isFirst = current.firstToken(viewMode: .sourceAccurate)?.id == token.id
            if documentedKinds.contains(current.kind), let declaration = current.as(DeclSyntax.self) {
                guard isFirst else { return isInHead ? .unsettled : .elsewhere }
                
                return .declaration(declaration, isLocal: isLocal(declaration))
            }
            if unsettledKinds.contains(current.kind), isFirst || isInHead {
                return .unsettled
            }
            if current.is(ExprSyntax.self) || current.is(StmtSyntax.self) || current.is(CodeBlockItemSyntax.self) {
                return .elsewhere
            }
            node = current.parent
        }
        
        return .elsewhere
    }
    
    /// The placement of a comment with a blank line or more under it, above what `placement` is of.
    private func placementApart(from placement: SwiftComment.Placement) -> SwiftComment.Placement {
        if case .elsewhere = placement {
            return .elsewhere
        }
        
        return .unsettled
    }
    
    private func isLocal(_ declaration: DeclSyntax) -> Bool {
        var node = declaration.parent
        while let current = node {
            if current.is(MemberBlockSyntax.self) {
                return false
            }
            if [.codeBlock, .closureExpr, .accessorBlock, .switchCase].contains(current.kind) {
                return true
            }
            node = current.parent
        }
        
        return false
    }
}
