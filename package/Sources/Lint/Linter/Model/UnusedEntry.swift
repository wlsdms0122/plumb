//
//  UnusedEntry.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Something a configuration says that nothing in the repository answers to: an exclusion that hides nothing, or a
/// pattern of ignored files that matches none.
public struct UnusedEntry: Hashable, Sendable {
    // MARK: - Property
    /// The place of the file it is written in.
    public let configuration: Path
    /// The rule of an exclusion. An ignored pattern has none.
    public let rule: RuleName?
    /// As it is written there.
    public let pattern: String
    /// The text of an exclusion that has one.
    public let text: String?
    
    // MARK: - Initializer
    init(configuration: Path, ignoring pattern: Pattern) {
        self.configuration = configuration
        self.rule = nil
        self.pattern = pattern.text
        self.text = nil
    }
    
    init(configuration: Path, excluding exclusion: Exclusion) {
        self.configuration = configuration
        self.rule = exclusion.rule
        self.pattern = exclusion.pattern.text
        self.text = exclusion.text
    }
    
    // MARK: - Public
    // MARK: - Private
}
