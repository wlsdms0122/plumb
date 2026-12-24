//
//  SwiftMemberUsageTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
@testable import LintSwift

@Suite("SwiftMemberUsage")
struct SwiftMemberUsageTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A name is inside where the type or an extension beside it writes it, and outside anywhere else")
    func placesNames() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page.swift": """
                struct Page {
                    var width: Int { height }
                    var height: Int { 1 }
                    var depth: Int { 1 }

                    struct Leaf {
                        var edge: Int { 1 }
                    }

                    var leaf: Int { Leaf().edge }
                }

                extension Page {
                    var area: Int { depth }
                }
                """,
            "Sources/App/Sheet.swift": "let sheet = page.width"
        ]
        
        // When
        let sut = members(in: files)
        
        // Then
        #expect(sut.filter(\.value.isNamedInside).keys.sorted() == ["depth", "height"])
        #expect(sut.filter(\.value.isNamedOutside).keys.sorted() == ["edge", "width"])
    }
    
    @Test("What a type inherits from outside is found through what it inherits from here")
    func followsAncestry() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page.swift": "struct Page: Equatable, Titled { var page: Int { 1 } }",
            "Sources/App/Sheet.swift": "struct Sheet { var sheet: Int { 1 } }\nextension Sheet: Viewed {}",
            "Sources/App/Ring.swift": "struct Ring: Shape { var ring: Int { 1 } }",
            "Sources/App/Titled.swift": "protocol Titled: Sendable {}",
            "Sources/App/Viewed.swift": "protocol Viewed: Titled, View {}",
            // It is of a unit that nothing imports.
            "Sources/Tool/Shape.swift": "public protocol Shape {}"
        ]
        
        // When
        let sut = members(in: files)
        
        // Then
        #expect(sut["page"]?.isPossibleRequirement == false)
        #expect(sut["sheet"]?.isPossibleRequirement == true)
        #expect(sut["ring"]?.isPossibleRequirement == true)
    }
    
    @Test("A member that the standard library asks for is known by its name where the type inherits anything")
    func knowsRequirements() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page.swift": "struct Page: CustomStringConvertible { var description: String { \"\" } }",
            "Sources/App/Leaf.swift": "struct Leaf { var id: Int { 1 } }"
        ]
        
        // When
        let sut = members(in: files)
        
        // Then
        #expect(sut["description"]?.isPossibleRequirement == true)
        #expect(sut["id"]?.isPossibleRequirement == false)
    }
    
    @Test("A variable is changed and replaced from any file, and one with a private setter from its own alone")
    func looksInEveryFile() {
        // Given
        let files: [Path: String] = [
            "Sources/App/Page.swift": """
                class Page {
                    var width = 1
                    var height = 1
                    var depth = 1
                    private(set) var side = 1
                    func turn() {}
                }
                """,
            "Sources/App/Leaf.swift": "struct Leaf { var edge = 1; var margin = 1 }",
            "Sources/App/Book.swift": """
                class Book: Page {
                    override init() { super.init(); height = 2 }
                    func open() { width = 2; other.side = 2; _ = Leaf(edge: 2) }
                }
                """
        ]
        
        // When
        let sut = members(in: files)
        
        // Then
        #expect(sut.filter(\.value.isChanged).keys.sorted() == ["height", "width"])
        #expect(sut.filter(\.value.isReplaced).keys.sorted() == ["edge"])
    }
    
    @Test(
        "A variable is changed by whatever may change it",
        arguments: [
            "value = 2", "self.value = 2", "value += 1", "other.value = 2", "value.part = 2", "value[0] = 2",
            "value?.part = 2", "value.sort()", "swap(&value, &other)", "(value, other) = (1, 2)", "value <- 2",
            "take(\\.value)", "value()", "{ value = 2 }()", "try value.part = make()"
        ]
    )
    func seesChange(statement: String) throws {
        // Given
        let text = "final class Page {\n    private var value = 1\n\n    func turn() {\n        \(statement)\n    }\n}"
        
        // When
        let sut = try variable(in: ["Sources/App/Page.swift": text])
        
        // Then
        #expect(sut.isChanged)
    }
    
    @Test(
        "A variable that is only read is not changed",
        arguments: [
            "print(value)", "let next = value + 1", "other = value", "print(self.value.part, value[0])", "value == 1",
            "if value > 1, -value < 2 {}", "for part in value {}", "let pair = (value, 1)", "Page(value: 2)"
        ]
    )
    func seesReading(statement: String) throws {
        // Given
        let text = "final class Page {\n    private var value = 1\n\n    func turn() {\n        \(statement)\n    }\n}"
        
        // When
        let sut = try variable(in: ["Sources/App/Page.swift": text])
        
        // Then
        #expect(!sut.isChanged)
        #expect(!sut.isReplaced)
    }
    
    @Test(
        "An initializer gives a first value once, in a statement of its own",
        arguments: [
            ("Int", "init() { value = 1 }", false),
            ("Int", "init() { self.value = 1 }\n    init(_ value: Int) { self.value = value }", false),
            ("Int", "init() { value = 1; value = 2 }", true),
            ("Int", "init() { if true { value = 1 } else { value = 2 } }", true),
            ("Int", "init() { value = 1 }\n    convenience init(_ next: Int) { self.init(); value = next }", true),
            // An optional has `nil` before.
            ("Int?", "init() { value = 1 }", true),
            ("Int!", "init() { self.value = 1 }", true),
            ("Optional<Int>", "init() { value = 1 }", true)
        ]
    )
    func seesFirstValue(type: String, initializer: String, isChanged: Bool) throws {
        // Given
        let text = "final class Page {\n    private var value: \(type)\n\n    \(initializer)\n}"
        
        // When
        let sut = try variable(in: ["Sources/App/Page.swift": text])
        
        // Then
        #expect(sut.isChanged == isChanged)
    }
    
    @Test(
        "A class below changes what it has from the class above, by an assignment or an override",
        arguments: [
            ("final class Leaf: Page { override init() { super.init(); value = 2 } }", true),
            ("final class Leaf: Page { override var value: Int { 2 } }", true),
            ("final class Leaf: Page { let value: Int; override init() { value = 2; super.init() } }", false),
            ("final class Leaf { var value: Int; init() { value = 2 } }", false)
        ]
    )
    func seesSubclass(subclass: String, isChanged: Bool) throws {
        // Given
        let text = "class Page {\n    fileprivate var value = 1\n}\n\n\(subclass)"
        
        // When
        let sut = try variable(in: ["Sources/App/Page.swift": text])
        
        // Then
        #expect(sut.isChanged == isChanged)
    }
    
    @Test(
        "A variable begins with another value by decoding and by the initializer made for a struct",
        arguments: [
            ("struct Page { private(set) var value = 1 }", true),
            ("struct Page { private var value = 1 }\nlet page = Page(value: 2)", true),
            ("struct Page { private var value = 1 }", false),
            ("struct Page { private static var value = 1 }\nlet page = Page(value: 2)", false),
            ("struct Page: Codable { private var value = 1 }", true),
            ("struct Page { private var value = 1 }\nextension Page: Codable {}", true),
            ("struct Page { var value = 1 }\nextension Page: Codable {}", true),
            ("struct Page: Kept { private var value = 1 }", true),
            ("struct Page: Sendable, Equatable { private var value = 1 }", false)
        ]
    )
    func seesReplacing(text: String, isReplaced: Bool) throws {
        // Given
        // Another type of the name, in another file, is nothing to it, and no decoding is made in another file.
        let files: [Path: String] = [
            "Sources/App/Page.swift": text,
            "Sources/App/Other.swift": "private struct Page {}",
            "Sources/App/Page+Kept.swift": "extension Page: Kept {}"
        ]
        
        // When
        let sut = try variable(in: files)
        
        // Then
        #expect(sut.isReplaced == isReplaced)
        #expect(!sut.isChanged)
    }
    
    @Test("What a macro on the type or an `#if` in it does is not known, so it may change everything", arguments: [
        "@Observable final class Page { private var value = 1 }",
        "final class Page {\n    private var value = 1\n    #if DEBUG\n    func turn() {}\n    #endif\n}"
    ])
    func seesUnknown(text: String) throws {
        // Given
        // When
        let sut = try variable(in: ["Sources/App/Page.swift": text])
        
        // Then
        #expect(sut.isChanged)
    }
    
    // MARK: - Public
    // MARK: - Private
    private func members(in files: [Path: String]) -> [String: SwiftMemberUsage] {
        Dictionary(uniqueKeysWithValues: usages(in: files).map { ($0.name, $0) })
    }
    
    /// The variable `value` of `Page`.
    private func variable(in files: [Path: String]) throws -> SwiftMemberUsage {
        try #require(usages(in: files).first { $0.type.name == "Page" && $0.name == "value" })
    }
    
    private func usages(in files: [Path: String]) -> [SwiftMemberUsage] {
        let repository = Repository(
            ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]),
            sourceRoots: ["Sources/App", "Sources/Tool"],
            languages: [SwiftLanguage()]
        )
        
        return repository.subjects(SwiftMemberUsage.self)
    }
}
