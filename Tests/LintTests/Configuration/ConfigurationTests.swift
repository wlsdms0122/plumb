//
//  ConfigurationTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

@testable import Lint
import LintTestSupport
import Testing

@Suite("Configuration")
struct ConfigurationTests {
    /// A rule whose value holds values of every shape.
    private struct Shaped: Rule {
        struct Part: Codable {
            let fullName: String
            let width: Double
        }
        
        enum Side: String, Codable {
            case left
            case right
        }
        
        static let description = RuleDescription(
            name: "shaped",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(configuration: """
                [rules.shaped]
                named_parts = [{ full_name = "a", width = 1.0 }]
                max_url_sizes = {}
                side = "left"
                is_strict = true
                """)]
        )
        static let standard: Shaped? = nil
        
        let namedParts: [Part]
        let maxURLSizes: [String: Int]
        let side: Side
        let isStrict: Bool
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    /// A rule without values.
    private struct Plain: Rule {
        static let description = RuleDescription(
            name: "plain",
            sentence: "",
            reason: "",
            severity: .error,
            examples: []
        )
        static let standard: Plain? = Plain()
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    /// A rule that does not take every number.
    private struct Limited: Rule {
        enum CodingKeys: CodingKey {
            case limit
        }
        
        struct LimitError: Error, CustomStringConvertible {
            let description = "the limit is at least 1"
        }
        
        static let description = RuleDescription(
            name: "limited",
            sentence: "",
            reason: "",
            severity: .error,
            examples: [Example(configuration: "rules.limited = { limit = 1 }")]
        )
        static let standard: Limited? = nil
        
        let limit: Int
        
        init(from decoder: any Decoder) throws {
            limit = try decoder.container(keyedBy: CodingKeys.self).decode(Int.self, forKey: .limit)
            guard limit > 0 else { throw LimitError() }
        }
        
        func findings(in subject: File) -> [Finding] { [] }
    }
    
    // MARK: - Property
    private let style = Style(
        languages: [],
        rules: [WordBan.self, Shaped.self, Plain.self, Limited.self, FolderBan.self]
    )
    
    private var sources: [any RuleSource] {
        get throws { [try StyleSource(style)] }
    }
    
    private var rules: [RuleName: RuleDeclaration] {
        get throws {
            Dictionary(uniqueKeysWithValues: try sources.flatMap(\.declarations).map { ($0.name, $0) })
        }
    }
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Everything a configuration says is read")
    func readsAll() throws {
        // Given
        let text = """
            source_roots = ["Sources/*"] # a comment

            [rules]
            plain = { enabled = true }
            word-ban = { enabled = false, reason = "It is a test." }

            [rules.shaped]
            side = "left"
            is_strict = true
            max_url_sizes = { aB = 1, "c.d" = 2 }

            [[rules.shaped.named_parts]]
            full_name = "a"
            width = 1.5

            [[exceptions]]
            rule = "word-ban"
            path = "a/**"
            regex = "b.d"
            reason = "It is old."
            """
        
        // When
        let sut = try Configuration(File(path: "plumb.toml", text: text), rules: rules)
        
        // Then
        guard
            case let .values(values) = sut.settings["shaped"],
            case .enabled = sut.settings["plain"],
            case .disabled("It is a test.") = sut.settings["word-ban"]
        else {
            Issue.record("the settings are \(sut.settings)")
            return
        }
        let shaped = try values.rule(Shaped.self, named: "shaped", in: .root)
        #expect(sut.settings.count == 3)
        #expect(sut.sourceRoots.map(\.text) == ["Sources/*"])
        #expect(sut.exceptions.map(\.rule) == ["word-ban"])
        #expect(sut.exceptions.map(\.pattern.text) == ["a/**"])
        #expect(sut.exceptions.map(\.expression) == ["b.d"])
        #expect(sut.exceptions.map(\.reason) == ["It is old."])
        #expect(shaped.namedParts.map(\.fullName) == ["a"])
        #expect(shaped.namedParts.map(\.width) == [1.5])
        #expect(shaped.maxURLSizes == ["aB": 1, "c.d": 2])
        #expect(shaped.side == .left)
        #expect(shaped.isStrict)
    }
    
    @Test("An empty text is a configuration that says nothing")
    func readsNothing() throws {
        // Given
        let text = ""
        
        // When
        let sut = try Configuration(File(path: "plumb.toml", text: text), rules: rules)
        
        // Then
        #expect(sut.sourceRoots.isEmpty)
        #expect(sut.settings.isEmpty)
        #expect(sut.exceptions.isEmpty)
    }
    
    @Test("What a configuration has wrong is an error that names the key", arguments: [
        ("ruels = {}", "there is no key `ruels`"),
        ("source_roots = \"a\"", "`source_roots`: it is an array and not string"),
        ("source_roots = [1]", "`source_roots[0]`: it is a string and not integer"),
        ("rules = 1", "`rules`: it is a table and not integer"),
        ("rules.word-bun = {}", "`rules.word-bun`: there is no rule `word-bun`"),
        ("rules.word-ban = {}", "`rules.word-ban.word` is missing"),
        ("rules.word-ban = { word = 1 }", "`rules.word-ban.word`: it is a string and not integer"),
        ("rules.word-ban = { word = \"a\", wrod = \"b\" }", "there is no key `rules.word-ban.wrod`"),
        ("rules.word-ban = false", "`rules.word-ban`: it is a table and not boolean"),
        ("rules.word-ban = { enabled = false }", "`rules.word-ban.reason` is missing"),
        ("rules.word-ban = { reason = \"a\" }", "`rules.word-ban.enabled` is missing"),
        ("rules.word-ban = { enabled = \"a\" }", "`rules.word-ban.enabled`: it is a boolean and not string"),
        (
            "rules.word-ban = { enabled = false, reason = \" \" }",
            "`rules.word-ban.reason`: it says why, and is empty"
        ),
        (
            "rules.word-ban = { enabled = false, reason = true }",
            "`rules.word-ban.reason`: it is a string and not boolean"
        ),
        (
            "rules.word-ban = { enabled = true, reason = \"a\" }",
            "`rules.word-ban.reason`: only a disabled rule has one"
        ),
        (
            "rules.word-ban = { enabled = false, reason = \"a\", word = \"b\" }",
            "there is no key `rules.word-ban.word`"
        ),
        ("rules.word-ban = { enabled = true, word = \"b\" }", "there is no key `rules.word-ban.word`"),
        ("rules.word-ban = { reason = \"a\", word = \"b\" }", "there is no key `rules.word-ban.word`"),
        ("rules.plain = {}", "`rules.plain`: the rule has no values"),
        ("rules.plain = { a = 1 }", "there is no key `rules.plain.a`"),
        (
            "rules.limited = { enabled = true }",
            "`rules.limited.enabled`: the rule has no standard; give its values"
        ),
        ("rules.limited = { limit = 0 }", "`rules.limited`: the limit is at least 1"),
        ("rules.limited = { limit = 1.0 }", "`rules.limited.limit`: it is an integer and not float"),
        ("exceptions = [{ path = \"a\", reason = \"b\" }]", "`exceptions[0].rule` is missing"),
        ("exceptions = [{ rule = \"plain\", reason = \"b\" }]", "`exceptions[0].path` is missing"),
        ("exceptions = [{ rule = \"plain\", path = \"a\" }]", "`exceptions[0].reason` is missing"),
        (
            "exceptions = [{ rule = \"plain\", path = \"a\", reason = \"\" }]",
            "`exceptions[0].reason`: it says why, and is empty"
        ),
        (
            "exceptions = [{ rule = \"plain\", path = \"a//b\", reason = \"b\" }]",
            "`exceptions[0].path`: `a//b` is no pattern of places"
        ),
        (
            "exceptions = [{ rule = \"plain\", path = \"commit:1a\", reason = \"b\" }]",
            "`exceptions[0].path`: `commit:1a` is no path, and only the configuration at the root speaks of it"
        ),
        ("source_roots = [\"/Sources\"]", "`source_roots[0]`: `/Sources` is no pattern of paths"),
        ("source_roots = [\"../Sources\"]", "`source_roots[0]`: `../Sources` is no pattern of paths"),
        (
            "rules.word-ban = { enabled = false, reason = \"\\t\\r \" }",
            "`rules.word-ban.reason`: it says why, and is empty"
        ),
        (
            "rules.folder-ban = { folders = [\"./b\"], names = {} }",
            "`rules.folder-ban.folders[0]`: `./b` is no path under the folder it is written from"
        ),
        (
            "rules.folder-ban = { folders = [\"commit:1a\"], names = {} }",
            "`rules.folder-ban.folders[0]`: `commit:1a` is no path under the folder it is written from"
        ),
        ("source_roots = [\"commit:1a\"]", "`source_roots[0]`: `commit:1a` is no pattern of paths"),
        (
            "exceptions = [{ rule = \"other\", path = \"a\", reason = \"b\" }]",
            "`exceptions[0].rule`: there is no rule `other`"
        ),
        (
            "exceptions = [{ rule = \"plain\", path = \"a\", line = 3, reason = \"b\" }]",
            "there is no key `exceptions[0].line`"
        ),
        (
            "exceptions = [{ rule = \"plain\", path = \"a\", regex = 1, reason = \"b\" }]",
            "`exceptions[0].regex`: it is a string and not integer"
        )
    ])
    func throwsOnMistake(text: String, expected: String) {
        // Given
        let sut = ConfigurationTree.self
        let tree = WorkingTree(files: [file(text)])
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: sources) }
        
        // Then
        #expect(error?.description == "a/plumb.toml: \(expected)")
    }
    
    @Test("A regular expression that does not read is refused in an exception as it is in a custom rule")
    func refusesBrokenExpression() {
        // Given
        let texts = [
            "exceptions = [{ rule = \"plain\", path = \"a\", regex = \"(\", reason = \"b\" }]",
            "custom_rules.no-print = { severity = \"error\", path = \"a\", regex = \"(\", message = \"b\" }"
        ]
        let sut = Configuration.self
        
        // When
        let errors = texts.map { text in
            #expect(throws: ConfigurationError.self) { try sut.init(file(text), rules: rules) }?.description
        }
        
        // Then
        #expect(errors[0]?.hasPrefix("a/plumb.toml: `exceptions[0].regex`: it does not read: ") == true)
        #expect(errors[0] == errors[1]?.replacing("custom_rules.no-print", with: "exceptions[0]"))
    }
    
    @Test("A regular expression stands beside a path alone, since only a file has lines")
    func refusesExpressionBesideContent() {
        // Given
        let text = "exceptions = [{ rule = \"plain\", path = \"commit:1a\", regex = \"a\", reason = \"b\" }]"
        let sut = Configuration.self
        
        // When
        let error = #expect(throws: ConfigurationError.self) {
            try sut.init(File(path: "plumb.toml", text: text), rules: rules)
        }
        
        // Then
        #expect(error?.description == "plumb.toml: `exceptions[0].regex`: `commit:1a` is no file and has no lines")
    }
    
    @Test("White space is space, tab and carriage return, so a reason of anything else is one")
    func takesReason() throws {
        // Given
        let text = "rules.word-ban = { enabled = false, reason = \" \u{A0}\" }"
        
        // When
        let sut = try Configuration(file(text), rules: rules)
        
        // Then
        #expect(sut.settings.count == 1)
    }
    
    @Test("No type is taken for another, at any depth", arguments: [
        (
            "{ named_parts = [{ full_name = \"a\", width = 1 }], max_url_sizes = {}, side = \"left\", "
                + "is_strict = true }",
            "`rules.shaped.named_parts[0].width`: it is a float and not integer"
        ),
        (
            "{ named_parts = [], max_url_sizes = { a = 1.0 }, side = \"left\", is_strict = true }",
            "`rules.shaped.max_url_sizes.a`: it is an integer and not float"
        ),
        (
            "{ named_parts = [], max_url_sizes = {}, side = \"left\", is_strict = 1 }",
            "`rules.shaped.is_strict`: it is a boolean and not integer"
        ),
        (
            "{ named_parts = [], max_url_sizes = {}, side = 2020-01-01, is_strict = true }",
            "`rules.shaped.side`: it is a string and not date"
        ),
        (
            "{ named_parts = [{ full_name = \"a\", width = 1.0, wide = 1 }], max_url_sizes = {}, side = \"left\", "
                + "is_strict = true }",
            "there is no key `rules.shaped.named_parts[0].wide`"
        ),
        (
            "{ named_parts = [], max_url_sizes = { a = 10:00:00 }, side = \"left\", is_strict = true }",
            "`rules.shaped.max_url_sizes.a`: it is an integer and not time"
        )
    ])
    func takesNoTypeForAnother(values: String, expected: String) {
        // Given
        let sut = ConfigurationTree.self
        let tree = WorkingTree(files: [file("rules.shaped = \(values)")])
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: sources) }
        
        // Then
        #expect(error?.description == "a/plumb.toml: \(expected)")
    }
    
    @Test("What is not TOML is an error at its line", arguments: [
        ("\nsource_roots = [", 2),
        ("source_roots = []\n\nsource_roots = []", 3),
        ("[rules.word-ban]\nword = \"a\"\n[rules.word-ban]\noff = \"b\"", 3),
        ("source_roots = []\n\0", 2),
        ("source_roots = []\n[rules.word-ban]\nword = \"a\\u0000b\"", 3)
    ])
    func throwsOnSyntax(text: String, expected: Int) {
        // Given
        let sut = Configuration.self
        
        // When
        let error = #expect(throws: ConfigurationError.self) { try sut.init(file(text), rules: rules) }
        
        // Then
        #expect(error?.line == expected)
        #expect(error?.path == "a/plumb.toml")
    }
    
    // MARK: - Public
    // MARK: - Private
    private func file(_ text: String) -> File {
        File(path: "a/plumb.toml", text: text)
    }
}
