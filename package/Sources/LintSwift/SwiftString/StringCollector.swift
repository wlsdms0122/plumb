//
//  StringCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for its string literals, those inside the interpolations of another included.
final class StringCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var strings: [SwiftString] = []
    private let file: SwiftFile
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: StringLiteralExprSyntax) -> SyntaxVisitorContinueKind {
        strings.append(SwiftString(file: file, literal: node))
        
        return .visitChildren
    }
    
    // MARK: - Public
    // MARK: - Private
}
