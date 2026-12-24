//
//  FixerError.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Why the fixes of the rules of a run do not come to an end.
public enum FixerError: Error, Equatable, CustomStringConvertible {
    /// There is something to fix after as many rounds as there are. The last one applied fixes of these rules.
    case fixesUnending(rules: [RuleName])
    
    // MARK: - Property
    public var description: String {
        switch self {
        case let .fixesUnending(rules):
            """
            after \(Fixer.roundLimit) rounds there is still something to fix, \
            by \(rules.map(\.text).joined(separator: ", "))
            """
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
