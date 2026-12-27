//
//  Exception.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Where a rule does not hold, and why.
struct Exception: Hashable {
    // MARK: - Property
    let rule: RuleName
    let pattern: Pattern
    /// The regular expression, as it is written, that a line that is meant matches. Without one the whole place is.
    let expression: String?
    let reason: String
    
    // MARK: - Initializer
    /// The exception that `value` writes under `path`, in a configuration at the root or below it that `rules` are
    /// there for.
    init(_ value: Value, at path: String, isAtRoot: Bool, rules: [RuleName: RuleDeclaration]) throws(ValueError) {
        let table = try ValueTable(value, at: path, keys: ["rule", "path", "regex", "reason"])
        let rule = try table.string("rule")
        guard rules[RuleName(rule)] != nil else {
            throw .invalidValue(key: table.path(of: "rule"), reason: "there is no rule `\(rule)`")
        }
        
        let written = try table.string("path")
        guard let pattern = Pattern(written) else {
            throw .invalidValue(key: table.path(of: "path"), reason: "`\(written)` is no pattern of places")
        }
        guard !pattern.isContent || isAtRoot else {
            throw .invalidValue(
                key: table.path(of: "path"),
                reason: "`\(written)` is no path, and only the configuration at the root speaks of it"
            )
        }
        guard !pattern.isContent || table["regex"] == nil else {
            throw .invalidValue(key: table.path(of: "regex"), reason: "`\(written)` is no file and has no lines")
        }
        
        self.rule = RuleName(rule)
        self.pattern = pattern
        self.expression = table["regex"] == nil ? nil : try LineExpression(under: "regex", in: table).text
        self.reason = try table.reason("reason")
    }
    
    // MARK: - Public
    // MARK: - Private
}
