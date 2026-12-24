//
//  ChildProcess.swift
//  LintProcess
//
//  Created by JSilver on 12/25/26.
//

import Foundation

/// A program that is handed its input and run to its end for what it writes.
public struct ChildProcess {
    // MARK: - Property
    private let executable: URL
    private let arguments: [String]
    private let environment: [String: String]
    /// The one it runs in.
    private let folder: URL?
    private let input: Data
    
    // MARK: - Initializer
    /// - Parameter folder: The one it runs in, or that of this process where there is none.
    public init(
        _ executable: URL,
        arguments: [String] = [],
        environment: [String: String],
        in folder: URL? = nil,
        input: Data = Data()
    ) {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.folder = folder
        self.input = input
    }
    
    // MARK: - Public
    /// Throws where the program does not start.
    public func run() throws -> ChildProcessResult {
        let exchange = FileManager.default.temporaryDirectory.appending(path: "plumb-\(UUID().uuidString)")
        // What is handed over may be nobody else's to read.
        try FileManager.default.createDirectory(
            at: exchange,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        
        defer { try? FileManager.default.removeItem(at: exchange) }
        
        // A pipe holds little. A program that fills the one nobody reads yet would wait without end, and one that ends
        // before it has read all of its own would end this process too.
        let input = exchange.appending(path: "input")
        let output = exchange.appending(path: "output")
        let error = exchange.appending(path: "error")
        for (file, bytes) in [(input, self.input), (output, Data()), (error, Data())] {
            try bytes.write(to: file)
        }
        
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        process.currentDirectoryURL = folder
        process.standardInput = try FileHandle(forReadingFrom: input)
        process.standardOutput = try FileHandle(forWritingTo: output)
        process.standardError = try FileHandle(forWritingTo: error)
        try process.run()
        process.waitUntilExit()
        
        return ChildProcessResult(
            output: try Data(contentsOf: output),
            error: try Data(contentsOf: error),
            ending: process.terminationReason == .uncaughtSignal
                ? .signal(process.terminationStatus)
                : .status(process.terminationStatus)
        )
    }
    
    // MARK: - Private
}
