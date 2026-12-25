//
//  PluginProgram.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import Lint

/// The rules of a plugin, which it is asked for in processes of its own.
public struct PluginProgram: RuleSource {
    // MARK: - Property
    /// What a configuration asks for it by.
    public let name: RuleName?
    public let declarations: [RuleDeclaration]
    private let client: PluginClient
    
    // MARK: - Initializer
    /// Asks the plugin which rules it has.
    /// - Parameter program: How whoever hands it over calls it, for the refusal that names it.
    /// - Parameter folder: The root of the repository, or the one that is worked in where there is none.
    public init(
        at executable: URL,
        called program: String,
        in folder: URL,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) throws(PluginError) {
        let client = PluginClient(at: executable, called: program, in: folder, environment: environment)
        let answer = try client.answer(to: .describe, as: DescribeAnswer.self)
        
        self.name = answer.name
        self.declarations = try client.reading(answer.declarations)
        self.client = client
    }
    
    // MARK: - Public
    public func refusals(of settings: SettingTable) throws -> [SettingRefusal] {
        var asked: [SettingEntry] = []
        var refusals: [SettingRefusal] = []
        for entry in declarations.flatMap({ settings.entries(of: $0.name) }) {
            guard case let .values(document) = entry.setting else { continue }
            
            if let key = document.momentKey {
                let reason = "`rules.\(entry.rule).\(key)`: no value of a rule is a date or a time"
                refusals.append(SettingRefusal(rule: entry.rule, folder: entry.folder, reason: reason))
            } else {
                asked.append(entry)
            }
        }
        guard !asked.isEmpty else { return refusals }
        
        let answer = try client.answer(to: .settings(SettingsQuestion(asked)), as: SettingsAnswer.self)
        for refusal in answer.refusals {
            guard asked.contains(where: { $0.rule == refusal.rule && $0.folder == refusal.folder }) else {
                throw client.error("it was not asked about `\(refusal.rule)` in \(refusal.folder)")
            }
        }
        
        return refusals + answer.refusals
    }
    
    public func judge(_ repository: Repository, by settings: SettingTable) throws -> RuleSourceResult {
        let entries = declarations.flatMap { settings.entries(of: $0.name) }
        let question = try JudgeQuestion(on: repository, by: entries)
        let answer = try client.answer(to: .judge(question), as: JudgeAnswer.self)
        let result = try client.reading { try answer.result(of: declarations, on: repository) }
        
        return RuleSourceResult(rules: result.rules, unread: question.failures, unrooted: result.unrooted)
    }
    
    // MARK: - Private
}
