//
//  CommitLog.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// A content that is no file: the titles of the commits by their names.
struct CommitLog: RepositoryContent {
    // MARK: - Property
    static let place = Place.content(word: "commit")
    
    let titles: [String: String]
    
    // MARK: - Initializer
    // MARK: - Public
    static func read(at folder: URL) throws -> CommitLog {
        throw CocoaError(.fileReadNoSuchFile)
    }
    
    // MARK: - Private
}
