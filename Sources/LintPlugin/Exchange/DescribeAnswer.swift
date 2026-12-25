//
//  DescribeAnswer.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// Which rules a plugin has.
struct DescribeAnswer: Codable {
    struct RuleObject: Codable {
        let name: RuleName
        let sentence: String
        let reason: String?
        let limitation: String?
        let severity: Severity
        let values: [ValueObject]
        let examples: [ExampleObject]
    }
    
    struct ValueObject: Codable {
        let key: String
        /// What the standard gives it, as TOML writes it.
        let standard: String?
    }
    
    struct ExampleObject: Codable {
        let files: PathTable<String>
        let contents: [String]?
        let configuration: String?
        let findings: [LocationObject]
        let fixed: PathTable<String>?
    }
    
    struct LocationObject: Codable {
        let place: Place
        let line: WholeNumber?
    }
    
    // MARK: - Property
    let name: RuleName
    let rules: [RuleObject]
    
    // MARK: - Initializer
    init(name: RuleName, declarations: [RuleDeclaration]) {
        self.name = name
        self.rules = declarations.map { declaration in
            RuleObject(
                name: declaration.name,
                sentence: declaration.sentence,
                reason: declaration.reason,
                limitation: declaration.limitation,
                severity: declaration.severity,
                values: declaration.form.keys.map { key in
                    ValueObject(key: key, standard: declaration.form.standard[key])
                },
                examples: declaration.examples.map(Self.object)
            )
        }
    }
    
    // MARK: - Public
    /// The rules, where a style could have them.
    func declarations() throws -> [RuleDeclaration] {
        var names: Set<RuleName> = []
        
        return try rules.map { rule in
            guard names.insert(rule.name).inserted else {
                throw ExchangeError.invalidValue(key: "rules", reason: "two are named `\(rule.name)`")
            }
            
            return RuleDeclaration(
                name: rule.name,
                sentence: rule.sentence,
                reason: rule.reason,
                limitation: rule.limitation,
                severity: rule.severity,
                form: try SettingForm(values: rule.values.map { ($0.key, $0.standard) }, of: rule.name),
                examples: rule.examples.map(example)
            )
        }
    }
    
    // MARK: - Private
    private static func object(of example: ExampleDeclaration) -> ExampleObject {
        ExampleObject(
            files: PathTable(example.files),
            contents: example.contents.isEmpty ? nil : example.contents,
            configuration: example.configuration,
            findings: example.findings.map { location in
                LocationObject(place: location.place, line: location.line.map(WholeNumber.init))
            },
            fixed: example.fixed.isEmpty ? nil : PathTable(example.fixed)
        )
    }
    
    private func example(_ object: ExampleObject) -> ExampleDeclaration {
        ExampleDeclaration(
            files: object.files.elements,
            contents: object.contents ?? [],
            configuration: object.configuration,
            findings: object.findings.map { Location($0.place, line: $0.line?.value) },
            fixed: object.fixed?.elements ?? [:]
        )
    }
}
