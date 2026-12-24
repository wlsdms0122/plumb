//
//  ChildProcessEnding.swift
//  LintProcess
//
//  Created by JSilver on 12/25/26.
//

/// How a program came to its end.
public enum ChildProcessEnding: Hashable, CustomStringConvertible {
    /// It ended by itself.
    case status(Int32)
    /// The system ended it.
    case signal(Int32)
    
    // MARK: - Property
    public var description: String {
        switch self {
        case let .status(number): "status \(number)"
        case let .signal(number): "signal \(number)"
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
