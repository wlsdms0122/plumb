//
//  PluginResponderTests.swift
//  LintPluginTests
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import Lint
@testable import LintPlugin
import LintTestSupport
import Testing

@Suite("PluginResponder")
struct PluginResponderTests {
    /// Has no standard, and a value that is written from the folder of its configuration.
    private struct PathBan: Rule {
        static let description = RuleDescription(
            name: "path-ban",
            sentence: "No file is at the path.",
            reason: "A test needs a rule without a standard.",
            limitation: "None.",
            severity: .warning,
            examples: [
                Example(["b": ""], configuration: "[rules.path-ban]\npath = \"b\"", findings: [Location("b")]),
                Example(["c": ""], configuration: "[rules.path-ban]\npath = \"b\"")
            ]
        )
        static let standard: PathBan? = nil
        
        let path: Path
        
        func findings(in file: File) -> [Finding] {
            file.path == path ? [Finding(Location(file.path), "it is here")] : []
        }
    }
    
    // MARK: - Property
    private static let style = Style(languages: [ToyLanguage()], rules: [WordBan.self, PathBan.self])
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("`describe` is answered with all that each rule says of itself")
    func describes() throws {
        // Given
        let sut = try PluginResponder(name: "toy-rules", style: Self.style, in: FileManager.default.temporaryDirectory)
        
        // When
        let answer = try sut.answer(Data(#"{"version":1,"question":"describe"}"#.utf8))
        
        // Then
        #expect(String(decoding: answer, as: UTF8.self) == [
            #"{"name":"toy-rules","rules":[{"#,
            #""examples":[{"files":{"a.txt":"bad\ngood"},"findings":[{"line":1,"place":"a.txt"}],"#,
            #""fixed":{"a.txt":"\ngood"}},{"files":{"a.txt":"good"},"findings":[]}],"#,
            #""name":"word-ban","reason":"A test needs a rule.","sentence":"No line has the word.","#,
            #""severity":"error","values":[{"key":"word","standard":"\"bad\""}]},{"#,
            #""examples":[{"configuration":"[rules.path-ban]\npath = \"b\"","files":{"b":""},"#,
            #""findings":[{"place":"b"}]},"#,
            #"{"configuration":"[rules.path-ban]\npath = \"b\"","files":{"c":""},"findings":[]}],"#,
            #""limitation":"None.","name":"path-ban","reason":"A test needs a rule without a standard.","#,
            #""sentence":"No file is at the path.","severity":"warning","values":[{"key":"path"}]}],"version":1}"#
        ].joined())
    }
    
    @Test("`settings` is answered with those a rule does not accept, whatever else the question has")
    func refusesSettings() throws {
        // Given
        let sut = try PluginResponder(name: "toy-rules", style: Self.style, in: FileManager.default.temporaryDirectory)
        let question = #"""
            {"version": 1, "question": "settings", "asked": "today", "settings": [
                {"rule": "word-ban", "folder": "a", "values": "word = 1"},
                {"rule": "word-ban", "folder": "b", "values": "word = 'c'", "enabled": null, "colour": "red"},
                {"rule": "path-ban", "folder": ".", "values": "path = '../c'"}
            ]}
            """#
        
        // When
        let answer = try sut.answer(Data(question.utf8))
        
        // Then
        #expect(String(decoding: answer, as: UTF8.self) == [
            #"{"refused":[{"folder":"a","reason":"`rules.word-ban.word`: it is a string and not integer","#,
            #""rule":"word-ban"},{"folder":".","reason":"`rules.path-ban.path`: "#,
            #"`../c` is no path under the folder it is written from","rule":"path-ban"}],"version":1}"#
        ].joined())
    }
    
    @Test("`judge` is answered on the texts of the question, by the setting in force at each place")
    func judges() throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write(Data([0xFF]), to: "b.txt")
        try repository.write("bad", to: "b.toy")
        let sut = try PluginResponder(name: "toy-rules", style: Self.style, in: repository.folder)
        let question = #"""
            {"version": 1, "question": "judge",
             "files": {"App/a.toy": "\u00e9 bad", "b.toy": "", "b.txt": null, "c/a.txt": "bad", "shut.txt": null},
             "unread": [{"place": "shut", "reason": "it is shut"}, {"place": "shut.txt", "reason": "it is shut"}],
             "source_roots": ["App"],
             "settings": [
                {"rule": "word-ban", "folder": "c", "enabled": false},
                {"rule": "word-ban", "folder": "App", "enabled": true},
                {"rule": "word-ban", "folder": ".", "values": "word = 'good'"},
                {"rule": "path-ban", "folder": "App", "values": "path = 'a.toy'"}
             ]}
            """#
        
        // When
        let answer = try sut.answer(Data(question.utf8))
        
        // Then
        let unread = #""unread":[{"place":"shut","reason":"it is shut"},{"place":"shut.txt","reason":"it is shut"}]"#
        #expect(String(decoding: answer, as: UTF8.self) == [
            #"{"rules":[{"findings":[{"fix":{"edits":[{"end":5,"start":2,"text":""}],"path":"App/a.toy"},"#,
            #""line":1,"message":"it has `bad`","place":"App/a.toy"}],"#,
            #""judged":3,"read":4,"rule":"word-ban",\#(unread)},"#,
            #"{"findings":[{"message":"it is here","place":"App/a.toy"}],"#,
            #""judged":1,"read":4,"rule":"path-ban",\#(unread)}],"unrooted":["b.toy"],"version":1}"#
        ].joined())
    }
    
    @Test("What is no question is not answered", arguments: [
        ("", "it is no JSON object"),
        ("[]", "it is no JSON object"),
        ("{}", "`version` is missing"),
        (#"{"version": null, "question": "describe"}"#, "`version` is missing"),
        (#"{"version": 2, "question": "describe"}"#, "`version`: it is 1 and not 2"),
        (#"{"version": 1}"#, "`question` is missing"),
        (#"{"version": 1, "question": "rename"}"#, "`question`: there is no question `rename`"),
        (#"{"version": 1, "question": "settings"}"#, "`settings` is missing"),
        (
            #"{"version": 1, "question": "settings", "settings": [{"rule": "gone", "folder": ".", "values": ""}]}"#,
            "`settings`: there is no rule `gone`"
        ),
        (
            #"{"version": 1, "question": "settings", "settings": [{"rule": "word-ban", "folder": "."}]}"#,
            "`settings`: one has either `enabled` or `values`"
        ),
        (
            #"{"version": 1, "question": "settings", "settings": [{"rule": "word-ban", "folder": "a/"}]}"#,
            "`settings[0].folder`: `a/` is no path under the folder it is written from"
        )
    ])
    func refusesQuestion(text: String, reason: String) throws {
        // Given
        let sut = try PluginResponder(name: "toy-rules", style: Self.style, in: FileManager.default.temporaryDirectory)
        
        // When
        let error = #expect(throws: ExchangeError.self) { try sut.answer(Data(text.utf8)) }
        
        // Then
        #expect(error?.description == reason)
    }
    
    // MARK: - Public
    // MARK: - Private
}
