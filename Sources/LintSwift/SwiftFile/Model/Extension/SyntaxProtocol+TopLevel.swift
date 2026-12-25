//
//  SyntaxProtocol+TopLevel.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension SyntaxProtocol {
    /// Whether it stands at the top of its file, with nothing around it but `#if`.
    var isTopLevel: Bool {
        let transparent: [SyntaxKind] = [
            .codeBlockItem, .codeBlockItemList, .ifConfigDecl, .ifConfigClauseList, .ifConfigClause
        ]
        var node = parent
        while let current = node, transparent.contains(current.kind) {
            node = current.parent
        }
        
        return node?.kind == .sourceFile
    }
}
