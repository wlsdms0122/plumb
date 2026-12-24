//
//  Diagnostic.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A finding with the name and the severity of its rule.
public struct Diagnostic: Hashable, Comparable, Sendable {
    // MARK: - Property
    public let rule: RuleName
    public let severity: Severity
    public let location: Location
    public let message: String
    public let fix: Fix?
    
    // MARK: - Initializer
    init(_ finding: Finding, of description: RuleDescription) {
        self.rule = description.name
        self.severity = description.severity
        self.location = finding.location
        self.message = finding.message
        self.fix = finding.fix
    }
    
    // MARK: - Public
    /// By location, then by rule, then by message, then by the edits of the fix, one without a fix first.
    public static func < (left: Diagnostic, right: Diagnostic) -> Bool {
        guard left.location == right.location else { return left.location < right.location }
        guard left.rule == right.rule else { return left.rule < right.rule }
        guard left.message == right.message else {
            return left.message.utf8.lexicographicallyPrecedes(right.message.utf8)
        }
        guard let fix = left.fix, let other = right.fix else { return left.fix == nil && right.fix != nil }
        
        return fix.edits.lexicographicallyPrecedes(other.edits)
    }
    
    // MARK: - Private
}
