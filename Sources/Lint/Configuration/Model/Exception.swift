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
    /// The text of the line that is meant, without the white space at its ends. Without one the whole place is.
    let text: String?
    let reason: String
    
    // MARK: - Initializer
    /// The exception that `value` writes under `path`, in a configuration at the root or below it that `rules` are
    /// there for.
    init(_ value: Value, at path: String, isAtRoot: Bool, rules: [RuleName: RuleDeclaration]) throws(ValueError) {
        let table = try ValueTable(value, at: path, keys: ["rule", "path", "text", "reason"])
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
        guard !pattern.isContent || table["text"] == nil else {
            throw .invalidValue(key: table.path(of: "text"), reason: "`\(written)` is no file and has no lines")
        }
        
        self.rule = RuleName(rule)
        self.pattern = pattern
        self.text = table["text"] == nil ? nil : try table.string("text")
        self.reason = try table.reason("reason")
    }
    
    // MARK: - Public
    // MARK: - Private
}
