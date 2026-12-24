//
//  ModuleDependency.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// One folder depending on another beside it, by every place where a file in it does.
public struct ModuleDependency: Hashable, Sendable {
    /// One place where a file in the folder depends on a file in the other.
    public struct Use: Hashable, Sendable {
        // MARK: - Property
        public let path: Path
        public let line: Int
        /// The file it reaches.
        public let target: Path
        /// What it is reached by.
        public let name: String
        
        // MARK: - Initializer
        init(path: Path, line: Int, target: Path, name: String) {
            self.path = path
            self.line = line
            self.target = target
            self.name = name
        }
        
        // MARK: - Public
        // MARK: - Private
    }
    
    // MARK: - Property
    public let source: Path
    public let target: Path
    /// By path, then by line.
    public let uses: [Use]
    
    // MARK: - Initializer
    init(source: Path, target: Path, uses: [Use]) {
        self.source = source
        self.target = target
        self.uses = uses.sorted { ($0.path, $0.line, $0.name) < ($1.path, $1.line, $1.name) }
    }
    
    // MARK: - Public
    // MARK: - Private
}
