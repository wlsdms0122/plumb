//
//  PluginError.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

/// Why a plugin does not answer a question.
public struct PluginError: Error, Hashable, CustomStringConvertible {
    // MARK: - Property
    /// How whoever handed it over calls it.
    public let program: String
    public let reason: String
    
    public var description: String { "the plugin `\(program)` does not answer: \(reason)" }
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
