//
//  RepositoryError.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Why the working tree of a repository could not be read.
public enum RepositoryError: Error, Equatable, CustomStringConvertible {
    case gitFailed(String)
    
    // MARK: - Property
    public var description: String {
        switch self {
        case let .gitFailed(message): "git failed: \(message)"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
