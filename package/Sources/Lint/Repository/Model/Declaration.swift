//
//  Declaration.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A name a source file introduces.
public struct Declaration: Hashable, Sendable {
    // MARK: - Property
    public let name: String
    /// What the language calls such a thing: `struct`, `func`, `let`.
    public let kind: String
    public let line: Int
    
    // MARK: - Initializer
    public init(name: String, kind: String, line: Int) {
        self.name = name
        self.kind = kind
        self.line = line
    }
    
    // MARK: - Public
    // MARK: - Private
}
