//
//  RuleSource.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// Where some of the rules of a run come from. Nothing that asks one knows which kind it is.
protocol RuleSource: Sendable {
    /// Its rules. No two have one name.
    var declarations: [RuleDeclaration] { get }
    
    /// Those of `settings` that give one of its rules values it does not accept.
    func refusals(of settings: SettingTable) throws -> [SettingRefusal]
    
    /// What each of its rules comes to in `repository`, where none of `settings` is refused.
    func judge(_ repository: Repository, by settings: SettingTable) throws -> [RuleResult]
}
