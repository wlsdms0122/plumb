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
    func list(of rules: [any Rule.Type]) -> String {
        rules.map { $0.description }
            .sorted { $0.name < $1.name }
            .map { OutputLine("\($0.name): \($0.severity.rawValue): \($0.sentence)").text }
            .joined()
    }
    
    func text(of rule: any Rule.Type) throws -> String {
        let description = rule.description
        let form = try SettingForm(of: rule)
        let values = form.keys.map { key in
            "    " + (form.standard[key].map { "\(key) = \($0)" } ?? "\(key), which a repository gives")
        }
        
        return lines(
            ["\(description.name) (\(description.severity.rawValue))", "", description.sentence]
                + ["", "Reason: \(description.reason)"]
                + (description.limitation.map { ["", "Limitation: \($0)"] } ?? [])
                + (values.isEmpty ? [] : ["", "Values:"] + values)
                + description.examples.flatMap(text)
        )
    }
    
    /// The setting `configurations` have in force at `path`, or what holds where none gives one. Where the place is
    /// ignored it comes to nothing.
    func text(of rule: any Rule.Type, at path: Path, in configurations: ConfigurationTree) -> String {
        let name = rule.description.name
        let isIgnored = configurations.isIgnored(path)
        let ending = isIgnored ? ["Nothing is judged there: it is ignored."] : []
        guard let (setting, configuration) = configurations.setting(of: name, at: .path(path)) else {
            let force = rule.standard == nil ? "it judges nothing until one gives its values" : "it has its standard"
            
            return lines(["At \(path) no configuration sets it\(isIgnored ? "" : ", and \(force)")."] + ending)
        }
        
        let text = setting.text(of: name, in: configuration.parent ?? .root).split(separator: "\n").map { "    \($0)" }
        
        return lines(["At \(path), from \(configuration):"] + text + ending)
    }
    
    // MARK: - Private
    private func text(of example: Example) -> [String] {
        let configuration = example.configuration.map { [Configuration.fileName] + indented($0) } ?? []
        let files = example.files.sorted { $0.key < $1.key }.flatMap { ["\($0.key)"] + indented($0.value) }
        let contents = example.contents.map { String(describing: $0) }
        let findings = example.findings.sorted().map { "found at \($0)" }
        let fixed = example.fixed.sorted { $0.key < $1.key }.flatMap { ["\($0.key), fixed"] + indented($0.value) }
        
        return ["", example.findings.isEmpty ? "Nothing is found in:" : "Found in:"]
            + (configuration + files + contents + findings + fixed).map { "    \($0)" }
    }
    
    private func indented(_ text: String) -> [String] {
        text.split(separator: "\n", omittingEmptySubsequences: false).map { "    \($0)" }
    }
    
    private func lines(_ lines: [String]) -> String {
        lines.map { line in line.allSatisfy(\.isWhitespace) ? "\n" : OutputLine(line).text }.joined()
    }
}
