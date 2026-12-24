//
//  CommitTitle.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A rule on commits.
struct CommitTitle: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "commit-title",
        sentence: "The title of a commit is short.",
        reason: "A test needs a rule on what is no file.",
        severity: .warning,
        examples: [
            Example(
                contents: [CommitLog(titles: ["1a": "add a page", "2b": "add another page to the pages"])],
                findings: [Location(.content(word: "commit", name: "2b"))]
            ),
            Example(contents: [CommitLog(titles: ["1a": "add a page"])])
        ]
    )
    
    static let standard: CommitTitle? = CommitTitle(limit: 20)
    
    let limit: Int
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in commit: Commit) -> [Finding] {
        guard commit.title.count > limit else { return [] }
        
        return [Finding(Location(commit.place), "the title has \(commit.title.count) characters")]
    }
    
    // MARK: - Private
}
