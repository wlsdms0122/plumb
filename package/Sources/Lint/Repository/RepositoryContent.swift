//
//  RepositoryContent.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation

/// One body of what a repository holds and gives without running it: its files, its commits, an index a build left.
///
/// A content reads itself, so a new one needs nothing of the engine: declare the type, then a `Subject` that asks
/// `Repository.content(_:)` for it.
public protocol RepositoryContent: Sendable {
    /// The content as a whole. What is in it stands at the same word and a name: `.content(word: "commit")` for all the
    /// commits and `.content(word: "commit", name: "1a2b3c4")` for one. A content whose word another has is unread.
    static var place: Place { get }
    
    static func read(at folder: URL) throws -> Self
}
