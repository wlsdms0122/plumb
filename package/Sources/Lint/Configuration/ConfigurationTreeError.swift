//
//  ConfigurationTreeError.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Why the configurations of a repository do not read.
public struct ConfigurationTreeError: Error, Hashable, Sendable, CustomStringConvertible {
    // MARK: - Property
    /// One for each file that does not read, the first there was, in the order of their places.
    public let errors: [ConfigurationError]
    
    public var description: String {
        errors.map(\.description).joined(separator: "\n")
    }
    
    // MARK: - Initializer
    init(_ errors: [ConfigurationError]) {
        self.errors = Dictionary(errors.map { ($0.path, $0) }) { first, _ in first }.values.sorted { $0.path < $1.path }
    }
    
    // MARK: - Public
    // MARK: - Private
}
