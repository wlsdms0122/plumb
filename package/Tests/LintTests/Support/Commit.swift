//
//  Commit.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// One commit of a `CommitLog`.
struct Commit: Subject {
    // MARK: - Property
    let name: String
    let title: String
    
    var place: Place { .content(word: "commit", name: name) }
    
    // MARK: - Initializer
    // MARK: - Public
    static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<Commit> {
        let log = try repository.content(CommitLog.self)
        
        return ReadResult(subjects: log.titles.sorted { $0.key < $1.key }.map { Commit(name: $0.key, title: $0.value) })
    }
    
    // MARK: - Private
}
