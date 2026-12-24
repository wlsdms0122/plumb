//
//  LinterError.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What judging a repository shows to be wrong with a style.
public enum LinterError: Error, Hashable, CustomStringConvertible {
    /// The rule gives a fix at the location that cannot be applied.
    case invalidFix(rule: RuleName, location: Location, reason: String)
    
    // MARK: - Property
    public var description: String {
        switch self {
        case let .invalidFix(rule, location, reason): "the fix of `\(rule)` at \(location) is none: \(reason)"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
