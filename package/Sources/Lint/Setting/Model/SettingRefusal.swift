//
//  SettingRefusal.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// Why a rule does not accept the values that a configuration gives it.
public struct SettingRefusal: Hashable, Sendable {
    // MARK: - Property
    public let rule: RuleName
    /// The folder of the configuration.
    public let folder: Path
    public let reason: String
    
    // MARK: - Initializer
    public init(rule: RuleName, folder: Path, reason: String) {
        self.rule = rule
        self.folder = folder
        self.reason = reason
    }
    
    // MARK: - Public
    // MARK: - Private
}
