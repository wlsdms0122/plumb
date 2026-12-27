//
//  LinterTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
@testable import Lint
import LintTestSupport
import Testing

@Suite("Linter")
struct LinterTests {
    /// Gives a fix that is none, of the kind its value names.
    private struct Stray: Rule {
        enum Kind: String, Codable {
            case none
            case otherFile
            case tooFar
            case halfCharacter
            case touching
        }
        
        static let description = RuleDescription(
            name: "stray",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(configuration: "rules.stray = { kind = \"none\" }")]
        )
        static let standard: Stray? = nil
        
        let kind: Kind
        
        func findings(in file: File) -> [Finding] {
            let edits: [TextEdit] = switch kind {
            case .none: []
            case .otherFile: [edit(1 ..< 2, at: "plumb.toml")]
            case .tooFar: [edit(2 ..< 5, at: file.path)]
            case .halfCharacter: [edit(0 ..< 1, at: file.path)]
            case .touching: [edit(0 ..< 2, at: file.path), edit(2 ..< 2, at: file.path)]
            }
            
            return file.path == "a.txt" ? [Finding(Location(file.path, line: 1), "", fix: Fix(edits))] : []
        }
        
        private func edit(_ range: Range<Int>, at path: Path) -> TextEdit {
            TextEdit(path: path, range: range, replacement: "")
        }
    }
    
    /// Gives a fix for what is gathered from several files.
    private struct Gathered: Rule {
        static let description = RuleDescription(
            name: "gathered",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: Gathered? = Gathered()
        
        func findings(in folder: Folder) -> [Finding] {
            folder.files.map { path in
                Finding(Location(path), "", fix: Fix([TextEdit(path: path, range: 0 ..< 1, replacement: "")]))
            }
        }
    }
    
    /// Finds one place several times, each time with another fix.
    private struct Several: Rule {
        static let description = RuleDescription(
            name: "several",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: Several? = Several()
        
        func findings(in file: File) -> [Finding] {
            [(2 ..< 2, "é"), (2 ..< 2, "z"), (1 ..< 2, ""), nil, (1 ..< 1, "")].map { edit in
                Finding(Location(file.path), "", fix: edit.map { range, text in
                    Fix([TextEdit(path: file.path, range: range, replacement: text)])
                })
            }
        }
    }
    
    /// Finds something at the place its value names, spelled as a path or as something in a content.
    private struct Lost: Rule {
        static let description = RuleDescription(
            name: "lost",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(configuration: "rules.lost = { word = \"\", name = \"a.txt\", line = 1 }")]
        )
        static let standard: Lost? = nil
        
        let word: String
        let name: String
        let line: Int
        
        func findings(in file: File) -> [Finding] {
            let place: Place = word.isEmpty ? .path(Path(name)) : .content(word: word, name: name)
            
            return file.path == "a.txt" ? [Finding(Location(place, line: line == 0 ? nil : line), "")] : []
        }
    }
    
    // MARK: - Property
    private let style = Style(languages: [ToyLanguage()], rules: [WordBan.self, CommitTitle.self, FolderBan.self])
    private let log = CommitLog(titles: ["1a": "short", "2b": "much longer than it should be"])
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Rules on files and rules on what is no file are held in one report")
    func judgesEveryContent() throws {
        // Given
        let contents = contents([
            "plumb.toml": "source_roots = [\"Sources/*\"]",
            "Sources/App/Page.toy": "good\n  bad one\nbad two"
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.map(\.location.description) == [
            "Sources/App/Page.toy:2", "Sources/App/Page.toy:3", "commit:2b"
        ])
        #expect(report.diagnostics.map(\.severity) == [.error, .error, .warning])
        #expect(report.judgements == [
            Judgement(rule: "commit-title", read: 2, judged: 2, hidden: 0),
            Judgement(rule: "folder-ban", read: 3, judged: 0, hidden: 0),
            Judgement(rule: "word-ban", read: 2, judged: 2, hidden: 0)
        ])
        #expect(report.unread.isEmpty)
        #expect(report.hasErrors)
    }
    
    @Test("A content that cannot be read is told by its place, and the rest is judged")
    func judgesTheRest() throws {
        // Given
        let contents = ContentSet([WorkingTree(files: [File(path: "a.txt", text: "bad")])])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.unread.map(\.description) == ["commit:: the repository was given no CommitLog"])
        #expect(report.diagnostics.map(\.rule) == ["word-ban"])
    }
    
    @Test("A repository without a working tree is refused")
    func refusesWithoutTree() throws {
        // Given
        let sut = try Linter(style: style)
        
        // When
        let error = #expect(throws: ReadFailure.self) { try sut.report(on: ContentSet([log])) }
        
        // Then
        #expect(error?.place == .path(.root))
    }
    
    @Test("A setting holds in its folder and below, and the others are judged as the folder above has it")
    func judgesByFolder() throws {
        // Given
        let contents = contents([
            "plumb.toml": "rules.word-ban = { word = \"one\" }",
            "a/plumb.toml": "rules.word-ban = { word = \"two\" }",
            "a/b/plumb.toml": "rules.commit-title = { enabled = true }",
            "a/b/c/plumb.toml": "rules.word-ban = { enabled = true }",
            "text.txt": "one\ntwo\nbad",
            "a/text.txt": "one\ntwo\nbad",
            "a/b/text.txt": "one\ntwo\nbad",
            "a/b/c/text.txt": "one\ntwo\nbad"
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        let places = report.diagnostics.filter { $0.rule == "word-ban" && $0.location.description.contains("text") }
        #expect(places.map(\.location.description) == [
            "a/b/c/text.txt:3", "a/b/text.txt:2", "a/text.txt:2", "text.txt:1"
        ])
    }
    
    @Test("What is disabled above can be enabled below, and the other way round")
    func enablesAndDisables() throws {
        // Given
        let contents = contents([
            "plumb.toml": "rules.word-ban = { enabled = false, reason = \"It is old.\" }",
            "a/plumb.toml": "rules.word-ban = { enabled = true }",
            "a/b/plumb.toml": "rules.word-ban = { enabled = false, reason = \"It is old.\" }",
            "text.txt": "bad",
            "a/text.txt": "bad",
            "a/b/text.txt": "bad"
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.filter { $0.rule == "word-ban" }.map(\.location.description) == ["a/text.txt:1"])
        #expect(report.judgements.last == Judgement(rule: "word-ban", read: 6, judged: 2, hidden: 0))
    }
    
    @Test("A rule that has values in one folder alone is judged there and counts what is there")
    func judgesWhereValuesAre() throws {
        // Given
        let contents = contents([
            "a/plumb.toml": "[rules.folder-ban]\nfolders = [\"b\"]\nnames = {}",
            "a/b/text.txt": "",
            "b/text.txt": ""
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.filter { $0.rule == "folder-ban" }.map(\.location.description) == ["a/b"])
        #expect(report.judgements[1] == Judgement(rule: "folder-ban", read: 4, judged: 2, hidden: 0))
    }
    
    @Test("What is no file is judged as the configuration at the root has it")
    func judgesContentByRoot() throws {
        // Given
        let contents = contents([
            "plumb.toml": "rules.commit-title = { limit = 100 }",
            "a/plumb.toml": "rules.commit-title = { limit = 1 }"
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.isEmpty)
        #expect(report.judgements.first == Judgement(rule: "commit-title", read: 2, judged: 2, hidden: 0))
    }
    
    @Test("An exception hides what it matches from its own folder, by place or by the line")
    func hidesExcepted() throws {
        // Given
        let contents = contents([
            "plumb.toml": """
                [[exceptions]]
                rule = "commit-title"
                path = "commit:2b"
                reason = "It is pushed."
                """,
            "a/plumb.toml": """
                [[exceptions]]
                rule = "word-ban"
                path = "**/*.txt"
                regex = "d one"
                reason = "It is old."

                [[exceptions]]
                rule = "word-ban"
                path = "b/text.txt"
                reason = "It is old too."
                """,
            "text.txt": "bad one",
            "a/b/text.txt": "\t bad one \r\nbad two",
            "a/text.txt": "bad one\nbad two"
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        let places = report.diagnostics.map(\.location.description).filter { !$0.contains("plumb.toml") }
        #expect(places == ["a/text.txt:2", "text.txt:1"])
        #expect(report.judgements.map(\.hidden) == [1, 0, 3])
        #expect(report.unused.isEmpty)
    }
    
    @Test("An exception and a custom rule match a line alike", arguments: [
        ("a b", "a bad", true),
        ("^a", " a bad", false),
        ("d$", "a bad\r", true),
        ("BAD", "a bad", false),
        ("\\bbad", "a.bad", true),
        ("\\bbad", "abad", false)
    ])
    func matchesLine(regex: String, line: String, isMatched: Bool) throws {
        // Given
        let contents = contents([
            "plumb.toml": """
                [[exceptions]]
                rule = "word-ban"
                path = "a.txt"
                regex = '\(regex)'
                reason = "It is old."
                
                [custom_rules.no-match]
                severity = "error"
                path = "a.txt"
                regex = '\(regex)'
                message = "it matches"
                """,
            "a.txt": line
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        let rules = report.diagnostics.filter { $0.location.place == .path("a.txt") }.map(\.rule)
        #expect(rules == [isMatched ? "no-match" : "word-ban"])
        #expect(report.unused.count == (isMatched ? 0 : 1))
    }
    
    @Test("One exception hides every finding at a line it matches, and is unused when it hides none", arguments: [
        ("bad one\nbad two\ngood one\nbad one", 2, ["a.txt:2"], 0),
        ("bad two\nbad one", 1, ["a.txt:1"], 0),
        ("bad two\ngood one", 0, ["a.txt:1"], 1)
    ])
    func hidesMany(text: String, hidden: Int, places: [String], unused: Int) throws {
        // Given
        let contents = contents([
            "plumb.toml": """
                [[exceptions]]
                rule = "word-ban"
                path = "a.txt"
                regex = "one"
                reason = "It is old."
                """,
            "a.txt": text
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        let judgement = report.judgements.first { $0.rule == "word-ban" }
        #expect(report.diagnostics.filter { $0.rule == "word-ban" }.map(\.location.description) == places)
        #expect(judgement?.hidden == hidden)
        #expect(report.unused.count == unused)
    }
    
    @Test("A finding with no line is hidden by an exception without a regular expression alone")
    func leavesLineless() throws {
        // Given
        let exception = "rule = \"folder-ban\"\npath = \"b\"\nreason = \"It is old.\""
        let contents = [exception, "\(exception)\nregex = \"\""].map { exception in
            contents([
                "plumb.toml": """
                    [rules.folder-ban]
                    folders = ["b"]
                    names = {}
                    
                    [[exceptions]]
                    \(exception)
                    """,
                "b/a.txt": "good"
            ])
        }
        let sut = try Linter(style: Style(languages: [], rules: [FolderBan.self]))
        
        // When
        let reports = try contents.map(sut.report)
        
        // Then
        #expect(reports.map(\.diagnostics.count) == [0, 1])
        #expect(reports.map(\.unused.count) == [0, 1])
    }
    
    @Test("What a configuration says and nothing answers to is unused, in the order it is written")
    func tellsUnused() throws {
        // Given
        let exception = "rule = \"word-ban\"\nreason = \"It is old.\"\npath ="
        let contents = contents([
            "plumb.toml": "[[exceptions]]\n\(exception) \"b.txt\"",
            "a/plumb.toml": """
                ignored = ["*.log", "a/text.txt", "good.txt", "good.*"]

                [[exceptions]]
                \(exception) "text.txt"
                regex = "bad three"

                [[exceptions]]
                \(exception) "text.txt"

                [[exceptions]]
                \(exception) "*.txt"

                [[exceptions]]
                \(exception) "good.txt"
                """,
            "text.txt": "good",
            "a/text.txt": "bad",
            "a/good.txt": "bad"
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.unused.map { "\($0.configuration) \($0.rule?.text ?? "ignored") \($0.pattern)" } == [
            "a/plumb.toml ignored *.log",
            "a/plumb.toml ignored a/text.txt",
            "a/plumb.toml word-ban text.txt",
            "a/plumb.toml word-ban good.txt",
            "plumb.toml word-ban b.txt"
        ])
        #expect(report.unused.map(\.expression) == [nil, nil, "bad three", nil, nil])
        #expect(report.hasErrors)
    }
    
    @Test("An exception is not called unused while something its rule asked for is unread")
    func waitsForUnread() throws {
        // Given
        let text = """
            [[exceptions]]
            rule = "commit-title"
            path = "commit:9z"
            reason = "It is pushed."

            [[exceptions]]
            rule = "word-ban"
            path = "gone.txt"
            reason = "It is old."
            """
        let contents = ContentSet([WorkingTree(files: [File(path: "plumb.toml", text: text)])])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.unread.count == 1)
        #expect(report.unused.map(\.rule) == ["word-ban"])
    }
    
    @Test("A source file in no source root is judged and told of, and an ignored one is not there")
    func tellsUnrooted() throws {
        // Given
        let contents = contents([
            "plumb.toml": "source_roots = [\"Sources/*\"]\nignored = [\"Old/**\"]",
            "Sources/App/Page.toy": "good",
            "Package.toy": "bad",
            "Old/broken.toy": "bad",
            "README.md": "good"
        ])
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.unrooted == ["Package.toy"])
        #expect(report.diagnostics.filter { $0.rule == "word-ban" }.map(\.location.description) == ["Package.toy:1"])
        #expect(report.ignored == 1)
        #expect(report.judgements.last?.read == 4)
    }
    
    @Test("What a plugin finds, has unread and has unrooted is in the report with the rest, each once")
    func judgesWithPlugins() throws {
        // Given
        let contents = contents([
            "plumb.toml": "exceptions = [{ rule = \"first\", path = \"b.toy\", reason = \"It is a test.\" }]",
            "a.toy": "bad",
            "b.toy": "good"
        ])
        let failure = ReadFailure(place: .path("c"), reason: "shut")
        let plugins = [
            ToySource(
                "one",
                rule: "first",
                findings: ["a.toy", "b.toy"],
                unread: [failure],
                unrooted: ["a.toy", "plumb.toml"]
            ),
            ToySource("two", rule: "second", unread: [failure], unrooted: ["plumb.toml"])
        ]
        let sut = try Linter(style: Style(languages: [ToyLanguage()], rules: [WordBan.self]), plugins: plugins)
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        #expect(report.diagnostics.map(\.rule) == ["first", "word-ban"])
        #expect(report.unread == [failure])
        #expect(report.unrooted == ["a.toy", "b.toy", "plumb.toml"])
        #expect(report.judgements.map(\.rule) == ["first", "second", "word-ban"])
        #expect(report.judgements.map(\.hidden) == [1, 0, 0])
        #expect(report.unused.isEmpty)
    }
    
    @Test("Two plugins of one name are refused, and so are two rules", arguments: [
        ("one", "second", "two plugins are named `one`"),
        ("two", "first", "two rules of the run are named `first`"),
        ("two", "word-ban", "two rules of the run are named `word-ban`")
    ] as [(RuleName, RuleName, String)])
    func refusesSharedName(plugin: RuleName, rule: RuleName, reason: String) {
        // Given
        let style = Style(languages: [], rules: [WordBan.self])
        let sut = Linter.self
        
        // When
        let error = #expect(throws: RuleSourceError.self) {
            try sut.init(style: style, plugins: [ToySource("one", rule: "first"), ToySource(plugin, rule: rule)])
        }
        
        // Then
        #expect(error?.description == reason)
    }
    
    @Test("A fix that is none is refused, and with it the run", arguments: [
        ("none", "it has no edits"),
        ("otherFile", "it edits plumb.toml and not the file it is about"),
        ("tooFar", "it edits what the file does not have"),
        ("halfCharacter", "it edits what the file does not have"),
        ("touching", "two of its edits touch")
    ])
    func refusesInvalidFix(kind: String, reason: String) throws {
        // Given
        let contents = contents(["a.txt": "éa", "plumb.toml": "rules.stray = { kind = \"\(kind)\" }"])
        let sut = try Linter(style: Style(languages: [], rules: [Stray.self]))
        
        // When
        let error = #expect(throws: (any Error).self) { try sut.report(on: contents) }
        
        // Then
        #expect(error.map { "\($0)" } == "the fix of `stray` at a.txt:1 is none: \(reason)")
    }
    
    @Test("A finding where nothing of the repository is, or at a line that is not there, is refused", arguments: [
        ("", "b.txt", 0, "b.txt", "nothing of the repository is there"),
        ("", "old.txt", 1, "old.txt:1", "nothing of the repository is there"),
        ("", "a.txt", 3, "a.txt:3", "there is no such line"),
        ("", "a.txt", -1, "a.txt:-1", "there is no such line"),
        ("", "a", 1, "a:1", "there is no such line"),
        ("", "image.png", 1, "image.png:1", "there is no such line"),
        ("commit", "1a", 1, "commit:1a:1", "there is no such line"),
        ("Commit", "1a", 0, "Commit:1a", "it is spelled as no place is")
    ])
    func refusesInvalidLocation(word: String, name: String, line: Int, location: String, reason: String) throws {
        // Given
        let sut = try Linter(style: Style(languages: [], rules: [Lost.self]))
        
        // When
        let error = #expect(throws: FindingError.self) {
            try sut.report(on: lostContents(word: word, name: name, line: line))
        }
        
        // Then
        #expect(error?.description == "the finding of `lost` at \(location) is none: \(reason)")
    }
    
    @Test("A finding at a file, at its last line, at a folder or in another content is one", arguments: [
        ("", "a.txt", 0), ("", "a.txt", 2), ("", "a", 0), ("", ".", 0), ("commit", "1a", 0)
    ])
    func acceptsLocation(word: String, name: String, line: Int) throws {
        // Given
        let sut = try Linter(style: Style(languages: [], rules: [Lost.self]))
        
        // When
        let report = try sut.report(on: lostContents(word: word, name: name, line: line))
        
        // Then
        #expect(report.diagnostics.count == 1)
    }
    
    @Test("What is gathered from several files has no fix")
    func refusesFixOfGathered() throws {
        // Given
        let contents = contents(["a/a.txt": "text"])
        let sut = try Linter(style: Style(languages: [], rules: [Gathered.self]))
        
        // When
        let error = #expect(throws: (any Error).self) { try sut.report(on: contents) }
        
        // Then
        let expected = "the fix of `gathered` at a/a.txt is none: it edits a/a.txt and not the file it is about"
        #expect(error.map { "\($0)" } == expected)
    }
    
    @Test("What is found at one place in one word is in the order of the fixes, without one first")
    func ordersByFix() throws {
        // Given
        let contents = contents(["a.txt": "text"])
        let sut = try Linter(style: Style(languages: [], rules: [Several.self]))
        
        // When
        let report = try sut.report(on: contents)
        
        // Then
        let edits = report.diagnostics.map { $0.fix?.edits.first }
        #expect(edits.map { $0?.range } == [nil, 1 ..< 1, 1 ..< 2, 2 ..< 2, 2 ..< 2])
        #expect(edits.map { $0?.replacement } == [nil, "", "", "z", "é"])
    }
    
    @Test("Paths narrow what stands at a place and nothing else")
    func narrows() throws {
        // Given
        let contents = ContentSet([log, WorkingTree(files: [
            File(path: "a/plumb.toml", text: "ignored = [\"*.log\"]"),
            File(path: "a/text.toy", text: "bad"),
            File(path: "ab/plumb.toml", text: "ignored = [\"*.log\"]"),
            File(path: "ab/text.toy", text: "bad")
        ])])
        let sut = try Linter(style: style)
        
        // When
        let whole = try sut.report(on: contents)
        let report = whole.narrowed(to: ["a"])
        
        // Then
        #expect(report.diagnostics.map(\.location.description) == ["a/text.toy:1"])
        #expect(report.unused.map(\.configuration) == ["a/plumb.toml"])
        #expect(report.unrooted == ["a/text.toy"])
        #expect(report.judgements == whole.judgements)
        #expect(whole.narrowed(to: [.root]).diagnostics == whole.diagnostics)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func lostContents(word: String, name: String, line: Int) -> ContentSet {
        let configuration = """
            ignored = ["old.txt"]
            rules.lost = { word = "\(word)", name = "\(name)", line = \(line) }
            """
        
        return ContentSet([WorkingTree(files: [
            File(path: "plumb.toml", text: configuration),
            File(path: "a.txt", text: "one\n"),
            File(path: "a/b.txt", text: ""),
            File(path: "old.txt", text: "one"),
            File(path: "image.png", bytes: Data([0xFF]))
        ])])
    }
    
    private func contents(_ files: [Path: String]) -> ContentSet {
        ContentSet([log, WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })])
    }
}
