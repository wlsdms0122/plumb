//
//  SwiftNameTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
@testable import LintSwift

@Suite("SwiftName")
struct SwiftNameTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A name knows the type it is a member of, and one at the top or in a body has none")
    func readsOwners() {
        // Given
        let repository = repository("""
            struct Page: Shape {
                enum State { case open(level: Int) }
                func turn(to place: Int) { let next = 1 }
            }
            extension Page.State: Error { static let all = 1 }
            let first = 1
            """)
        
        // When
        let sut = repository.subjects(SwiftName.self)
        
        // Then
        #expect(sut.map(\.text) == ["Page", "State", "open", "level", "turn", "to", "place", "next", "all", "first"])
        #expect(sut.map(\.owner?.name) == [
            nil, "Page", "State", "State", "Page", "Page", "Page", nil, "Page.State", nil
        ])
        #expect(sut.first?.inheritedTypes == ["Shape"])
        #expect(sut.first { $0.text == "all" }?.owner?.inheritedTypes == ["Error"])
    }
    
    @Test("What an override is called is the class's above, and what it calls its parameters is its own")
    func tellsInherited() {
        // Given
        let repository = repository("""
            class Leaf: Page {
                override var width: Int { 1 }
                override init(at a: Int, b: Int) { let c = 1 }
                override func turn<Item>(to d: Item) {}
                func open(e: Int) {}
            }
            """)
        
        // When
        let sut = repository.subjects(SwiftName.self)
        
        // Then
        #expect(sut.filter(\.isInherited).map(\.text) == ["width", "at", "b", "turn", "to"])
    }
    
    @Test("A key of what is coded and a case of an error are known by the type they are in")
    func tellsCases() {
        // Given
        let repository = repository("""
            enum CodingKeys: String, CodingKey { case first }
            enum Refusal: LocalizedError { case second }
            enum PageError { case third }
            enum Step { case fourth }
            enum Conflict { case fifth }
            extension Conflict: Refusing {}
            protocol Refusing: Error {}
            struct Page: Codable { let sixth: Int; static let one = 1; var two: Int { 2 } }
            struct Leaf { let seventh: Int }
            extension Leaf: Encodable { enum CodingKeys: CodingKey { case seventh } }
            """)
        
        // When
        let sut = repository.subjects(SwiftName.self)
        
        // Then
        #expect(sut.filter(\.isCodingKey).map(\.text) == ["first", "sixth", "seventh"])
        #expect(sut.filter(\.isCodingKey).map(\.kind) == [.case, .let, .case])
        #expect(sut.filter(\.hasCodingKey).map(\.text) == ["seventh"])
        #expect(sut.filter(\.isErrorCase).map(\.text) == ["second", "third", "fifth"])
    }
    
    @Test("A name is given in a setter, in a capture and before a value that a type takes too")
    func readsRareNames() {
        // Given
        let repository = repository("""
            struct Page<let count: Int, Item> {
                var width: Int { get { 1 } set(next) { load { [old = width, weak self] in } } }
            }
            """)
        
        // When
        let sut = repository.subjects(SwiftName.self)
        
        // Then
        #expect(sut.map { "\($0.kind.rawValue) \($0.text)" } == [
            "struct Page", "let count", "generic parameter Item", "var width", "parameter next", "let old"
        ])
    }
    
    @Test("A name is made of words", arguments: [
        ("maxURLLength", ["max", "url", "length"]),
        ("utf8Only", ["utf", "only"]),
        ("_page_size", ["page", "size"]),
        ("URL", ["url"]),
        ("pageIDs", ["page", "ids"]),
        ("pageIDsByURL", ["page", "ids", "by", "url"]),
        ("HTTPServer", ["http", "server"]),
        ("x", ["x"]),
        ("+", [])
    ])
    func splitsWords(name: String, words: [String]) {
        // Given
        let sut = NameSplitter()
        
        // When
        let result = sut.words(in: name)
        
        // Then
        #expect(result == words)
    }
    
    @Test("A word is a keyword where it is no name without backticks", arguments: [
        ("where", true), ("default", true), ("class", true), ("init", true), ("in", true),
        ("set", false), ("open", false), ("page", false), ("page 1", false), ("", false)
    ])
    func tellsKeywords(text: String, isKeyword: Bool) {
        // Given
        // When
        let sut = SwiftKeyword(text)
        
        // Then
        #expect((sut != nil) == isKeyword)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository(_ text: String) -> Repository {
        Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
    }
}
