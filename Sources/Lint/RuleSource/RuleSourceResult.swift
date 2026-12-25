//
//  RuleSourceResult.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// What a repository comes to by the rules of one source.
public struct RuleSourceResult: Sendable {
    // MARK: - Property
    /// One for each of its rules.
    public let rules: [RuleResult]
    /// What the source asked for and could not read, whether or not one of its rules is about that.
    public let unread: [ReadFailure]
    /// The files of its languages that are in no source root.
    public let unrooted: [Path]
    
    // MARK: - Initializer
    public init(rules: [RuleResult], unread: [ReadFailure] = [], unrooted: [Path] = []) {
        self.rules = rules
        self.unread = unread
        self.unrooted = unrooted
    }
    
    // MARK: - Public
    // MARK: - Private
}
