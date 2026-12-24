//
//  SwiftCommentTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import Testing

@Suite("SwiftComment")
struct SwiftCommentTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A comment knows what it stands above", arguments: [
        ("// a\nstruct A {}", "structDecl"),
        ("// a\n@MainActor\npublic final class A {}", "classDecl"),
        ("// a\n\nstruct A {}", "unsettled"),
        ("@MainActor\n// a\nstruct A {}", "unsettled"),
        ("// a\nextension A {}", "unsettled"),
        ("// a\n#if DEBUG\nstruct A {}\n#endif", "unsettled"),
        ("#if DEBUG\n// a\nstruct A {}\n#endif", "structDecl"),
        ("enum A {\n    // a\n    case b, c\n}", "enumCaseDecl"),
        ("enum A {\n    case b,\n    // a\n    c\n}", "unsettled"),
        ("func a(\n    // a\n    b: Int\n) {}", "unsettled"),
        ("var a: Int {\n    // a\n    get { 1 }\n}", "unsettled"),
        ("func a() {\n    // a\n    let b = 1\n}", "local variableDecl"),
        ("let a = {\n    // a\n    func b() {}\n}", "local functionDecl"),
        ("func a() {\n    // a\n    b()\n}", "elsewhere"),
        ("struct A {\n    let b = 1\n    // a\n}", "elsewhere"),
        ("let b = 1 // a\nlet c = 1", "elsewhere"),
        ("// a\nimport A", "elsewhere"),
        ("let b = [\n    // a\n    1\n]", "elsewhere"),
        ("switch b {\n// a\ncase 1: break\n}", "elsewhere"),
        ("let b = 1\n// a", "elsewhere"),
        ("/** a */\nstruct A {}", "structDecl"),
        ("/** a */ struct A {}", "unsettled"),
        ("func a(/** a */ b: Int) {}", "unsettled"),
        ("let b = c(/** a */ 1)", "elsewhere"),
        ("let b = 1 /** a */\nlet c = 1", "elsewhere")
    ])
    func findsPlacement(text: String, placement: String) throws {
        // Given
        let repository = repository(["A.swift": text])
        
        // When
        let sut = try #require(repository.subjects(SwiftComment.self).first)
        
        // Then
        #expect(description(sut.placement) == placement)
    }
    
    @Test("Comments above one another stand above what is under them all, and share its documentation")
    func sharesPlacement() {
        // Given
        let text = "// a\n\n// b\n/// c\n// MARK: d\nstruct A {} // e"
        
        // When
        let sut = repository(["A.swift": text]).subjects(SwiftComment.self)
        
        // Then
        #expect(sut.map(\.comment.line) == [1, 3, 4, 5, 6])
        #expect(sut.map { description($0.placement) } == [
            "unsettled", "structDecl", "structDecl", "structDecl", "elsewhere"
        ])
        #expect(sut.map(\.isDocumented) == [false, true, true, true, false])
    }
    
    @Test("A comment behind another on its line stands above what is under them")
    func findsPlacementBehindComment() {
        // Given
        let text = "/* a */ /** b */\nstruct A {}"
        
        // When
        let sut = repository(["A.swift": text]).subjects(SwiftComment.self)
        
        // Then
        #expect(sut.map { description($0.placement) } == ["unsettled", "structDecl"])
    }
    
    @Test("Each marker is where it starts in the bytes of the file")
    func findsStarts() throws {
        // Given
        let text = "let a = \"가\"\nstruct A {\n    // b\n    // c\n    let d = 1\n}"
        
        // When
        let sut = try #require(repository(["A.swift": text]).subjects(SwiftComment.self).first)
        
        // Then
        let bytes = Array(text.utf8)
        #expect(sut.starts.count == 2)
        #expect(sut.starts.map { String(decoding: bytes[$0 ..< $0 + 4], as: UTF8.self) } == ["// b", "// c"])
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository(_ files: [Path: String]) -> Repository {
        Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            languages: [SwiftLanguage()]
        )
    }
    
    private func description(_ placement: SwiftComment.Placement) -> String {
        switch placement {
        case let .declaration(declaration, isLocal): "\(isLocal ? "local " : "")\(declaration.kind)"
        case .unsettled: "unsettled"
        case .elsewhere: "elsewhere"
        }
    }
}
