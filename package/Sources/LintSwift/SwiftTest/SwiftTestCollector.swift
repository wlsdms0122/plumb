//
//  SwiftTestCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for its tests.
final class SwiftTestCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var tests: [SwiftTest] = []
    private let file: SwiftFile
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        if let test = SwiftTest(node, in: file) {
            tests.append(test)
        }
        
        return .visitChildren
    }
    
    // MARK: - Public
    // MARK: - Private
}
