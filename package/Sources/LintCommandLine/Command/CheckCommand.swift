//
//  CheckCommand.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// Reports what the rules of the run find in a repository.
struct CheckCommand: Command {
    // MARK: - Property
    let name = "check"
    let synopsis = "[path ...] [--json] [--plugin program ...]"
    let summary = "Tells what is found in the repository. Paths narrow what is told, never what is read."
    let options: Set<String> = ["--json"]
    
    // MARK: - Initializer
    // MARK: - Public
    func run(_ arguments: ArgumentList, linter: Linter, in folder: URL) throws -> CommandResult {
        let project = try Project(around: folder)
        let paths = try arguments.operands.map(project.path)
        let report = try linter.report(on: project.contents).narrowed(to: paths)
        let output: any Output = arguments.options.contains("--json") ? JSONOutput() : TextOutput()
        
        return CommandResult(output: try output.text(of: report), status: CommandStatus(report))
    }
    
    // MARK: - Private
}
