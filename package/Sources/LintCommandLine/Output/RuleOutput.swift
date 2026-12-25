//
//  RuleOutput.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// What a rule says of itself, for a reader.
struct RuleOutput {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    /// A line for each rule, by name.
    func list(of rules: [RuleDeclaration]) -> String {
        rules.sorted { $0.name < $1.name }
            .map { OutputLine("\($0.name): \($0.severity.rawValue): \($0.sentence)").text }
            .joined()
    }
    
    func text(of rule: RuleDeclaration) -> String {
        let values = rule.form.keys.map { key in
            "    " + (rule.form.standard[key].map { "\(key) = \($0)" } ?? "\(key), which a repository gives")
        }
        
        return lines(
            ["\(rule.name) (\(rule.severity.rawValue))", "", rule.sentence]
                + (rule.reason.map { ["", "Reason: \($0)"] } ?? [])
                + (rule.limitation.map { ["", "Limitation: \($0)"] } ?? [])
                + (values.isEmpty ? [] : ["", "Values:"] + values)
                + rule.examples.flatMap(text)
        )
    }
    
    /// The setting `configurations` have in force at `path`, or what holds where none gives one. Where the place is
    /// ignored, or the rule is not there, it comes to nothing.
    func text(of rule: RuleDeclaration, at path: Path, in configurations: ConfigurationTree) -> String {
        guard path.isUnder(rule.folder) else {
            let writer = rule.folder.appending(Configuration.fileName)
            
            return lines(["Nothing is judged at \(path): the rule is there where \(writer) holds."])
        }
        
        let isIgnored = configurations.isIgnored(path)
        let ending = isIgnored ? ["Nothing is judged there: it is ignored."] : []
        guard let (setting, configuration) = configurations.setting(of: rule.name, at: .path(path)) else {
            let force = rule.form.hasStandard ? "it has its standard" : "it judges nothing until one gives its values"
            
            return lines(["At \(path) no configuration sets it\(isIgnored ? "" : ", and \(force)")."] + ending)
        }
        
        let text = setting.text(of: rule.name).split(separator: "\n").map { "    \($0)" }
        
        return lines(["At \(path), from \(configuration):"] + text + ending)
    }
    
    // MARK: - Private
    private func text(of example: ExampleDeclaration) -> [String] {
        let configuration = example.configuration.map { [Configuration.fileName] + indented($0) } ?? []
        let files = example.files.sorted { $0.key < $1.key }.flatMap { ["\($0.key)"] + indented($0.value) }
        let findings = example.findings.sorted().map { "found at \($0)" }
        let fixed = example.fixed.sorted { $0.key < $1.key }.flatMap { ["\($0.key), fixed"] + indented($0.value) }
        
        return ["", example.findings.isEmpty ? "Nothing is found in:" : "Found in:"]
            + (configuration + files + example.contents + findings + fixed).map { "    \($0)" }
    }
    
    private func indented(_ text: String) -> [String] {
        text.split(separator: "\n", omittingEmptySubsequences: false).map { "    \($0)" }
    }
    
    private func lines(_ lines: [String]) -> String {
        lines.map { line in line.allSatisfy(\.isWhitespace) ? "\n" : OutputLine(line).text }.joined()
    }
}
