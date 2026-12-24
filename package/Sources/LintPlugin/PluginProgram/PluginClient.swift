//
//  PluginClient.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import LintProcess

/// Puts one question at a time to a plugin, each in a process of its own.
struct PluginClient {
    // MARK: - Property
    private let executable: URL
    /// How whoever hands it over calls it.
    private let program: String
    private let folder: URL
    private let environment: [String: String]
    private let coder = ExchangeCoder()
    
    // MARK: - Initializer
    init(at executable: URL, called program: String, in folder: URL, environment: [String: String]) {
        self.executable = executable
        self.program = program
        self.folder = folder
        // In a hook they are those of the repository it is a hook of.
        self.environment = environment.filter { !$0.key.hasPrefix("GIT_") }
    }
    
    // MARK: - Public
    func answer<Body: Codable>(to question: Question, as type: Body.Type) throws(PluginError) -> Body {
        let result: ChildProcessResult
        do {
            let input = try coder.data(of: question)
            result = try ChildProcess(executable, environment: environment, in: folder, input: input).run()
        } catch {
            throw self.error("it does not start: \(error.localizedDescription)")
        }
        guard result.ending == .status(0) else {
            throw error(firstLine(of: result.error) ?? result.ending.description)
        }
        
        return try reading { try coder.object(Answer<Body>.self, from: result.output).body }
    }
    
    /// What `body` makes of an answer. Where it throws, the plugin did not answer.
    func reading<Value>(_ body: () throws -> Value) throws(PluginError) -> Value {
        do {
            return try body()
        } catch {
            throw self.error("\(error)")
        }
    }
    
    func error(_ reason: String) -> PluginError {
        PluginError(program: program, reason: reason)
    }
    
    // MARK: - Private
    /// The first line of `bytes` with something in it other than a space, a tab and a carriage return.
    private func firstLine(of bytes: Data) -> String? {
        bytes.split(separator: UInt8(ascii: "\n"))
            .first { line in !line.allSatisfy(Data(" \t\r".utf8).contains) }
            .map { String(decoding: $0, as: UTF8.self) }
    }
}
