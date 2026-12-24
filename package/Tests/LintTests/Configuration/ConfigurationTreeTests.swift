//
//  ConfigurationTreeTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

@testable import Lint
import LintTestSupport
import Testing

@Suite("ConfigurationTree")
struct ConfigurationTreeTests {
    // MARK: - Property
    private let style = Style(languages: [ToyLanguage()], rules: [WordBan.self, FolderBan.self, CommitTitle.self])
    
    private var sources: [any RuleSource] {
        get throws { [try StyleSource(style)] }
    }
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The nearest configuration that sets a rule is in force, however many are on the way")
    func findsNearest() throws {
        // Given
        let tree = tree([
            "plumb.toml": "rules.word-ban = { word = \"one\" }\nrules.commit-title = { limit = 1 }",
            "a/plumb.toml": "rules.word-ban = { word = \"two\" }",
            "a/b/plumb.toml": "rules.commit-title = { enabled = true }",
            "a/b/c/plumb.toml": "rules.word-ban = { enabled = false, reason = \"It is a test.\" }",
            "a/b/c/d.txt": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, sources: sources)
        
        // Then
        let places: [Path] = [.root, "ab", "a", "a/x.txt", "a/b", "a/b/c", "a/b/c/d.txt"]
        #expect(places.map { sut.setting(of: "word-ban", at: .path($0))?.configuration } == [
            "plumb.toml", "plumb.toml", "a/plumb.toml", "a/plumb.toml", "a/plumb.toml",
            "a/b/c/plumb.toml", "a/b/c/plumb.toml"
        ])
        #expect(places.map { sut.setting(of: "commit-title", at: .path($0))?.configuration } == [
            "plumb.toml", "plumb.toml", "plumb.toml", "plumb.toml",
            "a/b/plumb.toml", "a/b/plumb.toml", "a/b/plumb.toml"
        ])
        #expect(sut.setting(of: "word-ban", at: .content(word: "commit", name: "1a"))?.configuration == "plumb.toml")
        #expect(sut.setting(of: "folder-ban", at: .path("a/b")) == nil)
    }
    
    @Test("Source roots are counted from the folder of each configuration, and add up")
    func addsSourceRoots() throws {
        // Given
        let tree = tree([
            "plumb.toml": "source_roots = [\"Sources/*\"]",
            "Tool/plumb.toml": "source_roots = [\"Sources/*\", \".\"]",
            "Sources/App/a.toy": "",
            "Tool/Sources/Run/a.toy": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, sources: sources)
        
        // Then
        #expect(sut.sourceRoots == ["Sources/App", "Tool", "Tool/Sources/Run"])
    }
    
    @Test("Every configuration that does not read is named, in the order of the places")
    func namesEachMistake() {
        // Given
        let tree = tree([
            "plumb.toml": "",
            "b/plumb.toml": "rules.word-bun = {}",
            "a/plumb.toml": "\nrules = [",
            "c/plumb.toml": "ruels = {}"
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: sources) }
        
        // Then
        #expect(error?.errors.map(\.path) == ["a/plumb.toml", "b/plumb.toml", "c/plumb.toml"])
        #expect(error?.errors.map(\.line) == [2, nil, nil])
        #expect(error?.errors.last?.description == "c/plumb.toml: there is no key `ruels`")
    }
    
    @Test("Below a configuration that does not read none is read")
    func stopsBelowMistake() {
        // Given
        let tree = tree(["a/plumb.toml": "ruels = {}", "a/b/plumb.toml": "ruels = {}", "ab/plumb.toml": "ruels = {}"])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: sources) }
        
        // Then
        #expect(error?.errors.map(\.path) == ["a/plumb.toml", "ab/plumb.toml"])
    }
    
    @Test("A source root that is no folder below the configuration is an error", arguments: [
        "Sources", "b.toy", "**/Sources"
    ])
    func refusesMissingRoot(pattern: String) {
        // Given
        let tree = tree([
            "Sources/a.toy": "",
            "a/plumb.toml": "source_roots = [\"\(pattern)\"]",
            "a/b.toy": ""
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: sources) }
        
        // Then
        #expect(error?.description == "a/plumb.toml: no folder is the source root `\(pattern)`")
    }
    
    @Test("A configuration is named once however many of its source roots are no folder")
    func namesConfigurationOnce() {
        // Given
        let tree = tree([
            "b/plumb.toml": "source_roots = [\"one\", \"two\"]",
            "a/plumb.toml": "source_roots = [\".\", \"three\", \"four\"]"
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: sources) }
        
        // Then
        #expect(error?.errors.map(\.path) == ["a/plumb.toml", "b/plumb.toml"])
    }
    
    @Test("Values and source roots are looked at together, once every configuration reads otherwise", arguments: [
        ("", [
            "a/plumb.toml: `rules.word-ban.word`: it is a string and not date",
            "b/plumb.toml: no folder is the source root `c`"
        ]),
        ("ruels = {}", ["d/plumb.toml: there is no key `ruels`"])
    ])
    func looksLastAtValues(text: String, expected: [String]) {
        // Given
        let tree = tree([
            "a/plumb.toml": "source_roots = [\"c\"]\nrules.word-ban = { word = 2026-12-25 }",
            "b/plumb.toml": "source_roots = [\"c\"]",
            "d/plumb.toml": text
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: sources) }
        
        // Then
        #expect(error?.errors.map(\.description) == expected)
    }
    
    @Test("A plugin that any configuration asks for is there, and one that none asks for may be")
    func asksForPlugins() throws {
        // Given
        let tree = tree([
            "plumb.toml": "plugins = [\"one\"]",
            "a/plumb.toml": "plugins = [\"two\", \"one\"]\nrules.second = { enabled = true }"
        ])
        let plugins = [("one", "first"), ("two", "second"), ("three", "third")].map { name, rule in
            ToySource(RuleName(name), rule: RuleName(rule))
        }
        
        // When
        let sut = try ConfigurationTree(of: tree, sources: sources + plugins)
        
        // Then
        #expect(sut.declarations.map(\.name).suffix(3) == ["first", "second", "third"])
    }
    
    @Test("A configuration that asks for a plugin that is not handed over is refused for that before all else")
    func refusesMissingPlugin() {
        // Given
        let tree = tree([
            "a/plumb.toml": "ruels = {}\nplugins = [1, \"one\", \"two\"]\nrules.second = { enabled = true }",
            "b/plumb.toml": "plugins = \"one\"",
            "c/plumb.toml": "plugins = [\"one\", 1]",
            "d/plumb.toml": "rules.second = { enabled = true }"
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) {
            try sut.init(of: tree, sources: sources + [ToySource("one", rule: "first")])
        }
        
        // Then
        #expect(error?.errors.map(\.description) == [
            "a/plumb.toml: `plugins[2]`: the plugin `two` is not handed over",
            "b/plumb.toml: `plugins`: it is an array and not string",
            "c/plumb.toml: `plugins[1]`: it is a string and not integer",
            "d/plumb.toml: `rules.second`: there is no rule `second`"
        ])
    }
    
    @Test("The files that patterns match are ignored, each from its own folder")
    func ignoresFiles() throws {
        // Given
        let tree = tree([
            "plumb.toml": "ignored = [\"Generated/**\", \"b\"]",
            "Generated/a.toy": "",
            "Generated/deep/a.toy": "",
            "a/plumb.toml": "ignored = [\"*.toy\"]",
            "a/a.toy": "",
            "a/b/a.toy": "",
            "b/a.toy": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, sources: sources)
        
        // Then
        #expect(sut.ignored == ["Generated/a.toy", "Generated/deep/a.toy", "a/a.toy"])
        let paths: [Path] = ["Generated", "Generated/deep", "Generated/a.toy", "a", "a/a.toy", "a/b", "b/a.toy", .root]
        #expect(paths.map(sut.isIgnored) == [true, true, true, false, true, false, false, false])
    }
    
    @Test("A configuration that one above it ignores says nothing, however it is written")
    func passesOverIgnoredConfiguration() throws {
        // Given
        let tree = tree([
            "plumb.toml": "ignored = [\"a/**\"]\nrules.word-ban = { word = \"one\" }",
            "a/plumb.toml": "this is no TOML",
            "a/b/plumb.toml": "ignored = [\"../../c.txt\"]\nrules.word-ban = { word = \"two\" }",
            "a/b/c.txt": "",
            "c.txt": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, sources: sources)
        
        // Then
        #expect(sut.setting(of: "word-ban", at: .path("a/b/c.txt"))?.configuration == "plumb.toml")
        #expect(sut.ignored == ["a/plumb.toml", "a/b/plumb.toml", "a/b/c.txt"])
    }
    
    @Test("A configuration that ignores itself holds, and its file is ignored")
    func holdsWhenIgnoringItself() throws {
        // Given
        let tree = tree([
            "a/plumb.toml": "ignored = [\"**\"]\nrules.word-ban = { enabled = true }",
            "a/a.txt": "",
            "b.txt": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, sources: sources)
        
        // Then
        #expect(sut.ignored == ["a/plumb.toml", "a/a.txt"])
        #expect(sut.setting(of: "word-ban", at: .path("a"))?.configuration == "a/plumb.toml")
    }
    
    @Test("A folder all of whose files are ignored is no source root")
    func findsNoRootInIgnoredFolder() {
        // Given
        let tree = tree([
            "plumb.toml": "ignored = [\"Sources/Old/**\"]\nsource_roots = [\"Sources/Old\"]",
            "Sources/Old/a.toy": ""
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, sources: sources) }
        
        // Then
        #expect(error?.description == "plumb.toml: no folder is the source root `Sources/Old`")
    }
    
    // MARK: - Public
    // MARK: - Private
    private func tree(_ files: [Path: String]) -> WorkingTree {
        WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })
    }
}
