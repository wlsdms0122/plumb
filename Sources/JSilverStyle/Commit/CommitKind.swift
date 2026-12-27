//
//  CommitKind.swift
//  JSilverStyle
//
//  Created by JSilver on 12/27/26.
//

import Lint
import LintHistory

struct CommitKind: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "commit-kind",
        sentence: "The type of a commit is one of seven, and the emoji before it is the one of that type.",
        reason: """
            A type made up for one commit is taken up by the next one that looks at the history, and an emoji that \
            says something else than the type leaves two answers to what the commit is.
            """,
        limitation: """
            Whether the type is the right one for the change is for a review. A title that is not of the form is \
            passed over, and `commit-title` finds it. So are the first commit and a merge.
            """,
        severity: .error,
        examples: [
            Example(
                contents: [CommitHistory([
                    Commit(hash: "4a", parents: ["3a"], title: "✨ fix(Page): draw a page once"),
                    Commit(hash: "3a", parents: ["2a"], title: "⚡️ perf(Page): draw a page once"),
                    Commit(hash: "2a", parents: ["1a"], title: "🚀 init(): initialize the project"),
                    Commit(hash: "1a", parents: [], title: "🚀 init(): initialize the project")
                ])],
                findings: ["2a", "3a", "4a"].map { Location(.content(word: "commit", name: $0)) }
            ),
            Example(contents: [CommitHistory(
                CommitType.allCases.enumerated().map { index, type in
                    Commit(hash: "\(index)a", parents: ["9a"], title: "\(type.emoji) \(type.rawValue)(Page): draw it")
                }
            )])
        ]
    )
    
    static let standard: CommitKind? = CommitKind()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in commit: Commit) -> [Finding] {
        guard !commit.isMerge, !commit.parents.isEmpty, let header = CommitHeader(commit.title) else { return [] }
        
        guard let type = CommitType(rawValue: String(header.type)) else {
            let types = CommitType.allCases.map { "`\($0.rawValue)`" }.joined(separator: ", ")
            
            return [Finding(Location(commit.place), "`\(commit.title)`: `\(header.type)` is none of \(types)")]
        }
        guard header.emoji != type.emoji else { return [] }
        
        return [Finding(Location(commit.place), "`\(commit.title)`: the emoji of `\(type.rawValue)` is \(type.emoji)")]
    }
    
    // MARK: - Private
}
