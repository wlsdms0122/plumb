//
//  RuleSource.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// Where some of the rules of a run come from. Nothing that asks one knows which kind it is.
public protocol RuleSource: Sendable {
    /// What a configuration asks for it by, or none where it is there unasked.
    var name: RuleName? { get }
    /// Its rules. No two have one name.
    var declarations: [RuleDeclaration] { get }
    
    /// Those of `settings` that give one of its rules values it does not accept.
    func refusals(of settings: SettingTable) throws -> [SettingRefusal]
    
    /// What `repository` comes to by its rules, where it refuses none of `settings`.
    func judge(_ repository: Repository, by settings: SettingTable) throws -> RuleSourceResult
}
