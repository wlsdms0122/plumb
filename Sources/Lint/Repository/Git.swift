//
//  Git.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import LintProcess

/// Runs git in a folder.
struct Git {
    // MARK: - Property
    private let folder: URL
    private let environment: [String: String]
    
    // MARK: - Initializer
    init(folder: URL, environment: [String: String] = ProcessInfo.processInfo.environment) {
        self.folder = folder
        // A hook runs with variables that point git at an index and a folder of its own. What git says is read, so it
        // has to be in one language.
        self.environment = environment.filter { !$0.key.hasPrefix("GIT_") }.merging(["LC_ALL": "C"]) { $1 }
    }
    
    // MARK: - Public
    /// What git writes to its output, and what it warns of beside.
    func run(_ arguments: [String]) throws -> (output: Data, warnings: Data) {
        let process = ChildProcess(
            URL(filePath: "/usr/bin/env"),
            arguments: ["git", "-C", folder.path(percentEncoded: false)] + arguments,
            environment: environment
        )
        let result = try process.run()
        guard result.ending == .status(0) else {
            throw RepositoryError.gitFailed(String(decoding: result.error, as: UTF8.self).onOneLine)
        }
        
        return (result.output, result.error)
    }
    
    /// What git writes to its output where that is one line.
    func line(_ arguments: [String]) throws -> String {
        let text = String(decoding: try run(arguments).output, as: UTF8.self)
        
        return text.hasSuffix("\n") ? String(text.dropLast()) : text
    }
    
    // MARK: - Private
}
