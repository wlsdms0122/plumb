//
//  SwiftFileTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint
@testable import LintSwift
import Testing

@Suite("SwiftFile")
struct SwiftFileTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The Swift files are read, in a source root or not, and those that are not whole Swift are unread")
    func readsWholeFiles() {
        // Given
        let repository = Repository(
            ContentSet([WorkingTree(files: [
                File(path: "Package.swift", text: "let package = 1"),
                File(path: "Sources/App/Page.swift", text: "struct Page {}"),
                File(path: "Sources/App/Broken.swift", text: "struct Broken {"),
                File(path: "Sources/App/Bytes.swift", bytes: Data([0xFF])),
                File(path: "Sources/App/notes.md", text: "# Notes")
            ])]),
            sourceRoots: ["Sources/App"],
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.read(SwiftFile.self)
        
        // Then
        #expect(sut.subjects.map(\.path) == ["Package.swift", "Sources/App/Page.swift"])
        #expect(sut.subjects.map(\.root) == [nil, "Sources/App"])
        #expect(sut.failures == [
            ReadFailure(place: .path("Sources/App/Bytes.swift"), reason: "it is not UTF-8"),
            ReadFailure(place: .path("Sources/App/Broken.swift"), reason: "it has a syntax error")
        ])
    }
    
    @Test("A file is of the tests by what it or another of its source root imports, or by the folder `Tests`")
    func tellsTests() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page.swift": "import Foundation",
            "Sources/AppTesting/Sample.swift": "import Testing",
            "Sources/AppTesting/Page.swift": "struct Page {}",
            "Check/Page/PageCase.swift": "@testable import App\nimport XCTest",
            "Check/Page/Page.swift": "struct Page {}",
            "Tests/AppTestSupport/Folder.swift": "struct Folder {}",
            "loose/PageTests.swift": "import Testing",
            "loose/Page.swift": "struct Page {}"
        ]
        let repository = Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            sourceRoots: ["Sources/App", "Sources/AppTesting", "Check/Page", "Tests/AppTestSupport"],
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftFile.self)
        
        // Then
        #expect(sut.filter { !$0.isTest }.map(\.path).sorted() == ["Sources/App/Page.swift", "loose/Page.swift"])
    }
    
    @Test("A node is found by its line and its bytes, comments and space aside")
    func locatesNodes() throws {
        // Given
        let sut = SwiftFile(path: "a.swift", root: .root, units: [], text: "// 한글\n\nlet size = 1 // one\n")
        
        // When
        let statement = try #require(sut.tree.statements.first)
        
        // Then
        #expect(sut.line(of: statement) == 3)
        #expect(sut.location(of: statement) == Location("a.swift", line: 3))
        #expect(Array(sut.text.utf8)[sut.range(of: statement)] == Array("let size = 1".utf8)[...])
    }
    
    @Test("The mark at the start of a text moves nothing: a place in the tree is one in the bytes")
    func countsByteOrderMark() throws {
        // Given
        let file = File(path: "a.swift", bytes: Data([0xEF, 0xBB, 0xBF]) + Data("let size = 1\r\nlet width = 2".utf8))
        let sut = SwiftFile(path: file.path, root: nil, units: [], text: try #require(file.text))
        
        // When
        let statement = try #require(sut.tree.statements.last)
        
        // Then
        #expect(!sut.tree.hasError)
        #expect(sut.line(of: statement) == 2)
        #expect(file.bytes[sut.range(of: statement)] == Data("let width = 2".utf8))
    }
    
    @Test("A line begins with the spaces and tabs before its text, and a node starts it where it is the first there")
    func readsIndentation() throws {
        // Given
        let sut = SwiftFile(path: "a.swift", root: nil, units: [], text: "// 한글\n \tload(한글,\n    ) // one\n\nopen()")
        
        // When
        let call = try #require(sut.tree.statements.first)
        let brackets = try #require(sut.bracketPairs.first)
        
        // Then
        #expect(sut.text(in: sut.indentationRange(ofLine: 2)) == " \t")
        #expect(sut.indentationRange(ofLine: 4).isEmpty)
        #expect(sut.startsLine(call))
        #expect(!sut.startsLine(brackets.opening))
        #expect(sut.startsLine(brackets.closing))
        #expect(sut.line(of: call) == 2)
        #expect(sut.lastLine(of: call) == 3)
        #expect(sut.text(in: sut.range(of: call)) == "load(한글,\n    )")
    }
    
    @Test("Brackets are paired from the inside out, those of a string literal left out")
    func pairsBrackets() {
        // Given
        let text = "let sizes: Set<Int> = f([1 < 2], \"\\(g(1))\") { }"
        let sut = SwiftFile(path: "a.swift", root: nil, units: [], text: text)
        
        // When
        let pairs = sut.bracketPairs
        let texts = pairs.map { pair in
            sut.text(in: sut.range(of: pair.opening).lowerBound ..< sut.range(of: pair.closing).upperBound)
        }
        
        // Then
        #expect(texts == ["<Int>", "[1 < 2]", "([1 < 2], \"\\(g(1))\")", "{ }"])
        #expect(pairs[0].contains(15))
        #expect(!pairs[0].contains(20))
    }
    
    @Test("The end of its lines is that of the first", arguments: [
        ("let size = 1", "\n"),
        ("\r\nlet size = 1", "\r\n"),
        ("\nlet size = 1", "\n"),
        ("let size = 1\r\n", "\r\n"),
        ("let size = 1\n\r\n", "\n")
    ])
    func tellsLineEnding(text: String, ending: String) {
        // Given
        let sut = SwiftFile(path: "a.swift", root: nil, units: [], text: text)
        
        // When
        let found = sut.lineEnding
        
        // Then
        #expect(found == ending)
    }
    
    @Test("A line is read without its end, whichever it has, and the one after the last starts where the text ends")
    func readsLines() {
        // Given
        let sut = SwiftFile(path: "a.swift", root: nil, units: [], text: "// 한글\r\n\nlet size = 1")
        
        // When
        let lines = (1 ... 4).map(sut.text(ofLine:))
        
        // Then
        #expect(lines == ["// 한글", "", "let size = 1", ""])
        #expect((1 ... 4).map(sut.offset(ofLine:)) == [0, 11, 12, 24])
    }
    
    // MARK: - Public
    // MARK: - Private
}
