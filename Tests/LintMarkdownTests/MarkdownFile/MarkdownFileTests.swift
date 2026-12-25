//
//  MarkdownFileTests.swift
//  LintMarkdownTests
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintMarkdown
import Testing

@Suite("MarkdownFile")
struct MarkdownFileTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A text is cut into the blocks that Markdown reads", arguments: [
        ("a\nb\n\nc", "paragraph 1-2, paragraph 4-4"),
        ("---\na: b\n---\nc", "frontMatter 1-3, paragraph 4-4"),
        ("+++\na = 1\n+++\nc", "frontMatter 1-3, paragraph 4-4"),
        ("::: a\nb\nc\n:::\nd", "containerMark 1-1, paragraph 2-3, containerMark 4-4, paragraph 5-5"),
        ("> [!NOTE]\n> a", "alert 1-1, paragraph 2-2"),
        ("a\n\n---\nb", "paragraph 1-1, thematicBreak 3-3, paragraph 4-4"),
        ("# a\nb\n#c", "heading 1-1, paragraph 2-3"),
        ("a\nb\n===\nc", "heading 1-3, paragraph 4-4"),
        ("a\n```swift\nb\n\n# c\n```\nd", "paragraph 1-1, code 2-6, paragraph 7-7"),
        ("~~~\n```\n~~~", "code 1-3"),
        ("a\n\n    b\n\n    c\nd", "paragraph 1-1, code 3-5, paragraph 6-6"),
        ("a\n    b", "paragraph 1-2"),
        ("$$\na\n$$\nb", "code 1-3, paragraph 4-4"),
        ("a\n| b | c |\n|---|:-:|\n| d | e |\n\nf", "paragraph 1-1, table 2-4, paragraph 6-6"),
        ("a | b\nc", "paragraph 1-2"),
        ("<details>\n<b>a</b>\n\nb\nc\n\n</details>", "html 1-2, paragraph 4-5, html 7-7"),
        ("<!-- a\n\nb -->\nc", "html 1-3, paragraph 4-4"),
        ("a\n<b>c</b>", "paragraph 1-2"),
        ("<https://a.b>\nc", "paragraph 1-2"),
        ("[a]: b\n[c]: d\n\n[^1]: e\n[^2]: f\ng", "definition 1-2, paragraph 4-4, paragraph 5-6")
    ])
    func readsBlocks(text: String, blocks: String) throws {
        // Given
        let repository = repository(["a.md": text])
        
        // When
        let sut = try #require(repository.subjects(MarkdownFile.self).first)
        
        // Then
        #expect(sut.blocks.map(description).joined(separator: ", ") == blocks)
    }
    
    @Test("What is in a list or a quote is a block without their markers", arguments: [
        ("- a\n  b\n- c", "a/b, c"),
        ("- a\nb", "a/b"),
        ("- a\n\n  b\n  c\n\nd", "a, b/c, d"),
        ("1. a\n2. b\n   - c\n     d", "a, b, c/d"),
        ("-\ta\n\tb", "a/b"),
        ("> a\n> b\nc\n\n> d", "a/b/c, d"),
        ("> - a\n>   b\n>\n> c", "a/b, c"),
        ("> [!NOTE]\n> a", "a"),
        ("a\n2. b", "a/2. b"),
        ("a\n1. b", "a, b"),
        ("- ```\n  a\n  ```\n  b", "b"),
        ("> ```\n> a\nb", "b")
    ])
    func readsContainers(text: String, paragraphs: String) throws {
        // Given
        let repository = repository(["a.md": text])
        
        // When
        let sut = try #require(repository.subjects(MarkdownFile.self).first)
        
        // Then
        let read = sut.paragraphs.map { $0.lines.map(\.text).joined(separator: "/") }
        #expect(read.joined(separator: ", ") == paragraphs)
    }
    
    @Test("A line knows its bytes, and whether it asks for a break")
    func readsLines() throws {
        // Given
        let text = "> 가  \n> b \\\n> c<br>\n> d\r\n> e\n"
        
        // When
        let sut = try #require(repository(["a.md": text]).subjects(MarkdownFile.self).first)
        
        // Then
        let lines = sut.paragraphs.flatMap(\.lines)
        #expect(lines.map(\.number) == [1, 2, 3, 4, 5])
        #expect(lines.map(\.endsInBreak) == [true, true, true, false, false])
        #expect(lines.map { String(decoding: Array(text.utf8)[$0.range], as: UTF8.self) } == lines.map(\.text))
        #expect(lines.map(\.text) == ["가", "b \\", "c<br>", "d", "e"])
    }
    
    // MARK: - Public
    // MARK: - Private
    private func repository(_ files: [Path: String]) -> Repository {
        Repository(ContentSet([WorkingTree(files: files.map { File(path: $0.key, text: $0.value) })]))
    }
    
    private func description(_ block: MarkdownBlock) -> String {
        "\(block.kind) \(block.lines.first?.number ?? 0)-\(block.lines.last?.number ?? 0)"
    }
}
