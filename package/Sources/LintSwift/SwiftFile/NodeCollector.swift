//
//  NodeCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for its nodes of one kind, in the order they begin.
final class NodeCollector<Node: SyntaxProtocol>: SyntaxAnyVisitor {
    // MARK: - Property
    private(set) var nodes: [Node] = []
    
    // MARK: - Initializer
    init() {
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visitAny(_ node: Syntax) -> SyntaxVisitorContinueKind {
        if let node = node.as(Node.self) {
            nodes.append(node)
        }
        
        return .visitChildren
    }
    
    // MARK: - Public
    // MARK: - Private
}
