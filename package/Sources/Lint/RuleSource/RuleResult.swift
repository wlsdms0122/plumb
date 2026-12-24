//
//  RuleResult.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// What one rule comes to in a repository, before an exception hides any of it.
struct RuleResult: Sendable {
    // MARK: - Property
    let rule: RuleDeclaration
    /// The subjects it is about that were read.
    let read: Int
    /// Those of them it was handed.
    let judged: Int
    /// Each stands at a place and a line that are there, and a fix of it can be applied.
    let findings: [Finding]
    /// What could not be read of its subjects.
    let failures: [ReadFailure]
    
    // MARK: - Initializer
    /// Throws where one of `findings` is none in `repository`.
    init(
        of rule: RuleDeclaration,
        read: Int,
        judged: Int,
        findings: [Finding],
        failures: [ReadFailure],
        in repository: Repository
    ) throws {
        var validator = FindingValidator(tree: try repository.content(WorkingTree.self))
        for finding in findings {
            try validator.validate(finding, of: rule)
        }
        
        self.rule = rule
        self.read = read
        self.judged = judged
        self.findings = findings
        self.failures = failures
    }
    
    // MARK: - Public
    // MARK: - Private
}
