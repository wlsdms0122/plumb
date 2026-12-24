//
//  CustomRule.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// A rule that a configuration writes: a regular expression that no line of certain files matches.
struct CustomRule: Sendable {
    // MARK: - Property
    let declaration: RuleDeclaration
    /// As it is written, one that reads.
    let expression: String
    let message: String
    /// The place of the configuration that writes it.
    private let configuration: Path
    private let pattern: Pattern
    
    // MARK: - Initializer
    /// The rule that `value` writes under `name` in the file at `configuration`.
    init(_ value: Value, named name: String, at configuration: Path) throws(ValueError) {
        let key = "custom_rules.\(name)"
        guard RuleName(name).isValid else {
            throw .invalidValue(key: key, reason: "`\(name)` is no name of a rule")
        }
        
        let table = try ValueTable(
            value,
            at: key,
            keys: ["severity", "path", "regex", "message", "reason", "found_in", "not_found_in"]
        )
        guard let severity = Severity(rawValue: try table.string("severity")) else {
            throw .invalidValue(key: table.path(of: "severity"), reason: "it is `error` or `warning`")
        }
        
        let path = try table.string("path")
        guard let pattern = Pattern(path), !pattern.isContent else {
            throw .invalidValue(key: table.path(of: "path"), reason: "`\(path)` is no pattern of paths")
        }
        
        let expression = try table.string("regex")
        let line: LineExpression
        do {
            line = try LineExpression(expression)
        } catch {
            throw .invalidValue(key: table.path(of: "regex"), reason: "it does not read: \(error)")
        }
        
        let found = try Self.examples("found_in", in: table, of: line, areFound: true)
        let notFound = try Self.examples("not_found_in", in: table, of: line, areFound: false)
        let folder = configuration.parent ?? .root
        let place = pattern.text(from: folder)
        self.message = try table.line("message")
        self.expression = expression
        self.configuration = configuration
        self.pattern = pattern
        self.declaration = RuleDeclaration(
            name: RuleName(name),
            sentence: "No line of a file at `\(place)` matches `\(expression)`.",
            reason: try table.line("reason"),
            limitation: "The configuration that writes it is not looked at, and nor is a file that has no text.",
            severity: severity,
            examples: [
                ExampleDeclaration(
                    files: [Path(place): found.joined(separator: "\n")],
                    findings: found.indices.map { Location(Path(place), line: $0 + 1) }
                ),
                ExampleDeclaration(files: [Path(place): notFound.joined(separator: "\n")])
            ],
            folder: folder
        )
    }
    
    // MARK: - Public
    func isAbout(_ file: File) -> Bool {
        file.path != configuration && pattern.matches(file.place, from: declaration.folder)
    }
    
    // MARK: - Private
    /// The lines under `key`, each of which `expression` matches or does not, as `areFound` has it.
    private static func examples(
        _ key: String,
        in table: ValueTable,
        of expression: LineExpression,
        areFound: Bool
    ) throws(ValueError) -> [String] {
        let lines = try table.lines(key)
        guard !lines.isEmpty else {
            throw .invalidValue(key: table.path(of: key), reason: "it is empty, and has at least one line")
        }
        
        for (path, line) in lines where expression.matches(line[...]) != areFound {
            let verb = areFound ? "does not match" : "matches"
            throw .invalidValue(key: path, reason: "the regular expression \(verb) `\(line)`")
        }
        
        return lines.map(\.text)
    }
}
