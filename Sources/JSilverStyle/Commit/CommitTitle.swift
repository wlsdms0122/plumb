//
//  CommitTitle.swift
//  JSilverStyle
//
//  Created by JSilver on 12/27/26.
//

import Lint
import LintHistory

struct CommitTitle: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "commit-title",
        sentence: """
            The title of a commit is `<emoji> <type>(<scope>): <summary>`, with the key of an issue before it in \
            square brackets where there is one. That of the first commit is `🚀 init(): initialize the project`.
            """,
        reason: """
            A history is read as a list of titles. In one form, what a commit does and where stands at the same place \
            in every line.
            """,
        limitation: """
            A scope may be left empty, and whether it names a module is not looked at, since the module may be gone by \
            now. The summary does not begin with a capital or end with a period. That it says what changed is for a \
            review. A merge has the title git gives it and is passed over.
            """,
        severity: .error,
        examples: [
            Example(
                contents: [CommitHistory([
                    Commit(hash: "7a", parents: ["6a"], title: "✨ feat(Page): add a page."),
                    Commit(hash: "6a", parents: ["5a"], title: "✨ feat(Page): Add a page"),
                    Commit(hash: "5a", parents: ["4a"], title: "✨ feat: add a page"),
                    Commit(hash: "4a", parents: ["3a"], title: "feat(Page): add a page"),
                    Commit(hash: "3a", parents: ["2a"], title: "add a page"),
                    Commit(hash: "2a", parents: ["1a"], title: "🚀 init(): initialize the project"),
                    Commit(hash: "1a", parents: [], title: "✨ feat(): initialize the project")
                ])],
                findings: ["1a", "3a", "4a", "5a", "6a", "7a"].map { Location(.content(word: "commit", name: $0)) }
            ),
            Example(contents: [CommitHistory([
                Commit(hash: "4a", parents: ["3a", "2a"], title: "Merge branch 'feature/page'"),
                Commit(hash: "3a", parents: ["1a"], title: "[APP-1] 🐛 fix(Page): draw `Page` once"),
                Commit(hash: "2a", parents: ["1a"], title: "📝 docs(): tell what is behind .."),
                Commit(hash: "1a", parents: [], title: "🚀 init(): initialize the project")
            ])])
        ]
    )
    
    static let standard: CommitTitle? = CommitTitle()
    
    private static let first = "🚀 init(): initialize the project"
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in commit: Commit) -> [Finding] {
        guard !commit.isMerge, let problem = problem(of: commit) else { return [] }
        
        return [Finding(Location(commit.place), "`\(commit.title)`: \(problem)")]
    }
    
    // MARK: - Private
    private func problem(of commit: Commit) -> String? {
        guard !commit.parents.isEmpty else {
            return commit.title == Self.first ? nil : "it is the first commit; title it `\(Self.first)`"
        }
        guard let header = CommitHeader(commit.title) else {
            return "write it as `<emoji> <type>(<scope>): <summary>`"
        }
        guard header.summary.first?.isUppercase != true else { return "begin the summary with a small letter" }
        
        // Two of them are a folder or an ellipsis.
        return header.summary.hasSuffix(".") && !header.summary.hasSuffix("..") ? "take out the period at the end" : nil
    }
}
