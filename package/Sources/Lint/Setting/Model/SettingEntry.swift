//
//  SettingEntry.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// The setting of one rule in one configuration.
struct SettingEntry: Hashable, Sendable {
    // MARK: - Property
    let rule: RuleName
    /// The folder of the configuration.
    let folder: Path
    let setting: Setting
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
