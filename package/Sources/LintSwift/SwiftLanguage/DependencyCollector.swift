//
//  DependencyCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// Walks a file for the types of other files that it names.
final class DependencyCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var dependencies: [Dependency] = []
    private let file: SwiftFile
    /// The file each name is declared in.
    private let homes: [String: Path]
    /// The names that may mean something else in this file.
    private let hidden: Set<String>
    
    // MARK: - Initializer
    init(file: SwiftFile, homes: [String: Path], hidden: Set<String>) {
        self.file = file
        self.homes = homes
        self.hidden = hidden
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
        add(node.name)
    }
    
    override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        // After a period it is a member of what is before it.
        guard node.baseName.previousToken(viewMode: .sourceAccurate)?.tokenKind != .period else {
            return .visitChildren
        }
        
        return add(node.baseName)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func add(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
        if let name = token.identifier?.name, !hidden.contains(name), let target = homes[name], target != file.path {
            dependencies.append(Dependency(target: target, name: name, line: file.line(of: token)))
        }
        
        return .visitChildren
    }
}
