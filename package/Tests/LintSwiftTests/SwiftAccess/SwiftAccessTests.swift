//
//  SwiftAccessTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
@testable import LintSwift
import Testing

@Suite("SwiftAccess")
struct SwiftAccessTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Each level that is written is one, with what is around it, and that of an import is none")
    func readsLevels() {
        // Given
        let text = """
            internal import Format
            public struct Page {
                public private(set) var width = 1
                #if DEBUG
                package func turn() { let open = 1 }
                #endif
            }
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "Sources/App/Page.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftAccess.self)
        
        // Then
        #expect(sut.map(\.level) == [.public, .public, .private, .package])
        #expect(sut.map(\.isSetter) == [false, false, true, false])
        #expect(sut.map(\.groupLevel) == [nil, .public, .public, .public])
        #expect(sut.map(\.location.line) == [2, 3, 3, 5])
        #expect(sut[1].levels.map(\.level) == [.public, .private])
    }
    
    // MARK: - Public
    // MARK: - Private
}
