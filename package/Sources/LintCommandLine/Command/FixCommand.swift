//
//  FixCommand.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// Writes the fixes there are into the files, and reports what is left. A file that cannot be written does not keep the
/// others from being.
struct FixCommand: Command {
    // MARK: - Property
    let name = "fix"
    let synopsis = "[path ...] [--plugin program ...]"
    let summary = "Mends what can be mended and tells the rest. Paths narrow both."
    let options: Set<String> = []
    
    // MARK: - Initializer
    // MARK: - Public
    func run(_ arguments: ArgumentList, linter: Linter, in folder: URL) throws -> CommandResult {
        let project = try Project(around: folder)
        let paths = try arguments.operands.map(project.path)
        let result = try Fixer(linter: linter).fix(project.contents, at: paths)
        var lines: [OutputLine] = []
        var written: [File] = []
        for file in result.files {
            do {
                try project.write(file)
                lines.append(OutputLine("\(file.path): fixed"))
                written.append(file)
            } catch {
                lines.append(OutputLine("\(error.place): unwritten: \(error.reason)"))
            }
        }
        
        let isWritten = written.count == result.files.count
        let report = isWritten
            ? result.report
            : try linter.report(on: project.contents.replacing(project.tree.replacing(written))).narrowed(to: paths)
        
        return CommandResult(
            output: lines.map(\.text).joined() + TextOutput().text(of: report),
            status: isWritten ? CommandStatus(report) : .incomplete
        )
    }
    
    // MARK: - Private
}
