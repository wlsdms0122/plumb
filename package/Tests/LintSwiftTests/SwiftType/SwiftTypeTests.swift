//
//  SwiftTypeTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
@testable import LintSwift

@Suite("SwiftType")
struct SwiftTypeTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A type has the marks among its own members, `#if` or not")
    func readsOwnMarks() {
        // Given
        let text = """
            struct Page {
                enum State {
                    // MARK: - Inner
                    case open
                }

                // MARK: - Property
                let text = \"""
                    // MARK: - Text
                    \"""

                #if DEBUG
                // MARK: Debug
                func dump() {
                    // MARK: - Body
                }
                #endif

                //MARK:-  Two words
            }

            extension Page {
                // MARK: - Extension
            }
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftType.self)
        
        // Then
        #expect(sut.map(\.name) == ["Page", "State"])
        #expect(sut.map(\.kind) == [.struct, .enum])
        #expect(sut.map(\.location.line) == [1, 2])
        #expect(sut.map(\.marks) == [
            [Mark(name: "Property", line: 7), Mark(name: "Debug", line: 13), Mark(name: "Two words", line: 19)],
            [Mark(name: "Inner", line: 3)]
        ])
    }
    
    @Test("A type and its declaration have one name, without the backticks around it")
    func namesTypeAsDeclaration() {
        // Given
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Type.swift", text: "enum `Type` {}")])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftType.self)
        
        // Then
        #expect(sut.map(\.name) == ["Type"])
        #expect(sut.map(\.name) == repository.subjects(SourceFile.self).flatMap(\.declarations).map(\.name))
    }
    
    @Test("A type knows whether it is inside another declaration, `#if` aside")
    func tellsNested() {
        // Given
        let text = """
            #if DEBUG
            struct Page {
                enum State {}
            }
            #endif

            extension Page {
                struct Leaf {}
            }

            func open() {
                struct Local {}
            }
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftType.self)
        
        // Then
        #expect(sut.filter(\.isTopLevel).map(\.name) == ["Page"])
        #expect(sut.filter { !$0.isTopLevel }.map(\.name) == ["State", "Leaf", "Local"])
    }
    
    @Test("What a type inherits is named without its module, its attributes and its arguments")
    func namesInherited() {
        // Given
        let text = "class Page: Base<Leaf>, Swift.Error, @unchecked Sendable, Codable & Hashable {}\nstruct Leaf {}"
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftType.self)
        
        // Then
        #expect(sut.map(\.inheritedTypes) == [["Base", "Error", "Sendable", "Codable", "Hashable"], []])
    }
    
    @Test("A member is a test by its attribute, or by its name where the type is one of XCTest")
    func tellsTests() {
        // Given
        let text = """
            class Base: XCTestCase {}
            final class PageTests: Base {
                func testOpens() {}
                func test_that_page_opens() {}
                func testPage(at place: Int) {}
                private func testing() {}
                static func testAll() {}
            }
            struct LeafTests {
                @Test func opens() {}
                func testOpens() {}
            }
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftType.self)
        
        // Then
        #expect(sut.map(\.isTestCase) == [true, true, false])
        #expect(sut.map { $0.ownMembers.map(\.isTest) } == [[], [true, true, false, false, false], [true, false]])
    }
    
    @Test("A type has the members of its own body, each with the mark above it, `#if` or not")
    func readsOwnMembers() {
        // Given
        let text = """
            final class Page {
                enum State { case open }
                // MARK: - Property
                @Published private(set) var title = "" {
                    didSet {}
                }
                static var isOpen: Bool { true }
                #if DEBUG
                // MARK: - Private
                private func dump() {
                    let text = ""
                }
                #endif
                deinit {}
            }
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftType.self)
        
        // Then
        #expect(sut[0].ownMembers.map(\.kind) == [
            .type, .storedProperty, .computedProperty, .function, .deinitializer
        ])
        #expect(sut[0].ownMembers.map(\.line) == [2, 4, 7, 10, 14])
        #expect(sut[0].ownMembers.map(\.lastLine) == [2, 6, 7, 12, 14])
        #expect(sut[0].ownMembers.map(\.mark?.name) == [nil, "Property", "Property", "Private", "Private"])
        #expect(sut[0].ownMembers.map(\.isConditional) == [false, false, false, true, false])
        #expect(sut[0].ownMembers[1].attributes.attribute(named: "Published") != nil)
        #expect(sut[0].ownMembers.map(\.modifiers.isPrivate) == [false, false, false, true, false])
        #expect(sut[0].ownMembers.map(\.modifiers.isStatic) == [false, false, true, false, false])
    }
    
    // MARK: - Public
    // MARK: - Private
}
