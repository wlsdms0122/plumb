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
    /// A name in the body of one type or extension, where it means one thing as long as the file does not declare it.
    private struct Use: Hashable {
        let name: String
        let group: SyntaxIdentifier?
    }
    
    // MARK: - Property
    private(set) var dependencies: [Dependency] = []
    private let file: SwiftFile
    private let table: TypeTable
    private var targets: [Use: Path?] = [:]
    
    // MARK: - Initializer
    init(file: SwiftFile, table: TypeTable) {
        self.file = file
        self.table = table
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
        if let name = token.identifier?.name, table.has(name), let target = target(of: name, at: token) {
            dependencies.append(Dependency(target: target, name: name, line: file.line(of: token)))
        }
        
        return .visitChildren
    }
    
    /// The other file of the source root that declares what `name` means at `token`.
    private func target(of name: String, at token: TokenSyntax) -> Path? {
        guard !table.has(name, in: file) else { return target(ofUnknown: name, at: token) }
        
        let use = Use(name: name, group: group(around: token))
        if let known = targets[use] {
            return known
        }
        
        let target = target(ofUnknown: name, at: token)
        targets[use] = .some(target)
        
        return target
    }
    
    private func target(ofUnknown name: String, at token: TokenSyntax) -> Path? {
        guard
            let found = table.declaration(named: name, at: token, in: file).declaration, found.kind != .parameter,
            found.file.root == file.root, found.file.path != file.path
        else { return nil }
        
        return found.file.path
    }
    
    /// The type or extension whose body `token` is in. What says what it is or inherits is in none of its own.
    private func group(around token: TokenSyntax) -> SyntaxIdentifier? {
        var current = Syntax(token)
        while let parent = current.parent {
            if parent.isProtocol(DeclGroupSyntax.self), current.is(MemberBlockSyntax.self) {
                return parent.id
            }
            
            current = parent
        }
        
        return nil
    }
}
