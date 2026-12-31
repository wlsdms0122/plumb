//
//  PluginCommandTests.swift
//  LintCommandLineTests
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import Lint
import LintCommandLine
import LintTestSupport
import Testing

@Suite("CommandRunner with plugins", .timeLimit(.minutes(1)))
struct PluginCommandTests {
    // MARK: - Property
    private let sut = CommandRunner(name: "tool", style: Style(languages: [ToyLanguage()], rules: [WordBan.self]))
    private let toy = ["--plugin", BuiltProduct("ToyPlugin").location.path(percentEncoded: false)]
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The rules of a plugin are judged, set and hidden as those of the style are, in one report")
    func checks() throws {
        // Given
        let repository = try repository([
            "plumb.toml": """
                plugins = ["toy-plugin"]
                source_roots = ["App"]

                [rules.byte-limit]
                limit = 1

                [[exceptions]]
                rule = "letter-ban"
                path = "old.txt"
                regex = "x"
                reason = "It is old."

                [[exceptions]]
                rule = "letter-ban"
                path = "gone.txt"
                reason = "It is old."

                [[exceptions]]
                rule = "letter-ban"
                path = "plumb.toml"
                reason = "It is a test."
                """,
            "App/plumb.toml": "rules.letter-ban = { letter = \"y\" }",
            "App/a.toy": "bad\nx y",
            "b.toy": "x",
            "old.txt": "x"
        ])
        try repository.write(Data([0xFF, 0xFE]), to: "c.png")
        
        // When
        let result = sut.run(["check"] + toy, in: repository.folder)
        
        // Then
        #expect(result.output == """
            App/a.toy:1: error: it has `bad` [word-ban]
            App/a.toy:2: error: it has `y` [letter-ban]
            App/plumb.toml:1: error: it has `y` [letter-ban]
            b.toy:1: error: it has `x` [letter-ban]
            c.png: warning: it has 2 bytes [byte-limit]
            plumb.toml: unused: letter-ban at gone.txt
            b.toy: unrooted
            letter-ban: judged 6 of 6, 2 hidden
            4 errors, 1 warnings, 4 fixable, 1 unused, 0 unread, 0 ignored, 3 rules

            """)
        #expect(result.error.isEmpty)
        #expect(result.status == .errors)
    }
    
    @Test("A fix of a plugin and one of the style that touch it are applied in rounds, on the texts of each round")
    func fixes() throws {
        // Given
        let repository = try repository(["a.txt": "axbad", "b/a.txt": "\u{E9}\r\nx", "c.txt": "baxd"])
        try repository.git("add", ".")
        
        // When
        let result = sut.run(["fix"] + toy + ["a.txt", "c.txt"], in: repository.folder)
        
        // Then
        #expect(try ["a.txt", "b/a.txt", "c.txt"].map(repository.read) == ["a", "\u{E9}\r\nx", ""])
        #expect(result.output == """
            a.txt: fixed
            c.txt: fixed
            byte-limit: judged 0 of 3, 0 hidden
            0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 0 ignored, 3 rules

            """)
        #expect(result.status == .clean)
    }
    
    @Test("The rules of a plugin are listed and shown, without a repository and with the setting in one")
    func showsRules() throws {
        // Given
        let repository = try repository(["a/plumb.toml": "rules.letter-ban = { letter = \"y\" }", "a/b.txt": ""])
        
        // When
        let list = sut.run(["rule"] + toy, in: FileManager.default.temporaryDirectory)
        let rule = sut.run(["rule", "byte-limit"] + toy, in: FileManager.default.temporaryDirectory)
        let setting = sut.run(["rule"] + toy + ["letter-ban", "a/b.txt"], in: repository.folder)
        
        // Then
        #expect(list.output == """
            byte-limit: warning: No file without a text has more than `limit` bytes.
            letter-ban: error: No text has the `letter`.
            word-ban: error: No line has the word.

            """)
        #expect(rule.output == """
            byte-limit (warning)

            No file without a text has more than `limit` bytes.

            Reason: A test needs a rule without a standard.

            Limitation: A file with a text is not looked at.

            Values:
                limit, which a repository gives

            Nothing is found in:
                plumb.toml
                    [rules.byte-limit]
                    limit = 1
                a.txt


            """)
        #expect(setting.output.hasSuffix(
            "\n\nAt a/b.txt, from a/plumb.toml:\n    [rules.letter-ban]\n    letter = \"y\"\n"
        ))
        #expect([list, rule, setting].allSatisfy { $0.status == .clean && $0.error.isEmpty })
    }
    
    @Test("`rule` never asks a plugin to judge")
    func leavesUnjudged() throws {
        // Given
        let plugin = try ScriptedPlugin(settings: ScriptedPlugin.answer("\"refused\": []"))
        let repository = try repository(["plumb.toml": "rules.line-ban = { limit = 2 }"])
        let words = ["--plugin", plugin.location.path(percentEncoded: false)]
        
        // When
        let results = [["rule"], ["rule", "line-ban"], ["rule", "line-ban", "."], ["check"]].map {
            sut.run($0 + words, in: repository.folder)
        }
        
        // Then
        #expect(results.map(\.status) == [.clean, .clean, .clean, .incomplete])
        #expect(results.last?.error.contains("\"question\":\"judge\"") == true)
    }
    
    @Test("Values that a rule does not accept are refused in one stage, whichever has the rule", arguments: [
        "check", "rule"
    ])
    func refusesSettings(command: String) throws {
        // Given
        let repository = try repository([
            "a/plumb.toml": "rules.letter-ban = { letter = 1 }",
            "b/plumb.toml": "rules.word-ban = { word = 1 }",
            "c/plumb.toml": "source_roots = [\"gone\"]",
            "d/plumb.toml": "rules.byte-limit = { limit = 2026-12-25 }"
        ])
        let broken = try self.repository([
            "a/plumb.toml": "rules.letter-ban = { letter = 1 }",
            "b/plumb.toml": "rules.letter-ban = { lettre = \"a\" }",
            "c/plumb.toml": "rules.byte-limit = { enabled = true }"
        ])
        
        // When
        let results = [repository, broken].map { sut.run([command] + toy, in: $0.folder) }
        
        // Then
        #expect(results[0].error == """
            tool: a/plumb.toml: `rules.letter-ban.letter`: it is a string and not integer
            tool: b/plumb.toml: `rules.word-ban.word`: it is a string and not integer
            tool: c/plumb.toml: no folder is the source root `gone`
            tool: d/plumb.toml: `rules.byte-limit.limit`: no value of a rule is a date or a time

            """)
        #expect(results[1].error == """
            tool: b/plumb.toml: there is no key `rules.letter-ban.lettre`
            tool: c/plumb.toml: `rules.byte-limit.enabled`: the rule has no standard; give its values

            """)
        #expect(results.map(\.status) == [.incomplete, .incomplete])
    }
    
    @Test("A repository that asks for a plugin is not judged without it")
    func refusesWithoutPlugin() throws {
        // Given
        let repository = try repository(["a/plumb.toml": "plugins = [\"toy-plugin\"]", "a/b.txt": "bad"])
        
        // When
        let without = sut.run(["check"], in: repository.folder)
        let with = sut.run(["check"] + toy, in: repository.folder)
        
        // Then
        #expect(without.error == "tool: a/plumb.toml: `plugins[0]`: the plugin `toy-plugin` is not handed over\n")
        #expect(without.output.isEmpty)
        #expect(without.status == .incomplete)
        #expect(with.status == .errors)
    }
    
    @Test("Plugins of one name and rules of one name are refused")
    func refusesSharedNames() throws {
        // Given
        let plugin = try ScriptedPlugin(describe: ScriptedPlugin.describe.replacing("line-ban", with: "word-ban"))
        let repository = try repository(["a.txt": ""])
        
        // When
        let twice = sut.run(["check"] + toy + toy, in: repository.folder)
        let shared = sut.run(
            ["check", "--plugin", plugin.location.path(percentEncoded: false)],
            in: repository.folder
        )
        
        // Then
        #expect(twice.error == "tool: two plugins are named `toy-plugin`\n")
        #expect(shared.error == "tool: two rules of the run are named `word-ban`\n")
    }
    
    @Test("The first plugin that does not answer is named, whatever else is wrong", arguments: [
        ("ruels = {}", true),
        ("rules = { one = { limit = 2 }, line-ban = { limit = 2 }, word-ban = { word = 1 } }", false)
    ])
    func namesFirstUnanswered(configuration: String, isUndescribed: Bool) throws {
        // Given
        let repository = try repository(["plumb.toml": configuration])
        let refusing = try ScriptedPlugin(
            describe: ScriptedPlugin.describe.replacing("scripted", with: "first").replacing("line-ban", with: "one"),
            settings: ScriptedPlugin.answer(#""refused": [{"rule": "one", "folder": ".", "reason": "odd"}]"#)
        )
        let silent = try ScriptedPlugin(running: isUndescribed ? "echo no >&2; exit 1" : """
            case "$question" in *describe*) echo '\(ScriptedPlugin.describe)' ;; *) echo no >&2; exit 1 ;; esac
            """)
        let paths = [refusing, silent].map { $0.location.path(percentEncoded: false) }
        
        // When
        let result = sut.run(["check"] + paths.flatMap { ["--plugin", $0] }, in: repository.folder)
        
        // Then
        #expect(result.error == "tool: the plugin `\(paths[1])` does not answer: no\n")
        #expect(result.output.isEmpty)
        #expect(result.status == .incomplete)
    }
    
    @Test("A path to a plugin is from the folder the command is run in, and the plugin is run at the root", arguments: [
        "plugin", "./plugin", "../a/plugin", "..//a/./plugin", "../c/plugin", "link/../plugin"
    ])
    func findsProgram(path: String) throws {
        // Given
        let repository = try repository(["a/b.txt": "", "c/d/e.txt": ""])
        let plugin = try ScriptedPlugin(running: "/bin/pwd -P >&2; exit 1")
        // To the system `link/..` is `c`, and `a` has a plugin of its own only where the path does not go by the link.
        let folder = path.hasPrefix("link") || path.hasPrefix("../c") ? "c" : "a"
        try repository.link("\(folder)/plugin", to: plugin.location.path(percentEncoded: false))
        try repository.link("a/link", to: "../c/d")
        
        // When
        let result = sut.run(
            ["check", "--plugin", path],
            in: repository.folder.appending(path: "a", directoryHint: .isDirectory)
        )
        
        // Then
        #expect(result.error.hasPrefix("tool: the plugin `\(path)` does not answer: /"))
        #expect(result.error.hasSuffix("/\(repository.folder.lastPathComponent)\n"))
    }
    
    @Test("What the command cannot read is told once, and no exception for a rule it is a subject of is unused")
    func tellsUnread() throws {
        // Given
        let repository = try repository([
            "plumb.toml": "exceptions = [{ rule = \"letter-ban\", path = \"gone\", reason = \"It is old.\" }]",
            "shut.txt": ""
        ])
        try repository.allow(0, at: "shut.txt")
        
        // When
        let result = sut.run(["check"] + toy, in: repository.folder)
        
        // Then
        #expect(result.output == """
            plumb.toml:1: error: it has `x` [letter-ban]
            shut.txt: unread: Permission denied
            byte-limit: judged 0 of 1, 0 hidden
            1 errors, 0 warnings, 1 fixable, 0 unused, 1 unread, 0 ignored, 3 rules

            """)
        #expect(result.status == .incomplete)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository(_ files: [String: String]) throws -> TemporaryRepository {
        let repository = try TemporaryRepository()
        for (path, text) in files {
            try repository.write(text, to: path)
        }
        
        return repository
    }
}
