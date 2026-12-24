//
//  StyleError.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Why a list of rules and languages is no style.
public enum StyleError: Error, Hashable, Sendable, CustomStringConvertible {
    /// Two rules have the name.
    case duplicateRule(RuleName)
    case invalidRuleName(RuleName)
    /// Two languages read the files whose names end so.
    case duplicateExtension(String)
    /// The name of the property makes no key to write its value under.
    case propertyWithoutKey(rule: RuleName, property: String)
    /// Two properties of the rule make the key.
    case duplicateKey(rule: RuleName, key: String)
    /// The key says something else in a setting.
    case reservedKey(rule: RuleName, key: String)
    /// No property makes the key.
    case invalidKey(rule: RuleName, key: String)
    /// The standard has under the key what no value is, or nothing where it has something under another.
    case invalidStandard(rule: RuleName, key: String)
    
    // MARK: - Property
    public var description: String {
        switch self {
        case let .duplicateRule(name):
            "the style has two rules named `\(name)`"
        
        case let .invalidRuleName(name):
            "`\(name)` is no name of a rule"
        
        case let .duplicateExtension(name):
            "two languages of the style read `.\(name)`"
        
        case let .propertyWithoutKey(rule, property):
            "the value `\(property)` of `\(rule)` has no key"
        
        case let .duplicateKey(rule, key):
            "two values of `\(rule)` have the key `\(key)`"
        
        case let .reservedKey(rule, key):
            "a value of `\(rule)` has the key `\(key)`, which is not a value's"
        
        case let .invalidKey(rule, key):
            "a value of `\(rule)` has the key `\(key)`, which is not spelled as one is"
        
        case let .invalidStandard(rule, key):
            "the standard of `\(rule)` has no value under `\(key)`"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
