//
//  SwiftOutlineTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
@testable import LintSwift
import Testing

@Suite("SwiftOutline")
struct SwiftOutlineTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Types are at the top or inside of one there, and one that a function declares is in neither")
    func partsTypes() throws {
        // Given
        let text = """
            struct Page {
                enum State {}

                func open() {
                    struct Local {}
                }
            }

            #if DEBUG
            private class Probe {}
            #endif

            extension Page.State {
                struct Leaf {}
            }
            """
        
        // When
        let sut = try outline(of: text)
        
        // Then
        #expect(sut.types.map(\.name) == ["Page", "Probe"])
        #expect(sut.types.map(\.isPrivate) == [false, true])
        #expect(sut.nestedTypes.map(\.fullName) == ["Page.State", "Page.State.Leaf"])
    }
    
    @Test("An extension goes by the name of its type, however that is written")
    func namesExtensions() throws {
        // Given
        let text = """
            extension Page.Leaf: Codable, Lint.Rule {}
            extension [Page] {}
            extension [String: Page] {}
            extension Page? {}
            extension Stack<Page>: @unchecked Sendable {}
            extension Page: Equatable & Hashable {}
            """
        
        // When
        let sut = try outline(of: text)
        
        // Then
        #expect(sut.extensions.map(\.typeName) == ["Page.Leaf", "Array", "Dictionary", "Optional", "Stack", "Page"])
        #expect(sut.extensions.map(\.protocols) == [
            ["Codable", "Lint.Rule"], [], [], [], ["Sendable"], ["Equatable", "Hashable"]
        ])
        #expect(sut.extensions.map(\.location.line) == [1, 2, 3, 4, 5, 6])
    }
    
    @Test("An extension is conditional under a `where`, an `#if` and an `@available`")
    func tellsConditions() throws {
        // Given
        let text = """
            extension Page {}
            extension Stack where Element: Equatable {}
            #if DEBUG
            extension Page {}
            #endif
            @available(macOS 26, *)
            extension Page {}
            @MainActor
            extension Page {}
            """
        
        // When
        let sut = try outline(of: text)
        
        // Then
        #expect(sut.extensions.map(\.isConditional) == [false, true, true, true, false])
    }
    
    @Test("The names of types that an extension writes are those it does not declare")
    func collectsTypeNames() throws {
        // Given
        let text = """
            extension Stack where Element == Page {
                struct Leaf<Value> { let value: Value }

                @discardableResult @objc @Logged
                func leaf(at size: Size.Width) -> Leaf<Int> { Reader(page: .first).leaf(Page.Kind.self) }
            }
            extension Page.Leaf {}
            extension Stack<[Page]> {}
            extension [String: Page?] {}
            """
        
        // When
        let sut = try outline(of: text)
        
        // Then
        #expect(sut.extensions.first?.typeNames == [
            "Stack", "Element", "Page", "Size", "Int", "Reader", "Logged"
        ])
        #expect(sut.extensions.map(\.constraintNames) == [["Page"], [], ["Page"], ["String", "Page"]])
    }
    
    @Test(
        "A script has something to carry out at its top",
        arguments: [("struct Page {}", false), ("let page = 1", false), ("print(1)", true), ("if true {}", true)]
    )
    func tellsScript(text: String, isScript: Bool) throws {
        // Given
        // When
        let sut = try outline(of: text)
        
        // Then
        #expect(sut.isScript == isScript)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func outline(of text: String) throws -> SwiftOutline {
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        return try #require(repository.subjects(SwiftOutline.self).first)
    }
}
