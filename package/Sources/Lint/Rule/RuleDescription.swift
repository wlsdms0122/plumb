//
//  RuleDescription.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a rule says of itself, the same in every repository.
public struct RuleDescription: Sendable {
    // MARK: - Property
    public let name: RuleName
    /// The one sentence of the style that the rule holds the repository to.
    public let sentence: String
    /// Why the style says so.
    public let reason: String
    /// Where the sentence may be false without the rule finding it, or true where it does.
    public let limitation: String?
    public let severity: Severity
    /// At least one with a finding and one with none. Those of a rule without a standard give its values.
    public let examples: [Example]
    
    // MARK: - Initializer
    public init(
        name: RuleName,
        sentence: String,
        reason: String,
        limitation: String? = nil,
        severity: Severity,
        examples: [Example]
    ) {
        self.name = name
        self.sentence = sentence
        self.reason = reason
        self.limitation = limitation
        self.severity = severity
        self.examples = examples
    }
    
    // MARK: - Public
    // MARK: - Private
}
