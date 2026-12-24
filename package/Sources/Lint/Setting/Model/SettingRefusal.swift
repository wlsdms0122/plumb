//
//  SettingRefusal.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// Why a rule does not accept the values that a configuration gives it.
struct SettingRefusal: Hashable, Sendable {
    // MARK: - Property
    let rule: RuleName
    /// The folder of the configuration.
    let folder: Path
    let reason: String
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
