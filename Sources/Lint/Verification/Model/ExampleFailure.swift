//
//  ExampleFailure.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// How the examples of a rule and the rule disagree.
public struct ExampleFailure: Hashable, Sendable, CustomStringConvertible {
    // MARK: - Property
    public let rule: RuleName
    /// The place of the example among those of the rule, from one. None where it is the rule that is at fault.
    public let example: Int?
    public let reason: String
    
    public var description: String {
        example.map { "\(rule), example \($0): \(reason)" } ?? "\(rule): \(reason)"
    }
    
    // MARK: - Initializer
    init(rule: RuleName, example: Int?, reason: String) {
        self.rule = rule
        self.example = example
        self.reason = reason
    }
    
    // MARK: - Public
    // MARK: - Private
}
