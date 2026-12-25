//
//  CustomRuleSource.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// The rules that the configurations of a repository write.
struct CustomRuleSource: RuleSource {
    // MARK: - Property
    private let rules: [CustomRule]
    
    var name: RuleName? { nil }
    var declarations: [RuleDeclaration] { rules.map(\.declaration) }
    
    // MARK: - Initializer
    init(_ rules: [CustomRule]) {
        self.rules = rules
    }
    
    // MARK: - Public
    /// None of the rules has a value, so no setting gives them any.
    func refusals(of settings: SettingTable) -> [SettingRefusal] {
        []
    }
    
    func judge(_ repository: Repository, by settings: SettingTable) throws -> RuleSourceResult {
        guard !rules.isEmpty else { return RuleSourceResult(rules: []) }
        
        let files = repository.read(File.self)
        
        let results = try rules.map { rule in
            let read = files.subjects.filter(rule.isAbout)
            let judged = read.filter { file in
                file.text != nil && !settings.isDisabled(rule.declaration.name, at: file.place)
            }
            
            return try RuleResult(
                of: rule.declaration,
                read: read.count,
                judged: judged.count,
                findings: try findings(of: rule, in: judged),
                failures: files.failures,
                in: repository
            )
        }
        
        return RuleSourceResult(rules: results)
    }
    
    // MARK: - Private
    private func findings(of rule: CustomRule, in files: [File]) throws -> [Finding] {
        let expression = try LineExpression(rule.expression)
        
        return files.flatMap { file in
            file.lines.enumerated().filter { expression.matches($0.element) }.map { index, _ in
                Finding(Location(file.path, line: index + 1), rule.message)
            }
        }
    }
}
