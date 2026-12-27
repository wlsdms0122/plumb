//
//  StyleTests.swift
//  JSilverStyleTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import JSilverStyle
import Lint
import LintHistory
import LintTestSupport
import Testing

@Suite("Style.jsilver")
struct StyleTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The examples of every rule hold", arguments: Style.jsilver.rules.map { $0.description.name })
    func holdsExamples(name: RuleName) throws {
        // Given
        let sut = try ExampleVerifier(style: style(of: name))
        
        // When
        let failures = sut.failures()
        
        // Then
        #expect(failures.isEmpty)
    }
    
    @Test("A fix ends its lines as the file does", arguments: Style.jsilver.rules.compactMap { rule in
        rule.description.examples.contains { !$0.fixed.isEmpty } ? rule.description.name : nil
    })
    func keepsLineEnds(name: RuleName) throws {
        // Given
        let style = style(of: name)
        let sut = Fixer(linter: try Linter(style: style))
        
        for example in style.rules.flatMap({ $0.description.examples }) where !example.fixed.isEmpty {
            var files = example.files.mapValues(withCarriageReturns)
            files[Path(Configuration.fileName)] = example.configuration
            
            // When
            let result = try sut.fix(ContentSet([
                WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })
            ]))
            
            // Then
            let texts = Dictionary(uniqueKeysWithValues: result.files.map { ($0.path, $0.text ?? "") })
            let expected = Dictionary(uniqueKeysWithValues: example.fixed.map { path, text in
                // A file of one line has no line end to follow.
                (path, example.files[path]?.contains("\n") == true ? withCarriageReturns(text) : text)
            })
            #expect(texts == expected)
        }
    }
    
    @Test("Rules on what languages share hold a language the style has never met")
    func judgesAnotherLanguage() throws {
        // Given
        let style = Style(languages: [ToyLanguage()], rules: Style.jsilver.rules)
        let files: [Path: String] = [
            "plumb.toml": "source_roots = [\"Sources/*\"]",
            "Sources/App/Format/Format.toy": "type Format\nuse Page",
            "Sources/App/Page/Page.toy": "type Page\n# 1\n# 2\n# 3\n# 4\n# 5\n# 6\nuse Format",
            "Sources/App/Page/Leaf/Leaf.toy": "type Leaf"
        ]
        let sut = try Linter(style: style)
        
        // When
        let report = try sut.report(on: ContentSet([
            WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })
        ]))
        
        // Then
        #expect(report.diagnostics.map { "\($0.location) \($0.rule)" } == [
            "Sources/App/Format/Format.toy:2 sibling-cycle",
            "Sources/App/Page/Leaf folder-kind",
            "Sources/App/Page/Page.toy:2 comment-length",
            "Sources/App/Page/Page.toy:8 sibling-cycle"
        ])
    }
    
    @Test("A file that is not text is passed over")
    func passesOverBytes() throws {
        // Given
        let configuration = """
            source_roots = ["Sources/*"]

            [rules.specification-citation]
            prefix = "APP"
            folders = []
            """
        let sut = try Linter(style: .jsilver)
        
        // When
        let report = try sut.report(on: ContentSet([WorkingTree(files: [
            File(path: "plumb.toml", text: configuration),
            File(path: "Sources/App/Page/Page.swift", text: "struct Page {}"),
            File(path: "Sources/App/Page/image.png", bytes: Data("APP-1".utf8) + Data([0xFF]))
        ]), CommitHistory([])]))
        
        // Then
        #expect(report.diagnostics.allSatisfy { $0.location.place != .path("Sources/App/Page/image.png") })
        #expect(report.unread.isEmpty)
        #expect(report.judgements.first { $0.rule == "specification-citation" }?.judged == 3)
    }
    
    @Test("A rule on a group of folders is set where the group is")
    func setsGroupWhereItIs() throws {
        // Given
        let files: [Path: String] = [
            "plumb.toml": "source_roots = [\"Sources/*\"]",
            "Sources/App/Format/plumb.toml": "rules.sibling-cycle = { enabled = false, reason = \"It is a test.\" }",
            "Sources/App/Format/Format/Format.swift": "struct Format { let page: Page }",
            "Sources/App/Format/Field/Field.swift": "struct Field { let width: Width }",
            "Sources/App/Format/Width/Width.swift": "struct Width { let field: Field }",
            "Sources/App/Page/Page.swift": "struct Page { let format: Format }"
        ]
        let sut = try Linter(style: .jsilver)
        
        // When
        let report = try sut.report(on: ContentSet([
            WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })
        ]))
        
        // Then
        #expect(report.diagnostics.filter { $0.rule == "sibling-cycle" }.map { "\($0.location) \($0.rule)" } == [
            "Sources/App/Format/Format/Format.swift:1 sibling-cycle",
            "Sources/App/Page/Page.swift:1 sibling-cycle"
        ])
    }
    
    @Test("A value that is the name of a folder says so in its key", arguments: [
        ("error-in-model", ["model_folder"]),
        ("extension-place", ["model_extension_folder", "model_folder"]),
        ("folder-kind", ["model_extension_folder", "model_folder", "tests_folder"]),
        ("outside-extension", ["model_extension_folder", "model_folder", "tests_folder"]),
        ("part-in-group", ["model_extension_folder", "model_folder", "tests_folder"]),
        ("public-surface", ["surface_folder"]),
        ("tier-direction", ["tier_folders"])
    ] as [(RuleName, [String])])
    func namesFolderValues(name: RuleName, expected: [String]) throws {
        // Given
        let sut = try #require(Style.jsilver.rules.first { $0.description.name == name })
        
        // When
        let form = try SettingForm(of: sut)
        
        // Then
        #expect(form.keys == expected)
    }
    
    @Test("A source that is ignored is not read, broken or not")
    func ignoresBroken() throws {
        // Given
        let files: [Path: String] = [
            "plumb.toml": "ignored = [\"fixture/**\"]",
            "fixture/plumb.toml": "this is no TOML",
            "fixture/Broken.swift": "struct {",
            "Page.swift": "let pages = [1,]"
        ]
        let sut = try Linter(style: .jsilver)
        
        // When
        let report = try sut.report(on: ContentSet([
            WorkingTree(files: files.map { File(path: $0.key, text: $0.value) }),
            CommitHistory([])
        ]))
        
        // Then
        #expect(report.unread.isEmpty)
        #expect(report.ignored == 2)
        #expect(report.unrooted == ["Page.swift"])
        #expect(report.diagnostics.map { "\($0.location) \($0.rule)" } == ["Page.swift:1 trailing-comma"])
    }
    
    // MARK: - Public
    // MARK: - Private
    private func style(of name: RuleName) -> Style {
        Style(
            languages: Style.jsilver.languages,
            rules: Style.jsilver.rules.filter { $0.description.name == name }
        )
    }
    
    private func withCarriageReturns(_ text: String) -> String {
        text.split(separator: "\n", omittingEmptySubsequences: false).joined(separator: "\r\n")
    }
}
