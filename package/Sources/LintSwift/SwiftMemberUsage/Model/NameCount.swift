//
//  NameCount.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// How often each name is written, whatever it means there.
struct NameCount {
    // MARK: - Property
    private var counts: [String: Int] = [:]
    
    // MARK: - Initializer
    // MARK: - Public
    subscript(_ name: String) -> Int {
        counts[name] ?? 0
    }
    
    mutating func add(_ node: some SyntaxProtocol) {
        for token in node.tokens(viewMode: .sourceAccurate) {
            if let name = token.identifier?.name {
                counts[name, default: 0] += 1
            }
        }
    }
    
    // MARK: - Private
}
