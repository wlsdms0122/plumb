//
//  SwiftPackageTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
@testable import LintSwift

@Suite("SwiftPackage")
struct SwiftPackageTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("The targets of a package are the folders with Swift in its `Sources` and `Tests`")
    func readsTargets() {
        // Given
        let paths: [Path] = [
            "package/Package.swift",
            "package/Sources/App/Page/Page.swift",
            "package/Sources/CApp/page.c",
            "package/Sources/loose.swift",
            "package/Tests/AppTests/PageTests.swift",
            "Sources/Other/Other.swift",
            "tool/Package.swift"
        ]
        let repository = Repository(
            ContentSet([WorkingTree(files: paths.map { File(path: $0, text: "") })]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftPackage.self)
        
        // Then
        #expect(sut.map(\.folder) == ["package", "tool"])
        #expect(sut.map { $0.sources.map(\.folder) } == [["package/Sources/App"], []])
        #expect(sut.map { $0.tests.map(\.folder) } == [["package/Tests/AppTests"], []])
    }
    
    @Test("A target has the file its program starts in, by its name or by `@main`")
    func readsEntries() {
        // Given
        let files: [Path: String] = [
            "Package.swift": "",
            "Sources/App/App.swift": "struct App {}",
            "Sources/first/main.swift": "print(1)",
            "Sources/second/Second/Second.swift": "@main\nstruct Second {}",
            "Sources/second/Second/Third.swift": "struct Third {}"
        ]
        let repository = Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            languages: [SwiftLanguage()]
        )
        
        // When
        let sut = repository.subjects(SwiftPackage.self)
        
        // Then
        #expect(sut.flatMap(\.sources).map(\.entry) == [
            nil,
            "Sources/first/main.swift",
            "Sources/second/Second/Second.swift"
        ])
        #expect(sut.flatMap(\.sources).map(\.files.count) == [1, 1, 2])
    }
    
    // MARK: - Public
    // MARK: - Private
}
