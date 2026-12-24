//
//  ExampleVerifier.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Holds every rule of a style to its examples, so that a rule in the list is a rule tested.
///
/// ```swift
/// #expect(try ExampleVerifier(style: style).failures().isEmpty)
/// ```
public struct ExampleVerifier: Sendable {
    // MARK: - Property
    private let style: Style
    
    // MARK: - Initializer
    public init(style: Style) throws(StyleError) {
        try StyleValidator().validate(style)
        self.style = style
    }
    
    // MARK: - Public
    public func failures() -> [ExampleFailure] {
        style.rules.flatMap(failures)
    }
    
    // MARK: - Private
    private func failures(of rule: any Rule.Type) -> [ExampleFailure] {
        let description = rule.description
        var reasons: [(example: Int?, reason: String)] = []
        if description.examples.allSatisfy(\.findings.isEmpty) {
            reasons.append((nil, "no example has a finding"))
        }
        if !description.examples.contains(where: \.findings.isEmpty) {
            reasons.append((nil, "no example is without one"))
        }
        for (index, example) in description.examples.enumerated() {
            do {
                reasons += try self.reasons(example, of: rule).map { (index + 1, $0) }
            } catch {
                reasons.append((index + 1, String(describing: error)))
            }
        }
        
        return reasons.map { ExampleFailure(rule: description.name, example: $0.example, reason: $0.reason) }
    }
    
    /// The ways `example` does not hold, judged by `rule` alone.
    private func reasons(_ example: Example, of rule: any Rule.Type) throws -> [String] {
        let linter = try Linter(style: Style(languages: style.languages, rules: [rule]))
        let contents = ContentSet([tree(of: example)] + example.contents)
        let report = try linter.report(on: contents)
        
        var reasons = report.unread.map { "\($0.place) is unread: \($0.reason)" }
        if report.judgements.allSatisfy({ $0.judged == 0 }) {
            reasons.append("it shows the rule nothing to judge")
        }
        if report.diagnostics.contains(where: { $0.severity == .warning && $0.fix != nil }) {
            reasons.append("a finding has a fix, and a warning leaves it open whether anything is wrong")
        }
        
        let found = report.diagnostics.map(\.location).sorted()
        let expected = example.findings.sorted()
        if found != expected {
            reasons.append("found \(list(found)), expected \(list(expected))")
        }
        
        let fixed = Dictionary(uniqueKeysWithValues: try Fixer(linter: linter).fix(contents).files.map { file in
            (file.path, file.text ?? "")
        })
        if fixed != example.fixed {
            reasons.append(
                example.fixed.isEmpty
                    ? "a finding has a fix, and the example does not show it"
                    : "the fixes leave \(list(fixed)), expected \(list(example.fixed))"
            )
        }
        
        return reasons
    }
    
    private func tree(of example: Example) -> WorkingTree {
        var files = example.files
        if let configuration = example.configuration {
            files[Path(Configuration.fileName)] = configuration
        }
        
        return WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })
    }
    
    private func list(_ locations: [Location]) -> String {
        locations.isEmpty ? "nothing" : locations.map(\.description).joined(separator: ", ")
    }
    
    private func list(_ texts: [Path: String]) -> String {
        guard !texts.isEmpty else { return "nothing changed" }
        
        return texts.sorted { $0.key < $1.key }.map { "\($0.key) as \(Value.string($0.value).text)" }
            .joined(separator: ", ")
    }
}
