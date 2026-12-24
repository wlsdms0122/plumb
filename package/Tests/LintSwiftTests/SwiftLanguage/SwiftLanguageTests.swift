//
//  SwiftLanguageTests.swift
//  LintSwiftTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
import Lint
import LintSwift

@Suite("SwiftLanguage")
struct SwiftLanguageTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Comments on lines that follow each other are one, by marker, and a mark is by itself")
    func joinsComments() throws {
        // Given
        let text = """
            // a
            // b

            // c
            /// d
            /// e
            // MARK: - f
            // g
            let size = 1 // h
            // i
            /* j
               k */
            let text = "// l"
            """
        let sut = SwiftLanguage()
        
        // When
        let file = try #require(try sut.sourceFiles(in: repository(["Sources/App/A.swift": text])).subjects.first)
        
        // Then
        #expect(file.comments.map(\.line) == [1, 4, 5, 7, 8, 9, 10, 11])
        #expect(file.comments.map(\.lines) == [
            ["// a", "// b"], ["// c"], ["/// d", "/// e"], ["// MARK: - f"], ["// g"], ["// h"], ["// i"],
            ["/* j", "   k */"]
        ])
        #expect(file.comments.map(\.texts) == [
            ["a", "b"], ["c"], ["d", "e"], ["MARK: - f"], ["g"], ["h"], ["i"], ["j", "k"]
        ])
        #expect(file.comments.map(\.form) == Array(repeating: .line, count: 7) + [.block])
        #expect(file.comments.map(\.isDocumentation) == [false, false, true, false, false, false, false, false])
    }
    
    @Test("A comment says what is left without its markers, line for line", arguments: [
        ("//a  ", false, ["a"]),
        ("//", false, [""]),
        ("///  - Parameter a: b/c", true, ["- Parameter a: b/c"]),
        ("//// a", true, ["a"]),
        ("/**/", false, [""]),
        ("/***/", true, [""]),
        ("/** a */", true, ["a"]),
        ("/* a\n\n * b */", false, ["a", "", "b"]),
        ("/**\n * a\n *\n * * b\n **/", true, ["", "a", "", "* b", ""]),
        ("/*\n * a\n   b\n */", false, ["", "* a", "b", ""]),
        ("/*\r\n a\r\n*/", false, ["", "a", ""])
    ])
    func readsCommentTexts(text: String, isDocumentation: Bool, texts: [String]) throws {
        // Given
        let sut = SwiftLanguage()
        
        // When
        let files = try sut.sourceFiles(in: repository(["Sources/App/A.swift": "\(text)\nlet a = 1"])).subjects
        let comment = try #require(files.first?.comments.first)
        
        // Then
        #expect(files.first?.comments.count == 1)
        #expect(comment.texts == texts)
        #expect(comment.lines.count == texts.count)
        #expect(comment.isDocumentation == isDocumentation)
    }
    
    @Test("Every name a file introduces is a declaration")
    func readsDeclarations() throws {
        // Given
        let text = """
            private struct Page<Item> {
                public private(set) var size = 1
                func open(at place: Int, _ style: Int) { let `case` = [1].map { item in item } }
            }
            #if DEBUG
            enum State { case on(level: Int) }
            #endif
            extension Page {}
            """
        let sut = SwiftLanguage()
        
        // When
        let file = try #require(try sut.sourceFiles(in: repository(["Sources/App/A.swift": text])).subjects.first)
        
        // Then
        #expect(file.declarations == [
            Declaration(name: "Page", kind: "struct", line: 1),
            Declaration(name: "Item", kind: "generic parameter", line: 1),
            Declaration(name: "size", kind: "var", line: 2),
            Declaration(name: "open", kind: "func", line: 3),
            Declaration(name: "at", kind: "parameter", line: 3),
            Declaration(name: "place", kind: "parameter", line: 3),
            Declaration(name: "style", kind: "parameter", line: 3),
            Declaration(name: "case", kind: "let", line: 3),
            Declaration(name: "item", kind: "parameter", line: 3),
            Declaration(name: "State", kind: "enum", line: 6),
            Declaration(name: "on", kind: "case", line: 6),
            Declaration(name: "level", kind: "parameter", line: 6)
        ])
    }
    
    @Test("A name in a pattern is what binds it", arguments: [
        ("if var a = b {}", "var"),
        ("if case let .some(a) = b {}", "let"),
        ("for a in b {}", "let"),
        ("while case .some(var a) = b {}", "var")
    ])
    func readsPatterns(text: String, kind: String) throws {
        // Given
        let sut = SwiftLanguage()
        
        // When
        let file = try #require(try sut.sourceFiles(in: repository(["Sources/App/A.swift": text])).subjects.first)
        
        // Then
        #expect(file.declarations == [Declaration(name: "a", kind: kind, line: 1)])
    }
    
    @Test("A file reaches another of its root by a type, not by a name that only looks like it")
    func readsDependencies() throws {
        // Given
        let files: [Path: String] = [
            "Sources/App/Use.swift": """
                protocol Use { associatedtype Item }
                // Page
                let text = "Page \\(Page.self)"
                let other = Other.Page.self
                extension Page {}
                let item: Item
                let secret: Secret
                let tool: Tool
                """,
            "Sources/App/Page.swift": "struct Page {}\nprivate struct Secret {}",
            "Sources/App/Item.swift": "typealias Item = Int",
            "Sources/Tool/Tool.swift": "struct Tool {}"
        ]
        let sut = SwiftLanguage()
        
        // When
        let sources = try sut.sourceFiles(in: repository(files)).subjects
        let file = try #require(sources.first { $0.path == "Sources/App/Use.swift" })
        
        // Then
        #expect(file.dependencies == [
            Dependency(target: "Sources/App/Page.swift", name: "Page", line: 3),
            Dependency(target: "Sources/App/Page.swift", name: "Page", line: 5),
            Dependency(target: "Sources/App/Item.swift", name: "Item", line: 6)
        ])
    }
    
    @Test("Where the text does not settle which file a name means, there is no dependency")
    func leavesOutUnsettled() throws {
        // Given
        let files: [Path: String] = [
            "Package.swift": "let page = Page()",
            "Sources/App/Page.swift": "struct Page {}",
            "Sources/App/State.swift": "enum State {}",
            "Sources/App/Twice.swift": "struct Twice {}",
            "Sources/App/Again.swift": "struct Twice {}",
            "Sources/App/Base.swift": "class Base { enum State {} }",
            "Sources/App/Middle.swift": "class Middle: Base {}",
            "Sources/App/Leaf.swift": "class Leaf: Middle { var state: State?; var twice: Twice? }",
            "Sources/App/Other.swift": "func open(Page: Int) { let state: State = .init(); other.Page; f(Page: 1) }"
        ]
        let sut = SwiftLanguage()
        
        // When
        let sources = try sut.sourceFiles(in: repository(files)).subjects
        
        // Then
        let names = Dictionary(uniqueKeysWithValues: sources.map { ($0.path, $0.dependencies.map(\.name)) })
        #expect(names["Package.swift"] == [])
        #expect(names["Sources/App/Middle.swift"] == ["Base"])
        // The one it has from the class above, and not the one at the top.
        #expect(names["Sources/App/Leaf.swift"] == ["Middle", "State"])
        let leaf = sources.first { $0.path == "Sources/App/Leaf.swift" }
        #expect(leaf?.dependencies.last?.target == "Sources/App/Base.swift")
        #expect(names["Sources/App/Other.swift"] == ["State"])
    }
    
    @Test("The generic parameters of a type are names of its own in every extension, and those of a function are not")
    func hidesGenericParameters() throws {
        // Given
        let files: [Path: String] = [
            "Sources/App/Item.swift": "struct Item { let box: Box<Int> }",
            "Sources/App/Box.swift": "struct Box<Item> {}",
            "Sources/App/Box+Add.swift": "extension Box { func add(_ item: Item) {} }",
            "Sources/App/List.swift": "struct List { func map<Item>(_ item: Item) {} }",
            "Sources/App/List+Add.swift": "extension List { func add(_ item: Item) {} }"
        ]
        let sut = SwiftLanguage()
        
        // When
        let sources = try sut.sourceFiles(in: repository(files)).subjects
        
        // Then
        let names = Dictionary(uniqueKeysWithValues: sources.map { ($0.path, $0.dependencies.map(\.name)) })
        #expect(names["Sources/App/Item.swift"] == ["Box"])
        #expect(names["Sources/App/Box+Add.swift"] == ["Box"])
        #expect(names["Sources/App/List.swift"] == [])
        #expect(names["Sources/App/List+Add.swift"] == ["List", "Item"])
    }
    
    @Test("The members of a type of another source root are known where it is inherited or extended, and not elsewhere")
    func hidesMembersOfOtherRoots() throws {
        // Given
        let files: [Path: String] = [
            "Sources/Tool/Base.swift": "open class Root { public enum State {} }\nopen class Base: Root {}",
            "Sources/Tool/Page.swift": "public struct Page { enum State {} }",
            "Sources/App/State.swift": "enum State {}",
            "Sources/App/Leaf.swift": "import Tool\nclass Leaf: Base { var state: State? }",
            "Sources/App/Alias.swift": "import Tool\ntypealias Origin = Base",
            "Sources/App/Twig.swift": "class Twig: Origin { var state: State? }",
            "Sources/App/Base+Open.swift": "import Tool\nextension Base { func open(_ state: State) {} }",
            "Sources/App/Page.swift": "import Tool\nstruct Page { var state: State? }"
        ]
        let sut = SwiftLanguage()
        
        // When
        let sources = try sut.sourceFiles(in: repository(files)).subjects
        
        // Then
        let names = Dictionary(uniqueKeysWithValues: sources.map { ($0.path, $0.dependencies.map(\.name)) })
        #expect(names["Sources/App/Leaf.swift"] == [])
        #expect(names["Sources/App/Twig.swift"] == ["Origin"])
        #expect(names["Sources/App/Base+Open.swift"] == [])
        #expect(names["Sources/App/Page.swift"] == ["State"])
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
