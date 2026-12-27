//
//  Commit.swift
//  LintHistory
//
//  Created by JSilver on 12/27/26.
//

import Lint

/// A commit, as git keeps it.
public struct Commit: Subject {
    // MARK: - Property
    /// The whole of it, in hexadecimal digits.
    public let hash: String
    /// The hashes of the commits it was made on: none for the first one, and more than one for a merge.
    public let parents: [String]
    /// The first paragraph of the message, on one line.
    public let title: String
    public let message: String
    
    public var place: Place { .content(word: CommitHistory.word, name: hash) }
    
    public var isMerge: Bool { parents.count > 1 }
    
    // MARK: - Initializer
    public init(hash: String, parents: [String], title: String, message: String? = nil) {
        self.hash = hash
        self.parents = parents
        self.title = title
        self.message = message ?? title
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<Commit> {
        ReadResult(subjects: try repository.content(CommitHistory.self).commits)
    }
    
    // MARK: - Private
}
