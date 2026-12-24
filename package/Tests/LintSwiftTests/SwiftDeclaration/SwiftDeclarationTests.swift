//
//  SwiftDeclarationTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
@testable import LintSwift

@Suite("SwiftDeclaration")
struct SwiftDeclarationTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A type has its extensions from every file, and stands at the innermost folder that holds them")
    func gathersExtensions() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page/Page.swift": "struct Page { struct Leaf {} }",
            "Sources/App/Page/Model/Extension/Page+Text.swift": "extension Page {}",
            "Sources/App/Print/Leaf+Print.swift": "extension Page.Leaf {}",
            "Sources/App/Sheet/Sheet.swift": "struct Sheet {}\nextension Sheet {}"
        ]
        
        // When
        let sut = declarations(in: files)
        
        // Then
        #expect(sut["Page"]?.extensions.map(\.file.path) == ["Sources/App/Page/Model/Extension/Page+Text.swift"])
        #expect(sut["Page"]?.place == .path("Sources/App/Page"))
        #expect(sut["Page.Leaf"]?.extensions.map(\.file.path) == ["Sources/App/Print/Leaf+Print.swift"])
        #expect(sut["Page.Leaf"]?.place == .path("Sources/App"))
        #expect(sut["Sheet"]?.place == .path("Sources/App/Sheet/Sheet.swift"))
    }
    
    @Test("A name is that of a type in its own source root first, and then of the one that an import brings in")
    func resolvesByRoot() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page/Page.swift": "struct Page {}",
            "Sources/App/Leaf/Leaf.swift": "struct Leaf {}",
            "Sources/Server/Page/Page.swift": "struct Page {}\nextension Page {}\nextension App.Page: Codable {}",
            "Sources/Server/Page/Leaf+Text.swift": "import App\nextension Leaf {}\nextension String {}",
            "Sources/Server/Page/Leaf+Print.swift": "extension Leaf {}"
        ]
        
        // When
        let sut = repository(files).subjects(SwiftDeclaration.self)
        
        // Then
        let pages = sut.filter { $0.name == "Page" }
        #expect(pages.map(\.type?.file.root) == ["Sources/App", "Sources/Server"])
        #expect(pages.map { $0.extensions.map(\.location.line) } == [[3], [2]])
        #expect(sut.first { $0.name == "Leaf" }?.extensions.map(\.file.path) == ["Sources/Server/Page/Leaf+Text.swift"])
        #expect(sut.first { $0.name == "String" }.map { $0.type == nil } == true)
    }
    
    @Test("An extension of a type that is declared twice is in none")
    func leavesUnsettledOut() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page/Page.swift": "#if DEBUG\nstruct Page {}\n#else\nstruct Page {}\n#endif",
            "Sources/App/Page/Page+Text.swift": "extension Page {}"
        ]
        
        // When
        let sut = repository(files).subjects(SwiftDeclaration.self)
        
        // Then
        #expect(sut.map(\.name) == ["Page"])
        #expect(sut.flatMap(\.extensions).isEmpty)
    }
    
    @Test("A type that another file keeps private has no extension from elsewhere, and keeps those beside it")
    func keepsPrivateApart() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page/Page.swift": "private struct Leaf {}\nextension Leaf: Codable {}",
            "Sources/App/Side/Side.swift": "private struct Leaf {}",
            "Sources/App/Side/Leaf+Text.swift": "extension Leaf {}"
        ]
        
        // When
        let sut = repository(files).subjects(SwiftDeclaration.self)
        
        // Then
        #expect(sut.map { $0.extensions.map(\.file.path) } == [
            ["Sources/App/Page/Page.swift"], [], ["Sources/App/Side/Leaf+Text.swift"]
        ])
        #expect(sut.map { $0.type == nil } == [false, false, true])
    }
    
    @Test("A protocol has the extensions that conform to it, and an extension the types of the repository it names")
    func gathersConformances() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page/Page.swift": "struct Page {}",
            "Sources/App/Draw/Drawable.swift": "protocol Drawable {}",
            "Sources/App/Draw/Page+Drawable.swift": "extension Page: Drawable { var size: Int { 1 } }",
            "Sources/App/Draw/Array+Page.swift": "extension [Page] {}"
        ]
        
        // When
        let sut = declarations(in: files)
        
        // Then
        #expect(sut["Drawable"]?.conformances.map(\.typeName) == ["Page"])
        #expect(sut["Page"]?.namedTypes.keys.sorted() == ["Drawable", "Page"])
        #expect(sut["Array"]?.namedTypes.keys.sorted() == ["Page"])
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository(_ files: [Path: String]) -> Repository {
        let files = files.sorted { $0.key < $1.key }.map { File(path: $0.key, text: $0.value) }
        
        return Repository(
            ContentSet([WorkingTree(files: files)]),
            sourceRoots: ["Sources/App", "Sources/Server"],
            languages: [SwiftLanguage()]
        )
    }
    
    private func declarations(in files: [Path: String]) -> [String: SwiftDeclaration] {
        Dictionary(uniqueKeysWithValues: repository(files).subjects(SwiftDeclaration.self).map { ($0.name, $0) })
    }
}
