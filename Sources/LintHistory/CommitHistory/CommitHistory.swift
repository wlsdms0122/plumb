//
//  CommitHistory.swift
//  LintHistory
//
//  Created by JSilver on 12/27/26.
//

import Foundation
import Lint

/// The commits that lead to `HEAD`, itself among them.
///
/// Those of a shallow clone cannot be read: what it lacks would be passed over in silence.
public struct CommitHistory: RepositoryContent {
    // MARK: - Property
    static let word = "commit"
    
    public static let place = Place.content(word: word)
    
    /// Each before the commits it was made on.
    public let commits: [Commit]
    
    // MARK: - Initializer
    public init(_ commits: [Commit]) {
        self.commits = commits
    }
    
    // MARK: - Public
    public static func read(at folder: URL) throws -> CommitHistory {
        let log = GitLog(at: folder)
        guard try log.hasCommit() else { return CommitHistory([]) }
        guard try !log.isShallow() else { throw CommitHistoryError.shallow }
        
        return CommitHistory(try commits(in: log.commits(format: "%H%x00%P%x00%s%x00%B")))
    }
    
    // MARK: - Private
    /// Reads four fields for each commit, with a zero byte after each.
    private static func commits(in log: String) throws -> [Commit] {
        let fields = log.split(separator: "\0", omittingEmptySubsequences: false).dropLast().map(String.init)
        guard fields.count.isMultiple(of: 4) else { throw CommitHistoryError.unreadableLog }
        
        return stride(from: 0, to: fields.count, by: 4).map { start in
            Commit(
                hash: fields[start],
                parents: fields[start + 1].split(separator: " ").map(String.init),
                title: fields[start + 2],
                message: fields[start + 3]
            )
        }
    }
}
