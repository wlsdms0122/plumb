//
//  SettingEntry.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// The setting of one rule in one configuration.
public struct SettingEntry: Hashable, Sendable {
    // MARK: - Property
    public let rule: RuleName
    /// The folder of the configuration.
    public let folder: Path
    public let setting: Setting
    
    // MARK: - Initializer
    public init(rule: RuleName, folder: Path, setting: Setting) {
        self.rule = rule
        self.folder = folder
        self.setting = setting
    }
    
    // MARK: - Public
    // MARK: - Private
}
