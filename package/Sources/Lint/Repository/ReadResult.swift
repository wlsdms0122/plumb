//
//  ReadResult.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The subjects of one type in a repository, and what of them could not be read.
public struct ReadResult<S: Subject>: Sendable {
    // MARK: - Property
    public let subjects: [S]
    public let failures: [ReadFailure]
    
    // MARK: - Initializer
    public init(subjects: [S], failures: [ReadFailure] = []) {
        self.subjects = subjects
        self.failures = failures
    }
    
    // MARK: - Public
    // MARK: - Private
}
