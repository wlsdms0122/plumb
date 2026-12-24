//
//  SwiftFolderTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
@testable import LintSwift

@Suite("SwiftFolder")
struct SwiftFolderTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A folder has the types of the Swift files right below it, and one without any is none")
    func readsTypesRightBelow() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page/Page.swift": "struct Page { enum State {} }",
            "Sources/App/Page/Page+Text.swift": "extension Page {}",
            "Sources/App/Page/Model/Width.swift": "struct Width {}",
            "Sources/App/Page/Model/Height.swift": "struct Height {}",
            "document/guide.md": "# Guide"
        ]
        let repository = Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            sourceRoots: ["Sources/App"],
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftFolder.self)
        
        // Then
        #expect(sut.map(\.folder.path) == ["Sources/App/Page", "Sources/App/Page/Model"])
        #expect(sut.map { $0.types.map(\.name) } == [["Page", "State"], ["Height", "Width"]])
    }
    
    @Test("What is unread of a file is unread of the folders, which have the rest")
    func keepsRest() {
        // Given
        let repository = Repository(
            ContentSet([WorkingTree(files: [
                File(path: "Page/Broken.swift", text: "struct {"),
                File(path: "Page/Page.swift", text: "struct Page {}")
            ])]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.read(SwiftFolder.self)
        
        // Then
        #expect(sut.subjects.map { $0.types.map(\.name) } == [["Page"]])
        #expect(sut.failures.map(\.place) == [.path("Page/Broken.swift")])
    }
    
    // MARK: - Public
    // MARK: - Private
}
