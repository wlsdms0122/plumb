//
//  SettingsAnswer.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// Which settings a plugin does not take.
struct SettingsAnswer: Codable {
    struct RefusalObject: Codable {
        let rule: RuleName
        /// The folder of the configuration.
        let folder: Path
        let reason: String
    }
    
    // MARK: - Property
    private let refused: [RefusalObject]
    
    var refusals: [SettingRefusal] {
        refused.map { SettingRefusal(rule: $0.rule, folder: $0.folder, reason: $0.reason) }
    }
    
    // MARK: - Initializer
    init(_ refusals: [SettingRefusal]) {
        refused = refusals.map { RefusalObject(rule: $0.rule, folder: $0.folder, reason: $0.reason) }
    }
    
    // MARK: - Public
    // MARK: - Private
}
