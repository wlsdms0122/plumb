//
//  SwiftSuiteTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
@testable import LintSwift

@Suite("SwiftSuite")
struct SwiftSuiteTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A suite is a type with a test in it or in a type inside it, or with the attribute")
    func readsSuites() {
        // Given
        let text = """
            struct PageTests {
                struct Fixture {
                    func opens() {}
                }

                struct Turn {
                    #if DEBUG
                    @Test("A page turns")
                    func turns() {}
                    #endif
                }

                @Test("A page opens")
                func opens() {
                    struct Local {}
                }
            }

            @Suite(.serialized)
            enum SharedTests {}

            struct Page {}

            extension Leaf {
                @Test("A page closes")
                func closes() {}
            }
            """
        let repository = Repository(
            ContentSet([WorkingTree(files: [File(path: "PageTests.swift", text: text)])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftSuite.self)
        
        // Then
        #expect(sut.map(\.type.name) == ["PageTests", "Turn", "SharedTests"])
    }
    
    @Test("A test in an extension is of the type that the tests declare, and makes no suite of one of the program")
    func followsExtensions() {
        // Given
        let test = "{ @Test func turns() {} }"
        let files: [Path: String] = [
            "Sources/App/Page.swift": "struct Page {}",
            "Tests/AppTests/PageTests.swift": """
                import Testing
                struct PageTests {}
                struct LeafTests { struct Turn \(test) }
                """,
            "Tests/AppTests/PageTests+Turn.swift": "import App\nextension PageTests \(test)\nextension Page \(test)"
        ]
        let repository = Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            sourceRoots: ["Sources/App", "Tests/AppTests"],
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftSuite.self)
        
        // Then
        #expect(sut.map(\.type.name) == ["PageTests", "LeafTests", "Turn"])
    }
    
    // MARK: - Public
    // MARK: - Private
}
