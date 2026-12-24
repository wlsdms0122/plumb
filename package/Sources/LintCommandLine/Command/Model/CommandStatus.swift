//
//  CommandStatus.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// What a command tells the shell.
public enum CommandStatus: Int32, Sendable {
    /// The command did all it was asked, and the report it gives has no error and nothing unused.
    case clean = 0
    /// Everything was judged and written, and there is an error or something unused.
    case errors = 1
    /// Something is unread or could not be written, or the command was refused.
    case incomplete = 2
    
    // MARK: - Property
    // MARK: - Initializer
    init(_ report: Report) {
        self = !report.unread.isEmpty ? .incomplete : report.hasErrors ? .errors : .clean
    }
    
    // MARK: - Public
    // MARK: - Private
}
