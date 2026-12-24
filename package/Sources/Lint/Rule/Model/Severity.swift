//
//  Severity.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// How sure a rule is of what it finds.
public enum Severity: String, Hashable, Codable, Sendable {
    /// The sentence is false there.
    case error
    /// A person has to judge. No finding of such a rule has a fix.
    case warning
}
