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
    
    @Test("A node is found by its line and its bytes, comments and space aside")
    func locatesNodes() throws {
        // Given
        let sut = SwiftFile(path: "a.swift", root: .root, text: "// 한글\n\nlet size = 1 // one\n")
        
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
        let sut = SwiftFile(path: file.path, root: nil, text: try #require(file.text))
        
        // When
        let statement = try #require(sut.tree.statements.last)
        
        // Then
        #expect(!sut.tree.hasError)
        #expect(sut.line(of: statement) == 2)
        #expect(file.bytes[sut.range(of: statement)] == Data("let width = 2".utf8))
    }
    
    // MARK: - Public
    // MARK: - Private
}
