//
//  FixError.swift
//  LintCommandLine
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// Why the fixes there are are not written.
enum FixError: Error, Hashable, CustomStringConvertible {
    /// Git has no text of these files, which `option` would have written all the same.
    case untracked([Path], option: String)
    
    // MARK: - Property
    /// How many files are named at most.
    private static let nameLimit = 3
    
    var description: String {
        switch self {
        case let .untracked(paths, option):
            let names = paths.prefix(Self.nameLimit).map { "`\($0)`" }.joined(separator: ", ")
            let rest = paths.count > Self.nameLimit ? " and \(paths.count - Self.nameLimit) more" : ""
            
            return """
                nothing is written, since git has no text to go back to for \(paths.count) of the files to fix: \
                \(names)\(rest); `git add` them, or give `\(option)`
                """
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
