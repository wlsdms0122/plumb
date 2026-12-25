//
//  Command.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// One thing the tool does.
protocol Command: Sendable {
    /// What the command line calls it.
    var name: String { get }
    /// What it takes, after its name.
    var synopsis: String { get }
    /// What it does, in a line or a few.
    var summary: String { get }
    /// The options it has beside those of every command.
    var options: Set<String> { get }
    
    /// Runs it by the rules of `linter` from `folder`, the one the shell is in.
    func run(_ arguments: ArgumentList, linter: Linter, in folder: URL) throws -> CommandResult
}
