//
//  CommandRunnerTests.swift
//  LintCommandLineTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint
import LintCommandLine
import LintTestSupport
import Testing

@Suite("CommandRunner")
struct CommandRunnerTests {
    // MARK: - Property
    private static let configuration = "source_roots = [\"Sources/*\"]\n"
    private static let customRule = """
        [custom_rules.no-print]
        severity = "error"
        path = "**"
        regex = "print"
        message = "log it"
        reason = "It is a test."
        found_in = ["print(1)"]
        not_found_in = ["log(1)"]
        """
    private let sut = CommandRunner(name: "tool", style: Style(languages: [ToyLanguage()], rules: [WordBan.self]))
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The exit status tells clean from errors from not judged", arguments: [
        (["a.toy": Data("good".utf8)], CommandStatus.clean),
        (["a.toy": Data("bad".utf8)], .errors),
        (["a/plumb.toml": Data("ignored = [\"*.log\"]".utf8)], .errors),
        (["Sources/App/a.toy": Data([0xFF])], .clean)
    ])
    func tellsStatus(files: [String: Data], status: CommandStatus) throws {
        // Given
        let repository = try TemporaryRepository()
        try repository.write("good", to: "text.txt")
        for (path, bytes) in files {
            try repository.write(bytes, to: path)
        }
        
        // When
        let result = sut.run(["check"], in: repository.folder)
        
        // Then
        #expect(result.status == status)
        #expect(result.error.isEmpty)
    }
    
    @Test("What is unread comes before errors in the exit status")
    func tellsUnreadFirst() throws {
        // Given
        let repository = try repository(["bad.txt": "bad", "shut.txt": ""])
        try FileManager.default.setAttributes(
            [.posixPermissions: 0],
            ofItemAtPath: repository.folder.appending(path: "shut.txt").path(percentEncoded: false)
        )
        
        // When
        let result = sut.run(["check"], in: repository.folder)
        
        // Then
        #expect(result.status == .incomplete)
        #expect(result.output.contains("\nshut.txt: unread: Permission denied\n"))
    }
    
    @Test("The text of a report has a line for each thing, and the total is last")
    func writesText() throws {
        // Given
        let repository = try repository([
            "plumb.toml": """
                source_roots = ["Sources/*"]
                ignored = ["*.log", "old.txt"]

                [[exceptions]]
                rule = "word-ban"
                path = "Sources/App/b.toy"
                reason = "It is old."

                [[exceptions]]
                rule = "word-ban"
                path = "gone/**"
                regex = "bad"
                reason = "It is old."
                """,
            "a/plumb.toml": "rules.word-ban = { enabled = false, reason = \"It is a test.\" }",
            "Sources/App/a.toy": "good\nbad",
            "Sources/App/b.toy": "bad",
            "b.toy": "",
            "old.txt": "bad"
        ])
        
        // When
        let result = sut.run(["check"], in: repository.folder)
        
        // Then
        #expect(result.output == """
            Sources/App/a.toy:2: error: it has `bad` [word-ban]
            plumb.toml:12: error: it has `bad` [word-ban]
            plumb.toml: unused: ignored *.log
            plumb.toml: unused: word-ban at gone/**: bad
            b.toy: unrooted
            word-ban: judged 4 of 5, 1 hidden
            2 errors, 0 warnings, 2 fixable, 2 unused, 0 unread, 1 ignored, 1 rules

            """)
        #expect(result.status == .errors)
    }
    
    @Test("A clean report is its total alone")
    func writesTotalAlone() throws {
        // Given
        let repository = try repository(["Sources/App/a.toy": "good"])
        
        // When
        let result = sut.run(["check"], in: repository.folder)
        
        // Then
        #expect(result.output == "0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 0 ignored, 1 rules\n")
        #expect(result.status == .clean)
    }
    
    @Test("A report as JSON is one object on one line")
    func writesJSON() throws {
        // Given
        let repository = try repository([
            "a/plumb.toml": """
                ignored = ["*.log", "old.txt"]

                [[exceptions]]
                rule = "word-ban"
                path = "gone/**"
                regex = 'b\\w'
                reason = "It is old."
                """,
            "a/old.txt": "",
            "Sources/App/a.toy": "bad",
            "b.toy": ""
        ])
        
        // When
        let result = sut.run(["check", "--json"], in: repository.folder)
        
        // Then
        #expect(result.output == [
            #"{"diagnostics":[{"fixable":true,"line":1,"message":"it has `bad`","place":"Sources/App/a.toy","#,
            #""rule":"word-ban","severity":"error"}],"ignored":1,"#,
            #""rules":[{"hidden":0,"judged":4,"read":4,"rule":"word-ban"}],"unread":[],"unrooted":["b.toy"],"#,
            #""unused":[{"configuration":"a/plumb.toml","pattern":"*.log"},"#,
            #"{"configuration":"a/plumb.toml","pattern":"gone/**","regex":"b\\w","#,
            #""rule":"word-ban"}]}"#,
            "\n"
        ].joined())
    }
    
    @Test("The same place has the same report from any folder, and with paths or without")
    func reportsAlikeFromAnywhere() throws {
        // Given
        let repository = try repository([
            "a/plumb.toml": "rules.word-ban = { word = \"good\" }",
            "a/b/text.txt": "bad\ngood",
            "text.txt": "bad\ngood"
        ])
        let folder = repository.folder.appending(path: "a/b")
        let line = "a/b/text.txt:2: error: it has `good` [word-ban]\n"
        
        // When
        let whole = sut.run(["check"], in: repository.folder)
        let inner = sut.run(["check"], in: folder)
        let narrowed = [
            sut.run(["check", "text.txt"], in: folder),
            sut.run(["check", "a/b/"], in: repository.folder),
            sut.run(["check", "../../a/b", "."], in: folder),
            sut.run(["check", "--", folder.appending(path: "text.txt").path(percentEncoded: false)], in: folder)
        ]
        
        // Then
        #expect(whole == inner)
        #expect(whole.output.contains(line))
        for result in narrowed {
            #expect(result.output == line + "1 errors, 0 warnings, 1 fixable, 0 unused, 0 unread, 0 ignored, 1 rules\n")
        }
    }
    
    @Test("In a path `.`, `..` and a `/` at its end mean what they do to the system", arguments: [
        ("./b.txt", "a/b.txt"), ("../a//b.txt", "a/b.txt"), ("../../ROOT/a/b.txt", "a/b.txt"), ("..", "."),
        ("../c/", "c"), ("../c/d/.", "c/d"), ("link/../e.txt", "c/e.txt"), ("link/..", "c"),
        ("b.txt/", nil), ("b.txt/.", nil), ("b.txt/../b.txt", nil), ("gone/../b.txt", nil), ("link/../b.txt", nil),
        ("../../b.txt", nil)
    ])
    func readsPath(text: String, expected: String?) throws {
        // Given
        let repository = try repository(["a/b.txt": "bad", "c/e.txt": "bad", "c/d/f.txt": "bad"])
        try repository.link("a/link", to: "../c/d")
        let folder = repository.folder.appending(path: "a", directoryHint: .isDirectory)
        let path = text.replacing("ROOT", with: repository.folder.lastPathComponent)
        let places = ["a/b.txt", "c/d/f.txt", "c/e.txt"].filter { place in
            expected == "." || place == expected || place.hasPrefix("\(expected ?? "")/")
        }
        
        // When
        let relative = sut.run(["check", path], in: folder)
        let absolute = sut.run(["check", folder.path(percentEncoded: false) + path], in: repository.folder)
        
        // Then
        #expect(relative.output.split(separator: "\n").dropLast().map(String.init) == places.map { place in
            "\(place):1: error: it has `bad` [word-ban]"
        })
        #expect(relative.status == (expected == nil ? .incomplete : .errors))
        #expect(absolute.output == relative.output)
        #expect(absolute.status == relative.status)
    }
    
    @Test("An ignored file is not opened")
    func leavesIgnoredShut() throws {
        // Given
        let repository = try repository(["plumb.toml": "ignored = [\"shut.txt\"]", "shut.txt": "bad"])
        try FileManager.default.setAttributes(
            [.posixPermissions: 0],
            ofItemAtPath: repository.folder.appending(path: "shut.txt").path(percentEncoded: false)
        )
        
        // When
        let result = sut.run(["check"], in: repository.folder)
        
        // Then
        #expect(result.output == "0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 1 ignored, 1 rules\n")
        #expect(result.status == .clean)
    }
    
    @Test("A path to an ignored file narrows the report to nothing")
    func acceptsIgnoredPath() throws {
        // Given
        let repository = try repository([
            "plumb.toml": "ignored = [\"old/**\"]",
            "old/text.txt": "bad",
            "text.txt": "bad"
        ])
        
        // When
        let results = ["old", "old/text.txt"].map { sut.run(["check", $0], in: repository.folder) }
        
        // Then
        #expect(results.map(\.output) == Array(
            repeating: "0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 1 ignored, 1 rules\n",
            count: 2
        ))
    }
    
    @Test("A fix is written to the files it changes, and what is left is reported")
    func writesFixes() throws {
        // Given
        let repository = try repository(["b.txt": "a bad b", "a.txt": "bad", "c/c.txt": "bad"])
        try repository.git("add", ".")
        
        // When
        let result = sut.run(["fix", "a.txt", "b.txt"], in: repository.folder)
        
        // Then
        #expect(try repository.read("b.txt") == "a  b")
        #expect(try repository.read("c/c.txt") == "bad")
        #expect(result.output == """
            a.txt: fixed
            b.txt: fixed
            0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 0 ignored, 1 rules

            """)
        #expect(result.status == .clean)
    }
    
    @Test("A file that cannot be written is told, the others are written, and the report is of what then stands")
    func tellsUnwritten() throws {
        // Given
        let repository = try repository(["a.txt": "bad", "b.txt": "bad", "c.txt": "bad"])
        try repository.git("add", ".")
        try repository.allow(0o444, at: "b.txt")
        
        // When
        let result = sut.run(["fix"], in: repository.folder)
        
        // Then
        #expect(result.output == """
            a.txt: fixed
            b.txt: unwritten: Permission denied
            c.txt: fixed
            b.txt:1: error: it has `bad` [word-ban]
            1 errors, 0 warnings, 1 fixable, 0 unused, 0 unread, 0 ignored, 1 rules

            """)
        #expect(result.status == .incomplete)
        #expect(try ["a.txt", "b.txt", "c.txt"].map(repository.read) == ["", "bad", ""])
    }
    
    @Test("Where git has no text of a file to fix, none is written, and the first three are named", arguments: [
        (1, "1 of the files to fix: `b/1.txt`"),
        (3, "3 of the files to fix: `b/1.txt`, `b/2.txt`, `b/3.txt`"),
        (4, "4 of the files to fix: `b/1.txt`, `b/2.txt`, `b/3.txt` and 1 more")
    ])
    func refusesUntracked(count: Int, message: String) throws {
        // Given
        let paths = (1 ... count).map { "b/\($0).txt" }
        let repository = try repository(["a.txt": "bad"])
        try repository.git("add", ".")
        for path in paths {
            try repository.write("bad", to: path)
        }
        
        // When
        let result = sut.run(["fix"], in: repository.folder)
        
        // Then
        #expect(result.error == """
            tool: nothing is written, since git has no text to go back to for \(message); \
            `git add` them, or give `--allow-untracked`

            """)
        #expect(result.output.isEmpty)
        #expect(result.status == .incomplete)
        #expect(try (["a.txt"] + paths).map(repository.read).allSatisfy { $0 == "bad" })
    }
    
    @Test("A folder that git knows nothing of is the repository's around it, and is not fixed")
    func refusesUntrackedFolder() throws {
        // Given
        let repository = try repository(["a.txt": "bad", "work/b.txt": "bad"])
        
        // When
        let result = sut.run(["fix"], in: repository.folder.appending(path: "work"))
        
        // Then
        #expect(result.error.contains(" 2 of the files to fix: `a.txt`, `work/b.txt`; "))
        #expect(result.status == .incomplete)
        #expect(try ["a.txt", "work/b.txt"].map(repository.read) == ["bad", "bad"])
    }
    
    @Test("A file that git has no text of is fixed where that is allowed")
    func fixesUntracked() throws {
        // Given
        let repository = try repository(["a.txt": "bad"])
        
        // When
        let result = sut.run(["fix", "--allow-untracked"], in: repository.folder)
        
        // Then
        #expect(result.output == "a.txt: fixed\n0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 0 ignored, 1 rules\n")
        #expect(result.status == .clean)
        #expect(try repository.read("a.txt").isEmpty)
    }
    
    @Test("A file changed since it was added is fixed, whatever else git has no text of that is not to be written")
    func fixesChanged() throws {
        // Given
        let repository = try repository(["a.txt": "good"])
        try repository.git("add", ".")
        try repository.write("good bad", to: "a.txt")
        try repository.write("good", to: "new.txt")
        try repository.write("bad", to: "b/new.txt")
        
        // When
        let result = sut.run(["fix", "a.txt", "new.txt"], in: repository.folder)
        
        // Then
        #expect(result.output == "a.txt: fixed\n0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 0 ignored, 1 rules\n")
        #expect(try ["a.txt", "new.txt", "b/new.txt"].map(repository.read) == ["good ", "good", "bad"])
    }
    
    @Test("A control character is printed as TOML writes it, so that each thing has one line")
    func escapesControlCharacters() throws {
        // Given
        let repository = try repository([
            "a\nb\u{1B}.txt": "bad",
            "plumb.toml": "ignored = [\"c\\td\"]"
        ])
        try repository.git("add", ".")
        let broken = try self.repository(["plumb.toml": "\"a\\u001Bb\" = 1"])
        
        // When
        let results = [sut.run(["fix"], in: repository.folder), sut.run(["check"], in: broken.folder)]
        
        // Then
        #expect(results[0].output.hasPrefix("a\\nb\\u001B.txt: fixed\n"))
        #expect(results[0].output.contains("\nplumb.toml: unused: ignored c\\td\n"))
        #expect(results[1].error == "tool: plumb.toml: there is no key `a\\u001Bb`\n")
    }
    
    @Test("A rule asked for at an ignored place says that nothing is judged there", arguments: [
        ("a/old.txt", "a/plumb.toml:\n    [rules.word-ban]\n    word = \"good\"\n"),
        ("a/old", "a/plumb.toml:\n    [rules.word-ban]\n    word = \"good\"\n"),
        ("old.txt", nil)
    ])
    func showsIgnored(path: String, setting: String?) throws {
        // Given
        let repository = try repository([
            "plumb.toml": "ignored = [\"old.txt\"]",
            "a/plumb.toml": "ignored = [\"old/**\", \"old.txt\"]\nrules.word-ban = { word = \"good\" }",
            "a/old.txt": "bad",
            "a/old/text.txt": "bad",
            "old.txt": "bad"
        ])
        
        // When
        let result = sut.run(["rule", "word-ban", path], in: repository.folder)
        
        // Then
        let expected = setting.map { "At \(path), from \($0)" } ?? "At \(path) no configuration sets it.\n"
        #expect(result.output.hasSuffix("\n\n\(expected)Nothing is judged there: it is ignored.\n"))
        #expect(result.status == .clean)
    }
    
    @Test("The rules are listed and one is shown without a repository")
    func showsRules() {
        // Given
        let folder = FileManager.default.temporaryDirectory
        
        // When
        let list = sut.run(["rule"], in: folder)
        let rule = sut.run(["rule", "word-ban"], in: folder)
        
        // Then
        #expect(list.output == "word-ban: error: No line has the word.\n")
        #expect(rule.output == """
            word-ban (error)

            No line has the word.

            Reason: A test needs a rule.

            Values:
                word = "bad"

            Found in:
                a.txt
                    bad
                    good
                found at a.txt:1
                a.txt, fixed

                    good

            Nothing is found in:
                a.txt
                    good

            """)
        #expect(rule.status == .clean)
    }
    
    @Test("A rule is shown with the setting in force at a path and the file that gave it", arguments: [
        ("a/b", "At a/b, from a/plumb.toml:\n    [rules.word-ban]\n    word = \"good\"\n"),
        ("c", "At c, from c/plumb.toml:\n    [rules.word-ban]\n    enabled = true\n"),
        (
            "d/text.txt",
            "At d/text.txt, from d/plumb.toml:\n    [rules.word-ban]\n    enabled = false\n"
                + "    reason = \"It is old.\"\n"
        ),
        (".", "At . no configuration sets it, and it has its standard.\n")
    ])
    func showsSetting(path: String, expected: String) throws {
        // Given
        let repository = try repository([
            "a/plumb.toml": "rules.word-ban = { word = \"good\" }",
            "a/b/text.txt": "",
            "c/plumb.toml": "rules.word-ban = { enabled = true }",
            "d/plumb.toml": "rules.word-ban = { enabled = false, reason = \"It is old.\" }",
            "d/text.txt": ""
        ])
        
        // When
        let result = sut.run(["rule", "word-ban", path], in: repository.folder)
        
        // Then
        #expect(result.output.hasSuffix("\n\n\(expected)"))
        #expect(result.status == .clean)
    }
    
    @Test("A rule without a reason and examples is shown by what it has")
    func showsShortCustomRule() throws {
        // Given
        let configuration = Self.customRule.split(separator: "\n").prefix(5).joined(separator: "\n")
        let repository = try repository(["plumb.toml": configuration])
        
        // When
        let rule = sut.run(["rule", "no-print"], in: repository.folder)
        
        // Then
        #expect(rule.output == """
            no-print (error)

            No line of a file at `**` matches `print`.

            Limitation: The configuration that writes it is not looked at, and nor is a file that has no text.

            """)
    }
    
    @Test("The rules a configuration writes are listed and shown, with the setting where they are there")
    func showsCustomRules() throws {
        // Given
        let repository = try repository(["a/plumb.toml": Self.customRule, "a/b/a.txt": "", "b/a.txt": ""])
        
        // When
        let list = sut.run(["rule"], in: repository.folder)
        let rule = sut.run(["rule", "no-print"], in: repository.folder)
        let settings = ["a/b", "b"].map { sut.run(["rule", "no-print", $0], in: repository.folder) }
        
        // Then
        #expect(list.output == """
            no-print: error: No line of a file at `a/**` matches `print`.
            word-ban: error: No line has the word.

            """)
        #expect(rule.output == """
            no-print (error)

            No line of a file at `a/**` matches `print`.

            Reason: It is a test.

            Limitation: The configuration that writes it is not looked at, and nor is a file that has no text.

            Found in:
                a/**
                    print(1)
                found at a/**:1

            Nothing is found in:
                a/**
                    log(1)

            """)
        #expect(settings.map { String($0.output.dropFirst(rule.output.count)) } == [
            "\nAt a/b no configuration sets it, and it has its standard.\n",
            "\nNothing is judged at b: the rule is there where a/plumb.toml holds.\n"
        ])
        #expect(([list, rule] + settings).allSatisfy { $0.status == .clean })
    }
    
    @Test("The configurations are read for every rule at once and for one the style does not have", arguments: [
        (["rule"], CommandStatus.incomplete),
        (["rule", "no-print"], .incomplete),
        (["rule", "word-ban"], .clean)
    ])
    func readsConfigurationsForRules(words: [String], status: CommandStatus) throws {
        // Given
        let repository = try repository(["plumb.toml": "ruels = {}"])
        
        // When
        let result = sut.run(words, in: repository.folder)
        
        // Then
        #expect(result.status == status)
        #expect(result.error == (status == .clean ? "" : "tool: plumb.toml: there is no key `ruels`\n"))
    }
    
    @Test("Help is told of the tool and of each command", arguments: [
        ["--help"], ["check", "--help"], ["fix", "--help"], ["rule", "--help"]
    ])
    func helps(words: [String]) {
        // Given
        let folder = FileManager.default.temporaryDirectory
        
        // When
        let result = sut.run(words, in: folder)
        
        // Then
        #expect(result.output.hasPrefix("usage:"))
        #expect(result.output.contains("tool \(words[0] == "--help" ? "check" : words[0]) ["))
        #expect(result.status == .clean)
    }
    
    @Test("What cannot be done is one line on the error output and nothing on the other", arguments: [
        ([], "a command is needed; --help tells which there are"),
        (["chekc"], "there is no command `chekc`"),
        (["help"], "there is no command `help`"),
        (["--help", "check"], "`--help` stands alone, or alone after a command"),
        (["fix", "a", "--help"], "`--help` stands alone, or alone after a command"),
        (["check", "--help", "--json"], "`--help` stands alone, or alone after a command"),
        (["rule", "--", "--help"], "there is no rule `--help`"),
        (["check", "--josn"], "there is no option `--josn`"),
        (["check", "-"], "there is no option `-`"),
        (["fix", "--json"], "there is no option `--json`"),
        (["check", "--allow-untracked"], "there is no option `--allow-untracked`"),
        (["check", "Suorces"], "nothing of the repository is at `Suorces`"),
        (["check", "sources"], "nothing of the repository is at `sources`"),
        (["check", "Sources/../sources"], "nothing of the repository is at `Sources/../sources`"),
        (["check", ""], "nothing of the repository is at ``"),
        (["check", "../.."], "nothing of the repository is at `../..`"),
        (["check", "/"], "nothing of the repository is at `/`"),
        (["check", "--", "--json"], "nothing of the repository is at `--json`"),
        (["check", "--", "--plugin"], "nothing of the repository is at `--plugin`"),
        (["check", "--plugin"], "`--plugin` is followed by the path of a program"),
        (["check", "--plugin", "--json"], "`--plugin` is followed by the path of a program"),
        (["check", "--plugin", "--", "a"], "`--plugin` is followed by the path of a program"),
        (["fix", "--plugin", "nowhere"], "there is no program at `nowhere`"),
        (["rule", "--plugin", "Sources"], "there is no program at `Sources`"),
        (["rule", "--plugin", "Sources/App/a.toy"], "there is no program at `Sources/App/a.toy`"),
        (["rule", "word-bun"], "there is no rule `word-bun`"),
        (["rule", "word-ban", "Suorces"], "nothing of the repository is at `Suorces`"),
        (["rule", "word-ban", ".", "."], "nothing takes the argument `.`")
    ])
    func refuses(words: [String], message: String) throws {
        // Given
        let repository = try repository(["Sources/App/a.toy": "good"])
        
        // When
        let result = sut.run(words, in: repository.folder)
        
        // Then
        #expect(result.error == "tool: \(message)\n")
        #expect(result.output.isEmpty)
        #expect(result.status == .incomplete)
    }
    
    @Test("Every configuration that does not read has its line, and nothing is judged or written", arguments: [
        "check", "fix"
    ])
    func refusesConfigurations(command: String) throws {
        // Given
        let repository = try repository([
            "plumb.toml": "rule = {}",
            "a.txt": "bad"
        ])
        let inner = try self.repository([
            "b/plumb.toml": "\nrules = [",
            "a/plumb.toml": "rules.word-bun = {}",
            "a.txt": "bad"
        ])
        
        // When
        let results = [repository, inner].map { sut.run([command], in: $0.folder) }
        
        // Then
        #expect(results[0].error == "tool: plumb.toml: there is no key `rule`\n")
        let lines = results[1].error.split(separator: "\n")
        #expect(lines.count == 2)
        #expect(lines.first == "tool: a/plumb.toml: `rules.word-bun`: there is no rule `word-bun`")
        #expect(lines.last?.hasPrefix("tool: b/plumb.toml:2: ") == true)
        #expect(results.map(\.output) == ["", ""])
        #expect(results.map(\.status) == [.incomplete, .incomplete])
        #expect(try inner.read("a.txt") == "bad")
    }
    
    @Test("With no rule nothing is found, the report counts none, and a custom rule is judged alone")
    func judgesWithoutStyle() throws {
        // Given
        let sut = CommandRunner(name: "tool", style: Style(languages: [], rules: []))
        let repositories = try [
            repository(["a.toy": "bad"]),
            repository(["a.toy": "print(1)", "plumb.toml": "ignored = [\"plumb.toml\"]\n\n" + Self.customRule])
        ]
        
        // When
        let results = repositories.map { sut.run(["check"], in: $0.folder) }
        
        // Then
        #expect(results[0].output == "0 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 0 ignored, 0 rules\n")
        #expect(results[1].output == """
            a.toy:1: error: log it [no-print]
            1 errors, 0 warnings, 0 fixable, 0 unused, 0 unread, 1 ignored, 1 rules

            """)
        #expect(results.map(\.status) == [.clean, .errors])
    }
    
    @Test("A folder in no repository and a list of rules that is no style are refused")
    func refusesWithoutRepository() {
        // Given
        let folder = FileManager.default.temporaryDirectory
        let twice = CommandRunner(name: "tool", style: Style(languages: [], rules: [WordBan.self, WordBan.self]))
        
        // When
        let results = [sut.run(["check"], in: folder), twice.run(["rule"], in: folder)]
        
        // Then
        #expect(results[0].error.hasPrefix("tool: no repository holds "))
        #expect(results[1].error == "tool: the style has two rules named `word-ban`\n")
        #expect(results.map(\.status) == [.incomplete, .incomplete])
    }
    
    // MARK: - Public
    // MARK: - Private
    /// A repository of `files`, with the source roots declared where they say nothing of the root.
    private func repository(_ files: [String: String]) throws -> TemporaryRepository {
        let repository = try TemporaryRepository()
        if files["Sources/App/a.toy"] != nil {
            try repository.write(Self.configuration, to: "plumb.toml")
        }
        for (path, text) in files {
            try repository.write(text, to: path)
        }
        
        return repository
    }
}
