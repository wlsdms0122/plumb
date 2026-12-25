//
//  Judgement.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// How much of a repository one rule judged.
public struct Judgement: Hashable, Sendable {
    // MARK: - Property
    public let rule: RuleName
    /// The subjects of its kind that were read.
    public let read: Int
    /// Those of them it was handed. The rest stand where it is disabled or has no values.
    public let judged: Int
    /// Its findings that an exception hid.
    public let hidden: Int
    
    // MARK: - Initializer
    init(rule: RuleName, read: Int, judged: Int, hidden: Int) {
        self.rule = rule
        self.read = read
        self.judged = judged
        self.hidden = hidden
    }
    
    // MARK: - Public
    // MARK: - Private
}
