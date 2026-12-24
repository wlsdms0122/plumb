//
//  PluginProgramTests.swift
//  LintPluginTests
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import Lint
import LintPlugin
import LintTestSupport
import Testing

@Suite("PluginProgram", .timeLimit(.minutes(1)))
struct PluginProgramTests {
    // MARK: - Property
    private let folder = FileManager.default.temporaryDirectory
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A plugin made of a style says of its rules what the style does")
    func describes() throws {
        // Given
        let location = BuiltProduct("ToyPlugin").location
        
        // When
        let sut = try PluginProgram(at: location, called: "toy", in: folder)
        
        // Then
        let letter = try #require(sut.declarations.first)
        #expect(sut.name == "toy-plugin")
        #expect(sut.declarations.map(\.name) == ["letter-ban", "byte-limit"])
        #expect(sut.declarations.map(\.severity) == [.error, .warning])
        #expect(sut.declarations.map(\.limitation) == [nil, "A file with a text is not looked at."])
        #expect(sut.declarations.map(\.form.keys) == [["letter"], ["limit"]])
        #expect(sut.declarations.map(\.form.hasStandard) == [true, false])
        #expect(letter.form.standard == ["letter": "\"x\""])
        #expect(letter.examples.map(\.files) == [["a.txt": "axb"], ["a.txt": "ab"]])
        #expect(letter.examples.map(\.findings) == [[Location("a.txt", line: 1)], []])
        #expect(letter.examples.map(\.fixed) == [["a.txt": "ab"], [:]])
    }
    
    @Test("A plugin made of a style judges the texts it is handed, and what a rule prints is not in the answer")
    func judges() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write(Data([0xFF, 0xFE]), to: "a.png")
        try repository.write("no x here", to: "App/a.toy")
        let sut = try PluginProgram(at: BuiltProduct("ToyPlugin").location, called: "toy", in: repository.folder)
        let limit = try SettingDocument("limit = 1", of: sut.declarations[1].form, named: "byte-limit")
        let tree = WorkingTree(files: [
            File(path: "a.png", bytes: Data([0xFF, 0xFE])),
            File(path: "App/a.toy", text: "\u{FEFF}한\r\n\0ex\r\n"),
            File(path: "b.toy", text: "")
        ])
        
        // When
        let result = try sut.judge(
            Repository(ContentSet([tree]), sourceRoots: ["App"]),
            by: SettingTable([SettingEntry(rule: "byte-limit", folder: .root, setting: .values(limit))])
        )
        
        // Then
        let edit = TextEdit(path: "App/a.toy", range: 10 ..< 11, replacement: "")
        #expect(result.rules.map(\.findings) == [
            [Finding(Location("App/a.toy", line: 2), "it has `x`", fix: Fix([edit]))],
            [Finding(Location("a.png"), "it has 2 bytes")]
        ])
        #expect(result.rules.map(\.read) == [3, 3])
        #expect(result.rules.map(\.judged) == [3, 3])
        #expect(result.unrooted == ["b.toy"])
        #expect(result.unread.isEmpty)
    }
    
    @Test("The question of `judge` has every file and every setting of the plugin's rules")
    func asksJudge() throws {
        // Given
        let plugin = try ScriptedPlugin()
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        let limit = try SettingDocument("limit = 2", of: sut.declarations[0].form, named: "line-ban")
        let tree = WorkingTree(
            texts: ["App/a.toy": "bad\n", "b.png": "\u{E9}", "c.txt": nil],
            in: folder,
            failures: ["d", "c.txt"].map { ReadFailure(place: .path($0), reason: "shut") }
        )
        let settings = SettingTable([
            SettingEntry(rule: "line-ban", folder: .root, setting: .values(limit)),
            SettingEntry(rule: "line-ban", folder: "App", setting: .disabled(reason: "It is a test.")),
            SettingEntry(rule: "line-ban", folder: "App/b", setting: .enabled),
            SettingEntry(rule: "word-ban", folder: "App", setting: .enabled)
        ])
        
        // When
        let error = #expect(throws: PluginError.self) {
            try sut.judge(Repository(ContentSet([tree]), sourceRoots: ["App"]), by: settings)
        }
        
        // Then
        #expect(error?.reason == [
            #"{"files":{"App/a.toy":"bad\n","b.png":"\#u{E9}","c.txt":null},"question":"judge","settings":["#,
            #"{"enabled":true,"folder":"App/b","rule":"line-ban"},{"enabled":false,"folder":"App","rule":"line-ban"},"#,
            #"{"folder":".","rule":"line-ban","values":"limit = 2"}],"source_roots":["App"],"#,
            #""unread":[{"place":"d","reason":"shut"},{"place":"c.txt","reason":"shut"}],"version":1}"#
        ].joined())
    }
    
    @Test("`settings` is asked of the values alone, and not where there are none or one is a date")
    func asksSettings() throws {
        // Given
        let plugin = try ScriptedPlugin()
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        let entry = { (text: String, folder: Path) in
            let document = try SettingDocument(text, of: sut.declarations[0].form, named: "line-ban")
            
            return SettingEntry(rule: "line-ban", folder: folder, setting: .values(document))
        }
        let others = [SettingEntry(rule: "line-ban", folder: "a", setting: .enabled)]
        
        // When
        let unasked = try sut.refusals(of: SettingTable(others + [try entry("limit = [2026-12-25]", "b")]))
        let error = #expect(throws: PluginError.self) {
            try sut.refusals(of: SettingTable(others + [try entry("limit = 2", "b")]))
        }
        
        // Then
        #expect(unasked == [SettingRefusal(
            rule: "line-ban",
            folder: "b",
            reason: "`rules.line-ban.limit[0]`: no value of a rule is a date or a time"
        )])
        #expect(error?.reason == [
            #"{"question":"settings","settings":[{"folder":"b","rule":"line-ban","values":"limit = 2"}],"#,
            #""version":1}"#
        ].joined())
    }
    
    @Test("What a plugin refuses of a setting is told, and what it answers beside is passed over")
    func tellsRefusals() throws {
        // Given
        let plugin = try ScriptedPlugin(settings: ScriptedPlugin.answer(#"""
            "more": [], "refused": [{"rule": "line-ban", "folder": "a", "reason": "it is\nodd", "line": 3}]
            """#))
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        let limit = try SettingDocument("limit = 3", of: sut.declarations[0].form, named: "line-ban")
        
        // When
        let refusals = try sut.refusals(of: SettingTable([
            SettingEntry(rule: "line-ban", folder: "a", setting: .values(limit)),
            SettingEntry(rule: "line-ban", folder: "b", setting: .values(limit))
        ]))
        
        // Then
        #expect(refusals == [SettingRefusal(rule: "line-ban", folder: "a", reason: "it is\nodd")])
    }
    
    @Test("A plugin is started with no argument, in the folder and in the environment without the variables of git")
    func starts() throws {
        // Given
        let plugin = try ScriptedPlugin(running: "echo \"$#|$GIT_DIR|$KEPT|$(/bin/pwd -P)\" >&2; exit 1")
        let repository = try TemporaryRepository()
        try repository.write("", to: "here/a.txt")
        let folder = repository.folder.appending(path: "here")
        let sut = PluginProgram.self
        
        // When
        let error = #expect(throws: PluginError.self) {
            try sut.init(
                at: plugin.location,
                called: "scripted",
                in: folder,
                environment: ["GIT_DIR": "b", "KEPT": "yes", "PATH": "/bin:/usr/bin"]
            )
        }
        
        // Then
        #expect(error?.reason.hasPrefix("0||yes|/") == true)
        #expect(error?.reason.hasSuffix("\(repository.folder.lastPathComponent)/here") == true)
    }
    
    @Test("A plugin that does not start is told, and how it is called")
    func refusesUnstarted() throws {
        // Given
        let sut = PluginProgram.self
        
        // When
        let error = #expect(throws: PluginError.self) {
            try sut.init(at: folder.appending(path: "nowhere"), called: "../nowhere", in: folder)
        }
        
        // Then
        #expect(error?.description.hasPrefix("the plugin `../nowhere` does not answer: it does not start: ") == true)
    }
    
    @Test("A plugin that ends otherwise than with status 0 gives the reason, or how it ended is it", arguments: [
        ("echo; printf ' \\t\\r\\n' >&2; printf 'one \\377\\ntwo\\n' >&2; exit 3", "one \u{FFFD}"),
        ("echo '{}'; exit 3", "status 3"),
        ("printf ' \\n\\n' >&2; kill -9 $$", "signal 9"),
        ("echo why >&2; kill -9 $$", "why")
    ])
    func refusesEnding(script: String, reason: String) throws {
        // Given
        let plugin = try ScriptedPlugin(running: script)
        let sut = PluginProgram.self
        
        // When
        let error = #expect(throws: PluginError.self) {
            try sut.init(at: plugin.location, called: "scripted", in: folder)
        }
        
        // Then
        #expect(error?.reason == reason)
    }
    
    @Test("What a plugin that ends with status 0 says on its standard error is passed over")
    func passesOverError() throws {
        // Given
        let plugin = try ScriptedPlugin(running: "echo odd >&2; echo '\(ScriptedPlugin.describe)'")
        
        // When
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        
        // Then
        #expect(sut.name == "scripted")
    }
    
    @Test("What is no answer to `describe` is refused", arguments: [
        ("", "it is no JSON object"),
        ("[]", "it is no JSON object"),
        ("{} {}", "it is no JSON object"),
        (#"{"name": "a", "rules": []}"#, "`version` is missing"),
        (#"{"version": 2, "name": "a", "rules": []}"#, "`version`: it is 1 and not 2"),
        (ScriptedPlugin.answer(#""rules": []"#), "`name` is missing"),
        (ScriptedPlugin.answer(#""name": null, "rules": []"#), "`name` is missing"),
        (
            ScriptedPlugin.answer(#""name": "A b", "rules": []"#),
            "`name`: `A b` is not spelled as the name of a rule is"
        ),
        (
            ScriptedPlugin.describe.replacing("\"error\"", with: "\"fatal\""),
            "`rules[0].severity`: Cannot initialize Severity from invalid String value fatal"
        ),
        (
            ScriptedPlugin.describe.replacing("[]}", with: "[{\"files\": {\"a/\": \"\"}, \"findings\": []}]}"),
            "`rules[0].examples[0].files`: its key `a/` is no path"
        )
    ])
    func refusesDescription(answer: String, reason: String) throws {
        // Given
        let plugin = try ScriptedPlugin(describe: answer)
        let sut = PluginProgram.self
        
        // When
        let error = #expect(throws: PluginError.self) {
            try sut.init(at: plugin.location, called: "scripted", in: folder)
        }
        
        // Then
        #expect(error?.reason == reason)
    }
    
    @Test("A plugin with a rule that a style is refused for is refused", arguments: [
        (#""name": "Line", "values": []"#, "`rules[0].name`: `Line` is not spelled as the name of a rule is"),
        (
            #""name": "one", "values": [{"key": "maxURL"}]"#,
            "a value of `one` has the key `maxURL`, which is not spelled as one is"
        ),
        (
            #""name": "one", "values": [{"key": "enabled"}]"#,
            "a value of `one` has the key `enabled`, which is not a value's"
        ),
        (#""name": "one", "values": [{"key": "a"}, {"key": "a"}]"#, "two values of `one` have the key `a`"),
        (
            #""name": "one", "values": [{"key": "a", "standard": "1"}, {"key": "b"}]"#,
            "the standard of `one` has no value under `b`"
        ),
        (#""name": "two", "values": []"#, "`rules`: two are named `two`")
    ])
    func refusesRule(keys: String, reason: String) throws {
        // Given
        let rest = #""sentence": "", "reason": "", "severity": "error", "examples": []"#
        let plugin = try ScriptedPlugin(describe: ScriptedPlugin.answer(
            "\"name\": \"scripted\", \"rules\": [{\(keys), \(rest)}, {\"name\": \"two\", \"values\": [], \(rest)}]"
        ))
        let sut = PluginProgram.self
        
        // When
        let error = #expect(throws: PluginError.self) {
            try sut.init(at: plugin.location, called: "scripted", in: folder)
        }
        
        // Then
        #expect(error?.reason == reason)
    }
    
    @Test("A plugin that refuses a setting it was not asked about is refused", arguments: [
        (#"{"rule": "line-ban", "folder": "b", "reason": ""}"#, "it was not asked about `line-ban` in b"),
        (#"{"rule": "word-ban", "folder": "a", "reason": ""}"#, "it was not asked about `word-ban` in a"),
        (#"{"rule": "line-ban", "folder": "a"}"#, "`refused[0].reason` is missing")
    ])
    func refusesStrayRefusal(refusal: String, reason: String) throws {
        // Given
        let plugin = try ScriptedPlugin(settings: ScriptedPlugin.answer("\"refused\": [\(refusal)]"))
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        let limit = try SettingDocument("limit = 3", of: sut.declarations[0].form, named: "line-ban")
        let settings = SettingTable([SettingEntry(rule: "line-ban", folder: "a", setting: .values(limit))])
        
        // When
        let error = #expect(throws: PluginError.self) { try sut.refusals(of: settings) }
        
        // Then
        #expect(error?.reason == reason)
    }
    
    @Test("A plugin whose answer to `judge` has not each of its rules once is refused", arguments: [
        ("[]", "`rules`: `line-ban` is missing"),
        ("[RULE, RULE]", "`rules`: `line-ban` is there twice"),
        ("[RULE, OTHER]", "`rules`: `word-ban` is not described"),
        ("{}", "`rules`: Expected to decode Array<Any> but found a dictionary instead."),
        ("[RULE], \"unrooted\": [\"gone.toy\"]", "`unrooted`: there is no file `gone.toy`"),
        ("[NEGATIVE]", "`rules[0].read`: -1 is no whole number")
    ])
    func refusesResult(rules: String, reason: String) throws {
        // Given
        let rest = #""judged": 0, "findings": [], "unread": []}"#
        let list = rules.replacing("RULE", with: "{\"rule\": \"line-ban\", \"read\": 0, \(rest)")
            .replacing("OTHER", with: "{\"rule\": \"word-ban\", \"read\": 0, \(rest)")
            .replacing("NEGATIVE", with: "{\"rule\": \"line-ban\", \"read\": -1, \(rest)")
        let unrooted = rules.contains("unrooted") ? "" : ", \"unrooted\": []"
        let plugin = try ScriptedPlugin(judge: ScriptedPlugin.answer("\"rules\": \(list)\(unrooted)"))
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        
        // When
        let error = #expect(throws: PluginError.self) { try sut.judge(repository, by: SettingTable([])) }
        
        // Then
        #expect(error?.reason == reason)
    }
    
    @Test("A plugin that finds what is none, or fixes what cannot be, is refused", arguments: [
        (#""place": "gone.txt""#, "the finding of `line-ban` at gone.txt is none: nothing of the repository is there"),
        (#""place": "a.txt", "line": 3"#, "the finding of `line-ban` at a.txt:3 is none: there is no such line"),
        (#""place": "a.png", "line": 1"#, "the finding of `line-ban` at a.png:1 is none: there is no such line"),
        (
            #""place": "./a.txt""#,
            "`rules[0].findings[0].place`: `./a.txt` is no path under the folder it is written from"
        ),
        (
            #""place": "a.txt", "fix": {"path": "a.txt", "edits": []}"#,
            "the fix of `line-ban` at a.txt is none: it has no edits"
        ),
        (
            #""place": "a.txt", "fix": {"path": "a.txt", "edits": [{"start": 0, "end": 7, "text": ""}]}"#,
            "the fix of `line-ban` at a.txt is none: it edits what the file does not have"
        ),
        (
            #""place": "a.txt", "fix": {"path": "a.txt", "edits": [{"start": 2, "end": 1, "text": ""}]}"#,
            "the fix of `line-ban` at a.txt is none: it edits what the file does not have"
        ),
        (
            #""place": "a.txt", "fix": {"path": "a.png", "edits": [{"start": 0, "end": 0, "text": ""}]}"#,
            "the fix of `line-ban` at a.txt is none: it edits what the file does not have"
        ),
        (
            #""place": "a.txt", "fix": {"path": "a.txt", "edits": [{"start": 0, "end": 1, "text": ""}, "#
                + #"{"start": 1, "end": 2, "text": ""}]}"#,
            "the fix of `line-ban` at a.txt is none: two of its edits touch"
        )
    ])
    func refusesFinding(keys: String, reason: String) throws {
        // Given
        let plugin = try ScriptedPlugin(judge: ScriptedPlugin.answer(finding: "{\(keys), \"message\": \"\"}"))
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        
        // When
        let error = #expect(throws: PluginError.self) { try sut.judge(repository, by: SettingTable([])) }
        
        // Then
        #expect(error?.reason == reason)
    }
    
    @Test("What a plugin found and could not read is taken as it says it")
    func takesFinding() throws {
        // Given
        let plugin = try ScriptedPlugin(judge: ScriptedPlugin.answer("""
            "unrooted": [], "rules": [{"rule": "line-ban", "read": 5, "judged": 4, "findings": [
            {"place": "a.txt", "line": 2, "message": "one\\ntwo", "fix":
            {"path": "a.txt", "edits": [{"start": 4, "end": 6, "text": "\u{E9}"}, {"start": 0, "end": 1, "text": ""}]}},
            {"place": "commit:1a", "line": null, "message": "three", "fix": null}],
            "unread": [{"place": "b", "reason": "shut\\ntight"}]}]
            """))
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        
        // When
        let result = try #require(try sut.judge(repository, by: SettingTable([])).rules.first)
        
        // Then
        #expect(result.findings == [
            Finding(Location("a.txt", line: 2), "one two", fix: Fix([
                TextEdit(path: "a.txt", range: 0 ..< 2, replacement: ""),
                TextEdit(path: "a.txt", range: 5 ..< 7, replacement: "\u{E9}")
            ])),
            Finding(Location(.content(word: "commit", name: "1a")), "three")
        ])
        #expect(result.failures == [ReadFailure(place: .path("b"), reason: "shut tight")])
        #expect((result.read, result.judged) == (5, 4))
    }
    
    @Test("What could not be read to be handed over is unread, whether or not a rule of the plugin says so")
    func tellsUnread() throws {
        // Given
        let plugin = try ScriptedPlugin(judge: ScriptedPlugin.answer(finding: ""))
        let sut = try PluginProgram(at: plugin.location, called: "scripted", in: folder)
        let failure = ReadFailure(place: .path("a.txt"), reason: "shut")
        let tree = WorkingTree(texts: ["a.txt": nil], in: folder, failures: [failure])
        
        // When
        let result = try sut.judge(Repository(ContentSet([tree])), by: SettingTable([]))
        
        // Then
        #expect(result.unread == [failure])
        #expect(result.rules.map(\.failures) == [[]])
    }
    
    // MARK: - Public
    // MARK: - Private
    /// Its text has six scalar values on two lines, the first of them two bytes long.
    private var repository: Repository {
        Repository(ContentSet([WorkingTree(files: [
            File(path: "a.txt", text: "\u{E9}bc\nde"),
            File(path: "a.png", bytes: Data([0xFF]))
        ])]))
    }
}
