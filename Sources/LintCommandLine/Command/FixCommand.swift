//
//  FixCommand.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// Writes the fixes there are into the files, and reports what is left. A file that cannot be written does not keep the
/// others from being, and one that git has no text of does.
struct FixCommand: Command {
    // MARK: - Property
    private static let untrackedOption = "--allow-untracked"
    
    let name = "fix"
    let synopsis = "[path ...] [\(Self.untrackedOption)] [--plugin program ...]"
    let summary = """
        Mends what can be mended and tells the rest. Paths narrow both. \
        Without \(Self.untrackedOption) it writes nothing where git has no text of one of the files.
        """
    let options: Set<String> = [Self.untrackedOption]
    
    // MARK: - Initializer
    // MARK: - Public
    func run(_ arguments: ArgumentList, linter: Linter, in folder: URL) throws -> CommandResult {
        let project = try Project(around: folder)
        let paths = try arguments.operands.map(project.path)
        let result = try Fixer(linter: linter).fix(project.contents, at: paths)
        let untracked = arguments.options.contains(Self.untrackedOption) ? [] : try project.untracked(result.files)
        guard untracked.isEmpty else { throw FixError.untracked(untracked, option: Self.untrackedOption) }
        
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
