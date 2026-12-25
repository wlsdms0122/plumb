//
//  ToySource.swift
//  LintTests
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// A plugin with one rule, an error without values, that finds what it is told to.
struct ToySource: RuleSource {
    // MARK: - Property
    let name: RuleName?
    let declarations: [RuleDeclaration]
    private let findings: [Path]
    private let unread: [ReadFailure]
    private let unrooted: [Path]
    
    // MARK: - Initializer
    init(
        _ name: RuleName,
        rule: RuleName,
        findings: [Path] = [],
        unread: [ReadFailure] = [],
        unrooted: [Path] = []
    ) {
        self.name = name
        self.declarations = [RuleDeclaration(
            name: rule,
            sentence: "No path is one of those.",
            reason: "A test needs a rule of a plugin.",
            limitation: nil,
            severity: .error,
            examples: []
        )]
        self.findings = findings
        self.unread = unread
        self.unrooted = unrooted
    }
    
    // MARK: - Public
    func refusals(of settings: SettingTable) -> [SettingRefusal] {
        []
    }
    
    func judge(_ repository: Repository, by settings: SettingTable) throws -> RuleSourceResult {
        RuleSourceResult(
            rules: try declarations.map { declaration in
                try RuleResult(
                    of: declaration,
                    read: findings.count,
                    judged: findings.count,
                    findings: findings.map { Finding(Location($0), "it is here") },
                    failures: [],
                    in: repository
                )
            },
            unread: unread,
            unrooted: unrooted
        )
    }
    
    // MARK: - Private
}
