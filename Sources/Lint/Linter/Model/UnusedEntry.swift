//
//  UnusedEntry.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Something a configuration says that nothing in the repository answers to: an exception that hides nothing, or a
/// pattern of ignored files that matches none.
public struct UnusedEntry: Hashable, Sendable {
    // MARK: - Property
    /// The place of the file it is written in.
    public let configuration: Path
    /// The rule of an exception. An ignored pattern has none.
    public let rule: RuleName?
    /// As it is written there.
    public let pattern: String
    /// The regular expression of an exception that has one, as it is written there.
    public let expression: String?
    
    // MARK: - Initializer
    init(configuration: Path, ignoring pattern: Pattern) {
        self.configuration = configuration
        self.rule = nil
        self.pattern = pattern.text
        self.expression = nil
    }
    
    init(configuration: Path, excepting exception: Exception) {
        self.configuration = configuration
        self.rule = exception.rule
        self.pattern = exception.pattern.text
        self.expression = exception.expression
    }
    
    // MARK: - Public
    // MARK: - Private
}
