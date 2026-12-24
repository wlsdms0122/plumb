//
//  Dependency.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A place where one source file reaches another of its source root.
public struct Dependency: Hashable, Sendable {
    // MARK: - Property
    /// The file reached.
    public let target: Path
    /// What it is reached by: the name used, or the import as written.
    public let name: String
    public let line: Int
    
    // MARK: - Initializer
    public init(target: Path, name: String, line: Int) {
        self.target = target
        self.name = name
        self.line = line
    }
    
    // MARK: - Public
    // MARK: - Private
}
