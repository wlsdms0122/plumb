//
//  CommandRunner.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// The command line of a style. An executable target that runs it and prints the result is a tool of its own.
public struct CommandRunner: Sendable {
    // MARK: - Property
    private let name: String
    private let style: Style
    /// In the order the help has them.
    private let commands: [any Command] = [CheckCommand(), FixCommand(), RuleCommand()]
    
    private var help: String {
        let commands = commands.map { "    \(name) \($0.name) \($0.synopsis)\n        \($0.summary)\n" }
        
        return """
            usage:
            \(commands.joined())
            A repository says its own part in \(Configuration.fileName), in any of its folders.
            The exit status is 0 without errors, 1 with, and 2 where not everything was judged or written.

            """
    }
    
    // MARK: - Initializer
    /// - Parameter name: What the shell calls the tool.
    public init(name: String, style: Style) {
        self.name = name
        self.style = style
    }
    
    // MARK: - Public
    /// Runs the command that `words`, those after the name of the tool, ask for from `folder`.
    public func run(_ words: [String], in folder: URL) -> CommandResult {
        do {
            return try result(of: words, in: folder)
        } catch let error as ConfigurationTreeError {
            return refusal(error.errors)
        } catch {
            return refusal([error])
        }
    }
    
    // MARK: - Private
    private func result(of words: [String], in folder: URL) throws -> CommandResult {
        guard let first = words.first else { throw UsageError.commandRequired }
        guard first != "--help" else {
            guard words.count == 1 else { throw UsageError.helpBesideArgument }
            
            return CommandResult(output: help, status: .clean)
        }
        guard let command = commands.first(where: { $0.name == first }) else {
            throw UsageError.unknownCommand(first)
        }
        
        let rest = Array(words.dropFirst())
        guard rest != ["--help"] else {
            return CommandResult(
                output: "usage: \(name) \(command.name) \(command.synopsis)\n\n\(command.summary)\n",
                status: .clean
            )
        }
        
        let arguments = try ArgumentList(rest, options: command.options)
        
        return try command.run(arguments, linter: Linter(style: style), in: folder)
    }
    
    /// A line for each thing that is refused.
    private func refusal(_ errors: [any Error]) -> CommandResult {
        CommandResult(error: errors.map { OutputLine("\(name): \($0)").text }.joined(), status: .incomplete)
    }
}
