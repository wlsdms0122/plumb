//
//  FolderTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Testing
import Lint
import LintTestSupport

@Suite("Folder")
struct FolderTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A folder holds files of every kind and knows which are sources")
    func tellsSourcesFromFiles() throws {
        // Given
        let repository = Repository(
            ContentSet([WorkingTree(files: [
                File(path: "README.md", text: ""),
                File(path: "Sources/App/Page/Page.toy", text: ""),
                File(path: "Sources/App/Page/image.png", bytes: Data([0xFF])),
                File(path: "Sources/App/Page/Resource/deep/data.bin", bytes: Data([0xFF]))
            ])]),
            sourceRoots: ["Sources/App"],
            languages: [ToyLanguage()]
        )
        
        // When
        let folders = repository.subjects(Folder.self)
        let sut = try #require(folders.first { $0.path == "Sources/App/Page" })
        
        // Then
        #expect(folders.map(\.path) == [
            .root, "Sources", "Sources/App", "Sources/App/Page", "Sources/App/Page/Resource",
            "Sources/App/Page/Resource/deep"
        ])
        #expect(folders.map(\.root) == [nil, nil] + Array(repeating: "Sources/App", count: 4))
        #expect(sut.files.map(\.name) == ["Page.toy", "image.png"])
        #expect(sut.sources.map(\.name) == ["Page.toy"])
        #expect(sut.folders.map(\.name) == ["Resource"])
        #expect(sut.sourceFolders.isEmpty)
        #expect(sut.parent?.path == "Sources/App")
        #expect(sut.parent?.parent?.parent?.path == .root)
        #expect(folders.first?.parent == nil)
    }
    
    // MARK: - Public
    // MARK: - Private
}
