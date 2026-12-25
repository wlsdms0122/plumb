//
//  RuleCommand.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// Lists the rules of the run, or shows one and the setting it has at a path.
struct RuleCommand: Command {
    // MARK: - Property
    let name = "rule"
    let synopsis = "[name [path]] [--plugin program ...]"
    let summary = "Lists the rules, or shows one, and with a path the setting in force there."
    let options: Set<String> = []
    
    // MARK: - Initializer
    // MARK: - Public
    func run(_ arguments: ArgumentList, linter: Linter, in folder: URL) throws -> CommandResult {
        let output = RuleOutput()
        guard let name = arguments.operands.first else {
            return CommandResult(output: output.list(of: try declarations(by: linter, around: folder)), status: .clean)
        }
        guard arguments.operands.count <= 2 else { throw UsageError.unexpectedArgument(arguments.operands[2]) }
        
        // The repository is not read for a rule that is there without it.
        let given = linter.declarations.first { $0.name.text == name }
        let found = try given ?? declarations(by: linter, around: folder).first { $0.name.text == name }
        guard let rule = found else { throw UsageError.unknownRule(name) }
        
        let text = output.text(of: rule)
        guard arguments.operands.count == 2 else { return CommandResult(output: text, status: .clean) }
        
        let project = try Project(around: folder)
        let path = try project.path(arguments.operands[1])
        let configurations = try linter.configurations(in: project.tree)
        
        return CommandResult(output: text + "\n" + output.text(of: rule, at: path, in: configurations), status: .clean)
    }
    
    // MARK: - Private
    /// The rules of the run, those that the repository around `folder` writes included where there is one.
    private func declarations(by linter: Linter, around folder: URL) throws -> [RuleDeclaration] {
        do {
            return try linter.configurations(in: Project(around: folder).tree).declarations
        } catch ProjectError.repositoryNotFound {
            return linter.declarations
        }
    }
}
