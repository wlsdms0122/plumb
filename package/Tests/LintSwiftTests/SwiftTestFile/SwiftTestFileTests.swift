//
//  SwiftTestFileTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
@testable import LintSwift
import SwiftSyntax
import Testing

@Suite("SwiftTestFile")
struct SwiftTestFileTests {
    // MARK: - Property
    private static let suite = """
        import Testing

        struct PageTests {
            @Test("A page opens")
            func opens() { _ = Reader() }
        }
        """
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The files of the tests are those `SwiftFile` tells, and each knows whether a test is beside it")
    func readsTargets() {
        // Given
        let repository = Repository(
            ContentSet([WorkingTree(files: [
                File(path: "Check/App/Page/PageTests.swift", text: Self.suite),
                File(path: "Check/App/Support/Reader.swift", text: "struct Reader {}"),
                File(path: "Tests/Kit/Reader.swift", text: "struct Reader {}"),
                File(path: "Tests/Old/OldTests.swift", text: "class OldTests: Base { func testOpens() {} }"),
                File(
                    path: "Tests/Old/Support/Base.swift",
                    text: "import XCTest\nclass Base: XCTestCase {}\nfunc page() {}"
                ),
                File(path: "loose/PageTests.swift", text: Self.suite),
                File(path: "loose/Reader.swift", text: "struct Reader {}")
            ])]),
            sourceRoots: ["Check/App", "Tests/Kit", "Tests/Old"],
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftTestFile.self)
        
        // Then
        #expect(sut.map(\.file.path) == [
            "Check/App/Page/PageTests.swift",
            "Check/App/Support/Reader.swift",
            "Tests/Kit/Reader.swift",
            "Tests/Old/OldTests.swift",
            "Tests/Old/Support/Base.swift",
            "loose/PageTests.swift"
        ])
        #expect(sut.map(\.hasTests) == [true, false, false, true, true, true])
        #expect(sut.map(\.isBesideTests) == [true, true, false, true, true, true])
        #expect(sut.map(\.helpers.count) == [0, 1, 1, 0, 1, 0])
        #expect(sut.map(\.users) == [
            [], ["Check/App/Page/PageTests.swift"], [], [], ["Tests/Old/OldTests.swift"], []
        ])
    }
    
    @Test("The helpers of a file are what is at its top beside imports, tests and suites, `#if` or not")
    func readsHelpers() {
        // Given
        let text = """
            @Test("A page is one")
            func isOne() {}

            \(Self.suite)

            #if DEBUG
            struct Reader {
                struct Line {}
            }
            #endif

            func page() {}
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "PageTests.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftTestFile.self)
        
        // Then
        #expect(sut.flatMap(\.helpers).map(\.kind) == [.structDecl, .functionDecl])
    }
    
    // MARK: - Public
    // MARK: - Private
}
