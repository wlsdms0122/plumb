//
//  CustomRuleTests.swift
//  LintTests
//
//  Created by JSilver on 12/25/26.
//

import Foundation
@testable import Lint
import LintTestSupport
import Testing

@Suite("CustomRule")
struct CustomRuleTests {
    // MARK: - Property
    private let style = Style(languages: [], rules: [WordBan.self])
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Each line that is matched is found once, in the files the path matches from the folder of the configuration")
    func findsLines() throws {
        // Given
        let sut = try Linter(style: style)
        let contents = contents([
            "a/plumb.toml": rule(severity: "warning", path: "Sources/**"),
            "a/Sources/a.txt": "print(1); print(2)\nlog(1)\n  Swift.print(3)\r\nfootprint(4)",
            "a/Sources/deep/a.txt": "\nprint(1)",
            "a/a.txt": "print(1)",
            "Sources/a.txt": "print(1)"
        ])
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.map(\.location.description) == [
            "a/Sources/a.txt:1", "a/Sources/a.txt:3", "a/Sources/deep/a.txt:2"
        ])
        #expect(Set(report.diagnostics.map(\.message)) == ["log it"])
        #expect(report.diagnostics.allSatisfy { $0.rule == "no-print" && $0.severity == .warning && $0.fix == nil })
        #expect(report.judgements.first == Judgement(rule: "no-print", read: 2, judged: 2, hidden: 0))
    }
    
    @Test("A line is without the carriage return at its end, and an expression has no option set", arguments: [
        ("d$", "bad", "bad\r\n", 1),
        ("\\r", "a\\rb", "bad\r\n", 0),
        ("BAD", "BAD", "bad", 0),
        ("(?i)BAD", "bad", "bad", 1),
        ("^b", "b", "a\nb", 1)
    ])
    func matchesLine(regex: String, example: String, text: String, count: Int) throws {
        // Given
        let configuration = """
            [custom_rules.no-print]
            severity = "error"
            path = "**"
            regex = '\(regex)'
            message = "log it"
            reason = "It is a test."
            found_in = ["\(example)"]
            not_found_in = ["x"]
            """
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents(["plumb.toml": configuration, "a.txt": text]))
        
        // Then
        #expect(report.diagnostics.filter { $0.rule == "no-print" }.count == count)
    }
    
    @Test("The configuration that writes a rule is not about itself, and another is")
    func passesOverItsConfiguration() throws {
        // Given
        let sut = try Linter(style: style)
        let contents = contents(["plumb.toml": rule(path: "**"), "a/plumb.toml": "# print(1)"])
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.map(\.location.description) == ["a/plumb.toml:1"])
    }
    
    @Test("A rule is disabled below, and enabled again further below, as any other")
    func followsSettings() throws {
        // Given
        let sut = try Linter(style: style)
        let contents = contents([
            "plumb.toml": rule(path: "**/*.txt"),
            "a/plumb.toml": "rules.no-print = { enabled = false, reason = \"It is old.\" }",
            "a/b/plumb.toml": "rules.no-print = { enabled = true }",
            "a.txt": "print(1)",
            "a/a.txt": "print(1)",
            "a/b/a.txt": "print(1)"
        ])
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.map(\.location.description) == ["a.txt:1", "a/b/a.txt:1"])
        #expect(report.judgements.first == Judgement(rule: "no-print", read: 3, judged: 2, hidden: 0))
    }
    
    @Test("A file without a text is read and not judged, and an exception hides what is found")
    func tellsWhatItJudged() throws {
        // Given
        let configuration = rule(path: "Sources/**") + """
            
            [[exceptions]]
            rule = "no-print"
            path = "Sources/a.txt"
            reason = "It is old."
            """
        let sut = try Linter(style: style)
        let contents = ContentSet([WorkingTree(files: [
            File(path: "plumb.toml", text: configuration),
            File(path: "Sources/a.txt", text: "print(1)"),
            File(path: "Sources/image.png", bytes: Data([0xFF]))
        ])])
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.isEmpty)
        #expect(report.unused.isEmpty)
        #expect(report.judgements.first == Judgement(rule: "no-print", read: 2, judged: 1, hidden: 1))
    }
    
    @Test("A rule tells what it is from what its table says")
    func declaresItself() throws {
        // Given
        let tree = WorkingTree(files: [File(path: "a/plumb.toml", text: rule(path: "**/*.txt"))])
        
        // When
        let configurations = try ConfigurationTree(of: tree, sources: [])
        
        // Then
        let sut = try #require(configurations.declarations.first)
        #expect(sut.sentence == "No line of a file at `a/**/*.txt` matches `\\bprint\\(`.")
        #expect(sut.reason == "It is a test.")
        #expect(
            sut.limitation
                == "The configuration that writes it is not looked at, and nor is a file that has no text."
        )
        #expect(sut.folder == "a")
        #expect(sut.form.keys.isEmpty)
        #expect(sut.form.hasStandard)
        #expect(sut.examples.map(\.files) == [["a/**/*.txt": "print(1)\nx.print(2)"], ["a/**/*.txt": "log(1)"]])
        #expect(sut.examples.map(\.findings) == [
            [Location("a/**/*.txt", line: 1), Location("a/**/*.txt", line: 2)], []
        ])
    }
    
    @Test("A rule has the reason and the examples its table gives, and may have none", arguments: [
        ([], nil, []),
        (["reason = \"It is a test.\""], "It is a test.", []),
        (["found_in = [\"print(1)\"]"], nil, [[Location("**", line: 1)]]),
        (["found_in = []", "not_found_in = [\"log(1)\"]"], nil, [[]])
    ] as [([String], String?, [[Location]])])
    func needsNoReasonAndNoExamples(lines: [String], reason: String?, findings: [[Location]]) throws {
        // Given
        let required = rule(path: "**").split(separator: "\n").prefix(5).map(String.init)
        let text = (required + lines).joined(separator: "\n")
        let tree = WorkingTree(files: [File(path: "plumb.toml", text: text)])
        
        // When
        let configurations = try ConfigurationTree(of: tree, sources: [])
        
        // Then
        let sut = try #require(configurations.declarations.first)
        #expect(sut.reason == reason)
        #expect(sut.examples.map(\.findings) == findings)
    }
    
    @Test("What a table has wrong is an error that names the key", arguments: [
        ("severity", nil, "`custom_rules.no-print.severity` is missing"),
        ("severity", "\"note\"", "`custom_rules.no-print.severity`: it is `error` or `warning`"),
        ("path", "\"/a\"", "`custom_rules.no-print.path`: `/a` is no pattern of paths"),
        ("path", "\"commit:1a\"", "`custom_rules.no-print.path`: `commit:1a` is no pattern of paths"),
        ("message", "\" \"", "`custom_rules.no-print.message`: there is nothing in it"),
        ("message", "\"a\\nb\"", "`custom_rules.no-print.message`: it is more than one line"),
        ("reason", "\"\"", "`custom_rules.no-print.reason`: there is nothing in it"),
        ("reason", "\"a\\r\\nb\"", "`custom_rules.no-print.reason`: it is more than one line"),
        ("found_in", "1", "`custom_rules.no-print.found_in`: it is an array and not integer"),
        ("found_in", "[1]", "`custom_rules.no-print.found_in[0]`: it is a string and not integer"),
        ("found_in", "[\"a\\nb\"]", "`custom_rules.no-print.found_in[0]`: it is more than one line"),
        (
            "found_in",
            "[\"print(1)\", \"log(1)\"]",
            "`custom_rules.no-print.found_in[1]`: the regular expression does not match `log(1)`"
        ),
        (
            "not_found_in",
            "[\"print(1)\"]",
            "`custom_rules.no-print.not_found_in[0]`: the regular expression matches `print(1)`"
        ),
        ("limit", "1", "there is no key `custom_rules.no-print.limit`")
    ])
    func refusesMistake(key: String, value: String?, expected: String) {
        // Given
        let lines = rule(path: "**").split(separator: "\n").filter { !$0.hasPrefix("\(key) =") }
        let text = (lines.map(String.init) + (value.map { ["\(key) = \($0)"] } ?? [])).joined(separator: "\n")
        let tree = WorkingTree(files: [File(path: "plumb.toml", text: text)])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: []) }
        
        // Then
        #expect(error?.description == "plumb.toml: \(expected)")
    }
    
    @Test("A regular expression that does not read is refused")
    func refusesBrokenExpression() {
        // Given
        let text = rule(path: "**").replacing("'\\bprint\\('", with: "'('")
        let tree = WorkingTree(files: [File(path: "plumb.toml", text: text)])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: []) }
        
        // Then
        #expect(error?.description.hasPrefix("plumb.toml: `custom_rules.no-print.regex`: it does not read: ") == true)
    }
    
    @Test("A name that is none, or that a rule of the style has, is refused", arguments: [
        ("No-Print", "`custom_rules.No-Print`: `No-Print` is no name of a rule"),
        ("word-ban", "`custom_rules.word-ban`: another rule has the name")
    ])
    func refusesName(name: String, expected: String) {
        // Given
        let tree = WorkingTree(files: [File(path: "plumb.toml", text: rule(name: name, path: "**"))])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) {
            try sut.init(of: tree, sources: [StyleSource(style)])
        }
        
        // Then
        #expect(error?.description == "plumb.toml: \(expected)")
    }
    
    @Test("Configurations that give their rules one name are each refused, once all read otherwise", arguments: [
        ("", ["a/b/plumb.toml", "b/plumb.toml"]),
        ("ruels = {}", ["b/c/plumb.toml"])
    ])
    func refusesSharedName(text: String, expected: [Path]) {
        // Given
        let tree = WorkingTree(files: [
            File(path: "a/b/plumb.toml", text: rule(path: "**")),
            File(path: "b/plumb.toml", text: rule(path: "**")),
            File(path: "b/c/plumb.toml", text: text),
            File(path: "c/plumb.toml", text: rule(name: "no-log", path: "**"))
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: []) }
        
        // Then
        #expect(error?.errors.map(\.path) == expected)
    }
    
    @Test("A rule is there for the configuration that writes it and those below, and for no other", arguments: [
        ("a/b/plumb.toml", true), ("plumb.toml", false), ("b/plumb.toml", false), ("ab/plumb.toml", false)
    ])
    func isThereBelow(path: Path, isThere: Bool) {
        // Given
        let texts = [
            "rules.no-print = { enabled = true }",
            "exceptions = [{ rule = \"no-print\", path = \"a\", reason = \"It is old.\" }]"
        ]
        let trees = texts.map { text in
            WorkingTree(files: [
                File(path: "a/plumb.toml", text: rule(path: "**")),
                File(path: path, text: text)
            ])
        }
        let sut = ConfigurationTree.self
        
        // When
        let errors = trees.map { tree -> String? in
            do {
                _ = try sut.init(of: tree, sources: [])
                return nil
            } catch {
                return "\(error)"
            }
        }
        
        // Then
        #expect(errors == (isThere ? [nil, nil] : [
            "\(path): `rules.no-print`: there is no rule `no-print`",
            "\(path): `exceptions[0].rule`: there is no rule `no-print`"
        ]))
    }
    
    @Test("A rule has no values, so a setting gives it none")
    func takesNoValues() {
        // Given
        let text = rule(path: "**") + "\n[rules.no-print]\nlimit = 1"
        let tree = WorkingTree(files: [File(path: "plumb.toml", text: text)])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: []) }
        
        // Then
        #expect(error?.description == "plumb.toml: there is no key `rules.no-print.limit`")
    }
    
    // MARK: - Public
    // MARK: - Private
    private func rule(name: String = "no-print", severity: String = "error", path: String) -> String {
        """
        [custom_rules.\(name)]
        severity = "\(severity)"
        path = "\(path)"
        regex = '\\bprint\\('
        message = "log it"
        reason = "It is a test."
        found_in = ["print(1)", "x.print(2)"]
        not_found_in = ["log(1)"]
        """
    }
    
    private func contents(_ files: [Path: String]) -> ContentSet {
        ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })])
    }
}
