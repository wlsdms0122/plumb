//
//  RuleSourceError.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// Why a run cannot have the rules it is given.
public enum RuleSourceError: Error, Hashable, CustomStringConvertible {
    /// Two plugins have the name.
    case duplicateName(RuleName)
    /// Two rules have the name, of the style and a plugin or of two plugins.
    case duplicateRule(RuleName)
    
    // MARK: - Property
    public var description: String {
        switch self {
        case let .duplicateName(name): "two plugins are named `\(name)`"
        case let .duplicateRule(name): "two rules of the run are named `\(name)`"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
