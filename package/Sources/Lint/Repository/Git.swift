//
//  Git.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation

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
        let process = Process()
        let output = Pipe()
        let errors = Pipe()
        process.executableURL = URL(filePath: "/usr/bin/env")
        process.arguments = ["git", "-C", folder.path(percentEncoded: false)] + arguments
        process.environment = environment
        process.standardOutput = output
        process.standardError = errors
        process.standardInput = FileHandle.nullDevice
        try process.run()
        
        let bytes = try output.fileHandleForReading.readToEnd() ?? Data()
        let message = try errors.fileHandleForReading.readToEnd() ?? Data()
        process.waitUntilExit()
        
        guard process.terminationStatus == 0 else {
            let text = String(decoding: message, as: UTF8.self)
            throw RepositoryError.gitFailed(text.onOneLine)
        }
        
        return (bytes, message)
    }
    
    /// What git writes to its output where that is one line.
    func line(_ arguments: [String]) throws -> String {
        let text = String(decoding: try run(arguments).output, as: UTF8.self)
        
        return text.hasSuffix("\n") ? String(text.dropLast()) : text
    }
    
    // MARK: - Private
}
