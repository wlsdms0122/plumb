//
//  SwiftInterfaceTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
@testable import LintSwift
import Testing

@Suite("SwiftInterface")
struct SwiftInterfaceTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A public type uses the public types that it and its extensions name in public")
    func readsUses() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page.swift": """
                public struct Page: Shape {
                    public enum State { case open(Leaf) }
                    public let width = Width()
                    let secret: Secret
                    public var body: Int { Hidden().value }
                    public func turn() { _ = Hidden() }
                }
                """,
            "Sources/App/Page+Edge.swift": "public extension Page { var edge: Edge { Edge() } }",
            "Sources/App/Shape.swift": "public protocol Shape { var name: Name { get } }",
            "Sources/App/Rest.swift": """
                public struct Leaf {}
                public struct Width {}
                public struct Secret {}
                public struct Hidden {}
                public struct Edge {}
                public struct Name {}
                struct Own {}
                """,
            "Sources/Tool/Tool.swift": "public struct Tool { public let page: Page }"
        ]
        
        // When
        let sut = repository(files).subjects(SwiftInterface.self)
        
        // Then
        let uses = Dictionary(uniqueKeysWithValues: sut.flatMap(\.types).map { ($0.name, $0.uses) })
        #expect(sut.map(\.root) == ["Sources/App", "Sources/Tool"])
        #expect(uses["Page"] == ["Shape", "Leaf", "Width", "Edge"])
        #expect(uses["Shape"] == ["Name"])
        #expect(uses["Own"] == nil)
        #expect(uses["Tool"] == [])
    }
    
    @Test("An error is one by what it inherits, however far, or by its name")
    func tellsErrors() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Failure.swift": "public protocol Failure: LocalizedError {}",
            "Sources/App/Refusal.swift": "public struct Refusal {}",
            "Sources/App/Refusal+Failure.swift": "extension Refusal: Failure {}",
            "Sources/App/PageError.swift": "public struct PageError {}",
            "Sources/App/Page.swift": "public struct Page {}"
        ]
        
        // When
        let sut = repository(files).subjects(SwiftInterface.self)
        
        // Then
        #expect(sut.flatMap(\.types).filter(\.isError).map(\.name) == ["Failure", "PageError", "Refusal"])
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository(_ files: [Path: String]) -> Repository {
        Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            sourceRoots: ["Sources/App", "Sources/Tool"],
            languages: [SwiftLanguage()]
        )
    }
}
