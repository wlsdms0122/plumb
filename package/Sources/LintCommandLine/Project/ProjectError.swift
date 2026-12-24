//
//  ProjectError.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

/// Why there is no repository to work on, or no such place in it.
enum ProjectError: Error, Hashable, CustomStringConvertible {
    case repositoryNotFound(folder: String, reason: String)
    /// The repository has no file and no folder at this path.
    case pathNotFound(String)
    
    // MARK: - Property
    var description: String {
        switch self {
        case let .repositoryNotFound(folder, reason): "no repository holds \(folder): \(reason)"
        case let .pathNotFound(path): "nothing of the repository is at `\(path)`"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
