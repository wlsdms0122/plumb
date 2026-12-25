//
//  SettingsQuestion.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// Asks which settings that give a rule values the rule does not accept.
struct SettingsQuestion: Codable {
    // MARK: - Property
    let settings: [SettingObject]
    
    // MARK: - Initializer
    init(_ entries: [SettingEntry]) {
        settings = entries.map { SettingObject($0) }
    }
    
    // MARK: - Public
    /// The settings, each of one of `declarations`.
    func table(of declarations: [RuleDeclaration]) throws -> SettingTable {
        SettingTable(try settings.map { try $0.entry(of: declarations) })
    }
    
    // MARK: - Private
}
