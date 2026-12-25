//
//  FindingError.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// What judging a repository shows to be wrong with a rule.
public enum FindingError: Error, Hashable, CustomStringConvertible {
    /// The rule finds something where nothing is.
    case invalidLocation(rule: RuleName, location: Location, reason: String)
    /// The rule gives a fix at the location that cannot be applied.
    case invalidFix(rule: RuleName, location: Location, reason: String)
    
    // MARK: - Property
    public var description: String {
        switch self {
        case let .invalidLocation(rule, location, reason):
            "the finding of `\(rule)` at \(location) is none: \(reason)"
        
        case let .invalidFix(rule, location, reason):
            "the fix of `\(rule)` at \(location) is none: \(reason)"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
