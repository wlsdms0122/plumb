//
//  ChildProcess.swift
//  LintProcess
//
//  Created by JSilver on 12/25/26.
//

import Foundation

/// A program that is run to its end for what it writes.
public struct ChildProcess {
    // MARK: - Property
    private let executable: URL
    private let arguments: [String]
    private let environment: [String: String]
    
    // MARK: - Initializer
    public init(_ executable: URL, arguments: [String], environment: [String: String]) {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
    }
    
    // MARK: - Public
    /// Throws where the program does not start.
    public func run() throws -> ChildProcessResult {
        let folder = FileManager.default.temporaryDirectory.appending(path: "plumb-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        
        defer { try? FileManager.default.removeItem(at: folder) }
        
        // A pipe holds little: a program that fills the one nobody reads yet would wait without end.
        let output = folder.appending(path: "output")
        let error = folder.appending(path: "error")
        for file in [output, error] {
            try Data().write(to: file)
        }
        
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = try FileHandle(forWritingTo: output)
        process.standardError = try FileHandle(forWritingTo: error)
        try process.run()
        process.waitUntilExit()
        
        return ChildProcessResult(
            output: try Data(contentsOf: output),
            error: try Data(contentsOf: error),
            status: process.terminationStatus
        )
    }
    
    // MARK: - Private
}
