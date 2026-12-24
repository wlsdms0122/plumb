//
//  Plugin.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import Lint

/// A program that judges a repository by rules of its own, for a command that is handed it. A type that is one and is
/// marked `@main` is all that its executable needs.
public protocol Plugin {
    /// What a configuration asks for it by, spelled as the name of a rule is.
    var name: RuleName { get }
    /// Its rules, and the languages they read. No rule has the name of one the command has.
    var style: Style { get }
    
    init()
}

extension Plugin {
    /// Answers the question on the standard input, and ends with another status than 0 where it cannot.
    public static func main() {
        // What a rule prints would stand in the answer.
        let output = dup(STDOUT_FILENO)
        dup2(STDERR_FILENO, STDOUT_FILENO)
        
        do {
            let plugin = Self()
            let folder = URL(filePath: FileManager.default.currentDirectoryPath, directoryHint: .isDirectory)
            let responder = try PluginResponder(name: plugin.name, style: plugin.style, in: folder)
            let answer = try responder.answer(try FileHandle.standardInput.readToEnd() ?? Data())
            try FileHandle(fileDescriptor: output).write(contentsOf: answer)
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            exit(1)
        }
    }
}
