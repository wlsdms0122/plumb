//
//  RuleDeclaration.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// What a run knows of a rule before the rule judges anything, wherever it comes from.
public struct RuleDeclaration: Sendable {
    // MARK: - Property
    public let name: RuleName
    public let sentence: String
    public let reason: String?
    public let limitation: String?
    public let severity: Severity
    /// The values a configuration may give it.
    public let form: SettingForm
    public let examples: [ExampleDeclaration]
    /// The rule is there for the configurations in this folder and below it.
    public let folder: Path
    
    // MARK: - Initializer
    public init(
        name: RuleName,
        sentence: String,
        reason: String?,
        limitation: String?,
        severity: Severity,
        form: SettingForm = SettingForm(),
        examples: [ExampleDeclaration],
        folder: Path = .root
    ) {
        self.name = name
        self.sentence = sentence
        self.reason = reason
        self.limitation = limitation
        self.severity = severity
        self.form = form
        self.examples = examples
        self.folder = folder
    }
    
    init(_ rule: any Rule.Type) throws(StyleError) {
        let description = rule.description
        name = description.name
        sentence = description.sentence
        reason = description.reason
        limitation = description.limitation
        severity = description.severity
        form = try SettingForm(of: rule)
        examples = description.examples.map { ExampleDeclaration($0) }
        folder = .root
    }
    
    // MARK: - Public
    // MARK: - Private
}
