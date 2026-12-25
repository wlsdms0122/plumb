//
//  ExtensionCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for its extensions, those between `#if` and `#endif` included.
final class ExtensionCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var extensions: [SwiftExtension] = []
    private let file: SwiftFile
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
        extensions += [SwiftExtension(node, file: file)].compactMap(\.self)
        
        return .skipChildren
    }
    
    /// No type and no function has an extension in it.
    override func visit(_ node: MemberBlockSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }
    
    override func visit(_ node: CodeBlockSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }
    
    // MARK: - Public
    // MARK: - Private
}
