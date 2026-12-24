//
//  ConfigurationTreeTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
@testable import Lint
import LintTestSupport

@Suite("ConfigurationTree")
struct ConfigurationTreeTests {
    // MARK: - Property
    private let style = Style(languages: [ToyLanguage()], rules: [WordBan.self, FolderBan.self, CommitTitle.self])
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The nearest configuration that sets a rule is in force, however many are on the way")
    func findsNearest() throws {
        // Given
        let tree = tree([
            "lint.toml": "rules.word-ban = { word = \"one\" }\nrules.commit-title = { limit = 1 }",
            "a/lint.toml": "rules.word-ban = { word = \"two\" }",
            "a/b/lint.toml": "rules.commit-title = \"standard\"",
            "a/b/c/lint.toml": "rules.word-ban = { off = \"It is a test.\" }",
            "a/b/c/d.txt": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, style: style)
        
        // Then
        let places: [Path] = [.root, "ab", "a", "a/x.txt", "a/b", "a/b/c", "a/b/c/d.txt"]
        #expect(places.map { sut.setting(of: "word-ban", at: .path($0))?.configuration } == [
            "lint.toml", "lint.toml", "a/lint.toml", "a/lint.toml", "a/lint.toml", "a/b/c/lint.toml", "a/b/c/lint.toml"
        ])
        #expect(places.map { sut.setting(of: "commit-title", at: .path($0))?.configuration } == [
            "lint.toml", "lint.toml", "lint.toml", "lint.toml", "a/b/lint.toml", "a/b/lint.toml", "a/b/lint.toml"
        ])
        #expect(sut.setting(of: "word-ban", at: .content(word: "commit", name: "1a"))?.configuration == "lint.toml")
        #expect(sut.setting(of: "folder-ban", at: .path("a/b")) == nil)
    }
    
    @Test("Source roots are counted from the folder of each configuration, and add up")
    func addsSourceRoots() throws {
        // Given
        let tree = tree([
            "lint.toml": "source_roots = [\"Sources/*\"]",
            "Tool/lint.toml": "source_roots = [\"Sources/*\", \".\"]",
            "Sources/App/a.toy": "",
            "Tool/Sources/Run/a.toy": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, style: style)
        
        // Then
        #expect(sut.sourceRoots == ["Sources/App", "Tool", "Tool/Sources/Run"])
    }
    
    @Test("Every configuration that does not read is named, in the order of the places")
    func namesEachMistake() {
        // Given
        let tree = tree([
            "lint.toml": "",
            "b/lint.toml": "rules.word-bun = {}",
            "a/lint.toml": "\nrules = [",
            "c/lint.toml": "ruels = {}"
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, style: style) }
        
        // Then
        #expect(error?.errors.map(\.path) == ["a/lint.toml", "b/lint.toml", "c/lint.toml"])
        #expect(error?.errors.map(\.line) == [2, nil, nil])
        #expect(error?.errors.last?.description == "c/lint.toml: there is no key `ruels`")
    }
    
    @Test("Below a configuration that does not read none is read")
    func stopsBelowMistake() {
        // Given
        let tree = tree(["a/lint.toml": "ruels = {}", "a/b/lint.toml": "ruels = {}", "ab/lint.toml": "ruels = {}"])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, style: style) }
        
        // Then
        #expect(error?.errors.map(\.path) == ["a/lint.toml", "ab/lint.toml"])
    }
    
    @Test("A source root that is no folder below the configuration is an error", arguments: [
        "Sources", "b.toy", "**/Sources"
    ])
    func refusesMissingRoot(pattern: String) {
        // Given
        let tree = tree([
            "Sources/a.toy": "",
            "a/lint.toml": "source_roots = [\"\(pattern)\"]",
            "a/b.toy": ""
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, style: style) }
        
        // Then
        #expect(error?.description == "a/lint.toml: no folder is the source root `\(pattern)`")
    }
    
    @Test("A configuration is named once however many of its source roots are no folder")
    func namesConfigurationOnce() {
        // Given
        let tree = tree([
            "b/lint.toml": "source_roots = [\"one\", \"two\"]",
            "a/lint.toml": "source_roots = [\".\", \"three\", \"four\"]"
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, style: style) }
        
        // Then
        #expect(error?.errors.map(\.path) == ["a/lint.toml", "b/lint.toml"])
    }
    
    @Test("The files that patterns match are ignored, each from its own folder")
    func ignoresFiles() throws {
        // Given
        let tree = tree([
            "lint.toml": "ignored = [\"Generated/**\", \"b\"]",
            "Generated/a.toy": "",
            "Generated/deep/a.toy": "",
            "a/lint.toml": "ignored = [\"*.toy\"]",
            "a/a.toy": "",
            "a/b/a.toy": "",
            "b/a.toy": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, style: style)
        
        // Then
        #expect(sut.ignored == ["Generated/a.toy", "Generated/deep/a.toy", "a/a.toy"])
        let paths: [Path] = ["Generated", "Generated/deep", "Generated/a.toy", "a", "a/a.toy", "a/b", "b/a.toy", .root]
        #expect(paths.map(sut.isIgnored) == [true, true, true, false, true, false, false, false])
    }
    
    @Test("A configuration that one above it ignores says nothing, however it is written")
    func passesOverIgnoredConfiguration() throws {
        // Given
        let tree = tree([
            "lint.toml": "ignored = [\"a/**\"]\nrules.word-ban = { word = \"one\" }",
            "a/lint.toml": "this is no TOML",
            "a/b/lint.toml": "ignored = [\"../../c.txt\"]\nrules.word-ban = { word = \"two\" }",
            "a/b/c.txt": "",
            "c.txt": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, style: style)
        
        // Then
        #expect(sut.setting(of: "word-ban", at: .path("a/b/c.txt"))?.configuration == "lint.toml")
        #expect(sut.ignored == ["a/lint.toml", "a/b/lint.toml", "a/b/c.txt"])
    }
    
    @Test("A configuration that ignores itself holds, and its file is ignored")
    func holdsWhenIgnoringItself() throws {
        // Given
        let tree = tree([
            "a/lint.toml": "ignored = [\"**\"]\nrules.word-ban = \"standard\"",
            "a/a.txt": "",
            "b.txt": ""
        ])
        
        // When
        let sut = try ConfigurationTree(of: tree, style: style)
        
        // Then
        #expect(sut.ignored == ["a/lint.toml", "a/a.txt"])
        #expect(sut.setting(of: "word-ban", at: .path("a"))?.configuration == "a/lint.toml")
    }
    
    @Test("A folder all of whose files are ignored is no source root")
    func findsNoRootInIgnoredFolder() {
        // Given
        let tree = tree([
            "lint.toml": "ignored = [\"Sources/Old/**\"]\nsource_roots = [\"Sources/Old\"]",
            "Sources/Old/a.toy": ""
        ])
        let sut = ConfigurationTree.self
        
        // When
        let error = #expect(throws: ConfigurationTreeError.self) { try sut.init(of: tree, style: style) }
        
        // Then
        #expect(error?.description == "lint.toml: no folder is the source root `Sources/Old`")
    }
    
    // MARK: - Public
    // MARK: - Private
    private func tree(_ files: [Path: String]) -> WorkingTree {
        WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })
    }
}
