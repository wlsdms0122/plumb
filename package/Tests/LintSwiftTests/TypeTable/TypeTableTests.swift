//
//  TypeTableTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
@testable import LintSwift
import SwiftSyntax
import Testing

@Suite("TypeTable")
struct TypeTableTests {
    /// A name written as the type of `use`, and the declaration it means.
    struct Meaning: Sendable {
        let files: [Path: String]
        let text: String
        let declaration: String
        
        init(_ files: [Path: String], _ text: String, _ declaration: String) {
            self.files = files
            self.text = text
            self.declaration = declaration
        }
    }
    
    // MARK: - Property
    private static let meanings: [Meaning] = [
        // In the file, whatever another declares, and one that another keeps private is none.
        Meaning(
            ["Sources/App/B.swift": "struct Page {}"],
            "private struct Page {}\nlet use: Page",
            "Sources/App/Use.swift:Page"
        ),
        Meaning(["Sources/App/B.swift": "private struct Page {}"], "let use: Page", "outside"),
        Meaning(
            ["Sources/App/B.swift": "private struct Page {}", "Sources/App/C.swift": "struct Page {}"],
            "let use: Page",
            "Sources/App/C.swift:Page"
        ),
        // Among the members of the types around it, before what the file has outside of them.
        Meaning(
            ["Sources/App/B.swift": "struct Book { enum Side {} }"],
            "enum Side {}\nextension Book { var use: Side { .one } }",
            "Sources/App/B.swift:Book.Side"
        ),
        Meaning(
            ["Sources/App/B.swift": "class Base { enum Side {} }"],
            "enum Side {}\nclass Leaf: Base { var use: Side? }",
            "Sources/App/B.swift:Base.Side"
        ),
        Meaning(
            ["Sources/App/B.swift": "class Base { enum Side {} }"],
            "struct Book {\n    enum Side {}\n    class Leaf: Base { var use: Side? }\n}",
            "Sources/App/B.swift:Base.Side"
        ),
        Meaning(
            ["Sources/App/B.swift": "struct Book { struct Leaf {}\n enum Side {} }"],
            "enum Side {}\nextension Book.Leaf { var use: Side { .one } }",
            "Sources/App/Use.swift:Side"
        ),
        // A function's own comes before them, and so does a parameter of the type.
        Meaning(
            ["Sources/App/B.swift": "class Base { enum Side {} }"],
            "class Leaf: Base { func open() { enum Side {}; let use: Side } }",
            "Sources/App/Use.swift:Side"
        ),
        Meaning(
            ["Sources/App/B.swift": "class Base { enum Side {} }"],
            "class Leaf<Side>: Base { let use: Side }",
            "outside"
        ),
        Meaning([:], "struct Box<Side> {\n    enum Side {}\n    let use: Side\n}", "outside"),
        // Those that a protocol gives a type come after all else, and those it gives itself do not.
        Meaning(
            ["Sources/App/B.swift": "protocol Base { typealias Side = Page }\nstruct Page {}"],
            "enum Side {}\nstruct Leaf: Base { var use: Side? }",
            "Sources/App/Use.swift:Side"
        ),
        Meaning(
            [
                "Sources/App/B.swift": "protocol Base { typealias Side = Page }\nstruct Page {}\nclass Middle: Base {}",
                "Sources/App/C.swift": "enum Side {}"
            ],
            "class Leaf: Middle { var use: Side? }",
            "Sources/App/C.swift:Side"
        ),
        Meaning(
            ["Sources/App/B.swift": "protocol Base { typealias Side = Page }\nstruct Page {}"],
            "struct Book {\n    enum Side {}\n    struct Leaf: Base { var use: Side? }\n}",
            "Sources/App/Use.swift:Book.Side"
        ),
        Meaning(
            ["Sources/App/B.swift": "protocol Base { typealias Side = Page }\nstruct Page {}"],
            "struct Leaf: Base { var use: Side? }",
            "Sources/App/B.swift:Page"
        ),
        Meaning(
            ["Sources/App/B.swift": "protocol Base { typealias Side = Page }\nstruct Page {}"],
            "enum Side {}\nstruct Leaf: Base { var use: Leaf.Side? }",
            "Sources/App/B.swift:Page"
        ),
        Meaning(
            ["Sources/App/B.swift": "protocol Base { typealias Side = Page }\nstruct Page {}"],
            "enum Side {}\nprotocol Leaf: Base {}\nextension Leaf { var use: Side? { nil } }",
            "Sources/App/B.swift:Page"
        ),
        Meaning(
            ["Sources/App/B.swift": "struct Book { enum Side {} }", "Sources/App/C.swift": "enum Side {}"],
            "extension Book { var use: Side { .one } }",
            "Sources/App/B.swift:Book.Side"
        ),
        Meaning(
            ["Sources/App/B.swift": "class Base { enum Side {} }", "Sources/App/C.swift": "enum Side {}"],
            "class Leaf: Base { var use: Side? }",
            "Sources/App/B.swift:Base.Side"
        ),
        Meaning(
            ["Sources/App/B.swift": "protocol Base {}", "Sources/App/C.swift": "extension Base { enum Side {} }"],
            "struct Leaf: Base { var use: Side? }",
            "Sources/App/C.swift:Base.Side"
        ),
        Meaning(
            [
                "Sources/Tool/B.swift": "public struct Book { public enum Side {} }",
                "Sources/App/C.swift": "enum Side {}"
            ],
            "import Tool\nstruct Book { var use: Side? }",
            "Sources/App/C.swift:Side"
        ),
        // By an import, and by nothing else.
        Meaning(["Sources/Tool/B.swift": "public struct Page {}"], "let use: Page", "outside"),
        Meaning(
            ["Sources/Tool/B.swift": "public struct Page {}"],
            "import Tool\nlet use: Page",
            "Sources/Tool/B.swift:Page"
        ),
        Meaning(
            ["Sources/Tool/B.swift": "public struct Page {}", "Sources/App/C.swift": "struct Page {}"],
            "import Tool\nlet use: Page",
            "Sources/App/C.swift:Page"
        ),
        // By more than one part.
        Meaning(
            [
                "Sources/App/B.swift": "struct Page { struct Leaf {} }",
                "Sources/App/C.swift": "extension Page.Leaf { enum Side {} }"
            ],
            "extension Page.Leaf { var use: Side? { nil } }",
            "Sources/App/C.swift:Page.Leaf.Side"
        ),
        Meaning(
            ["Sources/Tool/B.swift": "public struct Page {}", "Sources/App/C.swift": "struct Page {}"],
            "import Tool\nlet use: Tool.Page",
            "Sources/Tool/B.swift:Page"
        ),
        Meaning(
            ["Sources/Tool/B.swift": "public struct Tool { public struct Page {} }"],
            "import Tool\nlet use: Tool.Page",
            "Sources/Tool/B.swift:Tool.Page"
        ),
        Meaning(
            ["Sources/Tool/B.swift": "public struct Page {}", "test/Sources/Tool/B.swift": "public struct Page {}"],
            "import Tool\nlet use: Tool.Page",
            "unsettled"
        ),
        Meaning(
            ["Sources/App/B.swift": "extension Array { struct Page {} }"],
            "let use: Array.Page",
            "Sources/App/B.swift:Array.Page"
        ),
        // By an alias, and by a parameter, which stands for none that is known.
        Meaning(
            ["Sources/App/B.swift": "typealias Origin = Page", "Sources/App/C.swift": "struct Page {}"],
            "let use: Origin",
            "Sources/App/C.swift:Page"
        ),
        Meaning(["Sources/App/B.swift": "struct Page {}"], "struct Box<Page> { let use: Page }", "outside"),
        // Declared twice.
        Meaning(
            ["Sources/App/B.swift": "#if DEBUG\nstruct Page {}\n#else\nstruct Page {}\n#endif"],
            "let use: Page",
            "unsettled"
        )
    ]
    
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test(
        "A name means what the nearest place declares: the types around it, the file, the source root, an import",
        arguments: meanings
    )
    func settlesNames(meaning: Meaning) throws {
        // Given
        let repository = repository(meaning.files.merging(["Sources/App/Use.swift": meaning.text]) { $1 })
        let sut = TypeTable.shared(by: repository)
        let file = try #require(repository.subjects(SwiftFile.self).first { $0.path == "Sources/App/Use.swift" })
        let bindings = file.nodes(PatternBindingSyntax.self)
        let binding = try #require(bindings.first { $0.pattern.trimmedDescription == "use" })
        let type = try #require(binding.typeAnnotation?.type)
        let name = try #require(type.as(OptionalTypeSyntax.self)?.wrappedType.name ?? type.name)
        
        // When
        let resolution = sut.type(named: name, at: type, in: file)
        
        // Then
        #expect(description(resolution) == meaning.declaration)
    }
    
    @Test("Types that inherit from each other in a circle end the search", arguments: [
        "class Page: Leaf {}\nclass Leaf: Page {}",
        "extension Page: Page.Leaf {}\nstruct Page { struct Leaf: Side {} }",
        "typealias Page = Leaf\ntypealias Leaf = Page"
    ])
    func endsInCircles(text: String) throws {
        // Given
        let repository = repository([
            "Sources/App/A.swift": text, "Sources/App/B.swift": "extension Page { var use: Unknown? { nil } }"
        ])
        let sut = TypeTable.shared(by: repository)
        let file = try #require(repository.subjects(SwiftFile.self).first { $0.path == "Sources/App/B.swift" })
        let node = try #require(file.nodes(OptionalTypeSyntax.self).first)
        
        // When
        let resolutions = ["Unknown", "Page", "Leaf", "Side"].map { sut.type(named: $0, at: node, in: file) }
        
        // Then
        #expect(resolutions.first?.isOutside == true)
        #expect(repository.subjects(SwiftType.self).allSatisfy { !$0.ancestors.contains("Unknown") })
    }
    
    @Test("What a type says it inherits from is told without its own members")
    func looksOutsideForAncestors() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Side.swift": "protocol Side: Sendable {}",
            "Sources/App/Book.swift": "struct Book: Side { protocol Side {} }"
        ]
        
        // When
        let sut = repository(files).subjects(SwiftType.self)
        
        // Then
        #expect(sut.first { $0.name == "Book" }?.ancestors == ["Side", "Sendable"])
    }
    
    @Test("What a type inherits from is followed through its extensions and other types")
    func followsAncestry() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Refusal.swift": "enum Refusal {}",
            "Sources/App/Refusal+Failure.swift": "extension Refusal: Failure {}",
            "Sources/App/Failure.swift": "protocol Failure: LocalizedError, Sendable {}",
            "Sources/App/Page.swift": "struct Page: Failure2 { struct Leaf {} }",
            "Sources/App/Leaf+Side.swift": "extension Page.Leaf { struct Side {} }",
            "Sources/App/A.swift": "extension Page.Leaf.Side: Failure {}"
        ]
        
        // When
        let sut = repository(files).subjects(SwiftType.self)
        
        // Then
        let types = Dictionary(uniqueKeysWithValues: sut.map { ($0.name, $0) })
        #expect(types["Refusal"]?.ancestors == ["Failure", "LocalizedError", "Sendable"])
        #expect(types["Refusal"]?.outsideAncestors == ["LocalizedError", "Sendable"])
        #expect(types.values.filter(\.isError).map(\.name).sorted() == ["Failure", "Refusal", "Side"])
        #expect(types["Page"]?.outsideAncestors == ["Failure2"])
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository(_ files: [Path: String]) -> Repository {
        Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            sourceRoots: ["Sources/App", "Sources/Tool", "test/Sources/Tool"],
            languages: [SwiftLanguage()]
        )
    }
    
    private func description(_ resolution: TypeResolution) -> String {
        switch resolution {
        case let .declared(type): "\(type.file.path):\(type.fullName ?? type.name)"
        case .unsettled: "unsettled"
        case .outside: "outside"
        }
    }
}
