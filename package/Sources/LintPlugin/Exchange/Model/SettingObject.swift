//
//  SettingObject.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// The setting of one rule in one configuration, as the exchange has it: whether the rule is enabled, or its values as
/// a TOML document.
struct SettingObject: Codable {
    // MARK: - Property
    let rule: RuleName
    /// The folder of the configuration.
    let folder: Path
    let enabled: Bool?
    let values: String?
    
    // MARK: - Initializer
    init(_ entry: SettingEntry) {
        rule = entry.rule
        folder = entry.folder
        switch entry.setting {
        case .enabled:
            enabled = true
            values = nil
        
        case .disabled:
            enabled = false
            values = nil
        
        case let .values(document):
            enabled = nil
            values = document.text
        }
    }
    
    // MARK: - Public
    /// The setting of one of `declarations`. Why a rule is disabled is not said.
    func entry(of declarations: [RuleDeclaration]) throws -> SettingEntry {
        guard let declaration = declarations.first(where: { $0.name == rule }) else {
            throw ExchangeError.invalidValue(key: "settings", reason: "there is no rule `\(rule)`")
        }
        
        let setting: Setting
        switch (enabled, values) {
        case (true, nil):
            setting = .enabled
        
        case (false, nil):
            setting = .disabled(reason: "")
        
        case let (nil, text?):
            setting = .values(try SettingDocument(text, of: declaration.form, named: rule))
        
        default:
            throw ExchangeError.invalidValue(key: "settings", reason: "one has either `enabled` or `values`")
        }
        
        return SettingEntry(rule: rule, folder: folder, setting: setting)
    }
    
    // MARK: - Private
}
