//
//  CommitHistoryError.swift
//  LintHistory
//
//  Created by JSilver on 12/27/26.
//

/// Why the commits of a repository could not be read.
public enum CommitHistoryError: Error, Equatable, CustomStringConvertible {
    case gitFailed(String)
    case shallow
    case unreadableLog
    
    // MARK: - Property
    public var description: String {
        switch self {
        case let .gitFailed(message): "git failed: \(message)"
        case .shallow: "the repository is a shallow clone, which lacks the earlier commits; run `git fetch --unshallow`"
        case .unreadableLog: "git log wrote something else than the commits it was asked for"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
