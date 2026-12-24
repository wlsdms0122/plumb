//
//  PluginResponder.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import Lint

/// Answers the questions of the exchange by the rules of a style.
struct PluginResponder {
    // MARK: - Property
    private let name: RuleName
    private let languages: [any Language]
    private let source: StyleSource
    /// The root of the repository that is asked about.
    private let folder: URL
    private let coder = ExchangeCoder()
    
    // MARK: - Initializer
    init(name: RuleName, style: Style, in folder: URL) throws(StyleError) {
        self.name = name
        self.languages = style.languages
        self.source = try StyleSource(style)
        self.folder = folder
    }
    
    // MARK: - Public
    /// The answer to `data`, a question as it is written.
    func answer(_ data: Data) throws -> Data {
        switch try coder.object(Question.self, from: data) {
        case .describe:
            return try coder.data(of: Answer(DescribeAnswer(name: name, declarations: source.declarations)))
        
        case let .settings(question):
            let settings = try question.table(of: source.declarations)
            
            return try coder.data(of: Answer(SettingsAnswer(source.refusals(of: settings))))
        
        case let .judge(question):
            let repository = question.repository(at: folder, in: languages)
            let result = try source.judge(repository, by: try question.table(of: source.declarations))
            let tree = try repository.content(WorkingTree.self)
            
            return try coder.data(of: Answer(JudgeAnswer(result, on: tree)))
        }
    }
    
    // MARK: - Private
}
