//
//  CommitTitleLength.swift
//  JSilverStyle
//
//  Created by JSilver on 12/27/26.
//

import Lint
import LintHistory

struct CommitTitleLength: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "commit-title-length",
        sentence: "The title of a commit has no more than `limit` code points.",
        reason: """
            A list of titles is cut where the screen ends. What does not fit is mostly the story of the change, which \
            the body has room for.
            """,
        limitation: """
            It is counted from the emoji, so the key of an issue before it is left out, and in code points, as most \
            languages count a text: `♻️` is two. A merge has the title git gives it and is passed over.
            """,
        severity: .error,
        examples: [
            Example(
                contents: [CommitHistory([
                    Commit(hash: "2a", parents: ["1a"], title: "✨ feat(Page): add a page"),
                    Commit(hash: "1a", parents: ["0a"], title: "♻️ refac(Page): split page")
                ])],
                configuration: "[rules.commit-title-length]\nlimit = 24",
                findings: [Location(.content(word: "commit", name: "1a"))]
            ),
            Example(
                contents: [CommitHistory([
                    Commit(hash: "2a", parents: ["1a", "0a"], title: "Merge branch 'feature/page' into develop"),
                    Commit(hash: "1a", parents: ["0a"], title: "[APP-1] ✨ feat(Page): add a page")
                ])],
                configuration: "[rules.commit-title-length]\nlimit = 24"
            )
        ]
    )
    
    static let standard: CommitTitleLength? = CommitTitleLength(limit: 50)
    
    /// The most code points a title has.
    let limit: Int
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in commit: Commit) -> [Finding] {
        let count = (CommitHeader(commit.title)?.text ?? commit.title[...]).unicodeScalars.count
        guard !commit.isMerge, count > limit else { return [] }
        
        return [
            Finding(
                Location(commit.place),
                "`\(commit.title)`: \(count) code points; say it in \(limit) or fewer, and the rest in the body"
            )
        ]
    }
    
    // MARK: - Private
}
