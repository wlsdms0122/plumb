//
//  CommandResult.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

/// What a command writes and how it ends.
public struct CommandResult: Hashable, Sendable {
    // MARK: - Property
    public let output: String
    public let error: String
    public let status: CommandStatus
    
    // MARK: - Initializer
    init(output: String = "", error: String = "", status: CommandStatus) {
        self.output = output
        self.error = error
        self.status = status
    }
    
    // MARK: - Public
    // MARK: - Private
}
