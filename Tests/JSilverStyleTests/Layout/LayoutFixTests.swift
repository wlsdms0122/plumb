//
//  LayoutFixTests.swift
//  JSilverStyleTests
//
//  Created by JSilver on 12/24/26.
//

import JSilverStyle
import Lint
import LintHistory
import Testing

@Suite("Fixes of the layout")
struct LayoutFixTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("Fixes that meet at one place come to one text, and nothing is left to fix", arguments: [
        (
            [
                "struct Page {",
                "    func open(at place: Int,",
                "",
                "              in book: Book) throws",
                "",
                "        -> Leaf",
                "    {",
                "        load()",
                "        return Leaf()",
                "    }",
                "}"
            ],
            [
                "struct Page {",
                "    // MARK: - Property",
                "    // MARK: - Initializer",
                "    // MARK: - Public",
                "    func open(",
                "        at place: Int,",
                "        ",
                "        in book: Book",
                "    ) throws -> Leaf {",
                "        load()",
                "        ",
                "        return Leaf()",
                "    }",
                "    ",
                "    // MARK: - Private",
                "}"
            ]
        ),
        (
            [
                "func open(_ name: String?) -> Int {",
                "    guard let name,",
                "          name != \"\" else { return 0 }",
                "    return 1",
                "}"
            ],
            [
                "func open(_ name: String?) -> Int {",
                "    guard let name,",
                "        name != \"\"",
                "    else { return 0 }",
                "    ",
                "    return 1",
                "}"
            ]
        ),
        (
            [
                "func open(_ name: String?) -> Int {",
                "    guard let name",
                "    else",
                "    { return 0 }",
                "    return 1;",
                "}"
            ],
            [
                "func open(_ name: String?) -> Int {",
                "    guard let name else { return 0 }",
                "    ",
                "    return 1",
                "}"
            ]
        ),
        (
            [
                "func open() {",
                "  switch page {",
                "  case .leaf(let size,):",
                "      load(size); close()",
                "",
                "      return",
                "  }",
                "}"
            ],
            [
                "func open() {",
                "    switch page {",
                "    case let .leaf(size):",
                "        load(size)",
                "        close()",
                "        ",
                "        return",
                "    }",
                "}"
            ]
        )
    ])
    func settlesWhereFixesMeet(lines: [String], fixed: [String]) throws {
        // Given
        let file = File(path: "Page.swift", text: lines.joined(separator: "\n"))
        let sut = Fixer(linter: try Linter(style: .jsilver))
        
        // When
        let result = try sut.fix(ContentSet([WorkingTree(files: [file]), CommitHistory([])]))
        
        // Then
        #expect(result.files.map(\.text) == [fixed.joined(separator: "\n")])
        #expect(result.report.diagnostics.allSatisfy { $0.fix == nil })
        #expect(result.report.unread.isEmpty)
    }
    
    @Test("The text of a string literal and the ends of the lines stay as they were")
    func keepsTextAndLineEnds() throws {
        // Given
        let lines = [
            "struct Page {",
            "  let text = \"\"\"",
            "    one",
            "",
            "      two",
            "    \"\"\"",
            "",
            "    let size = 1; let place = 2",
            "}"
        ]
        let file = File(path: "Page.swift", text: lines.joined(separator: "\r\n"))
        let sut = Fixer(linter: try Linter(style: .jsilver))
        
        // When
        let result = try sut.fix(ContentSet([WorkingTree(files: [file]), CommitHistory([])]))
        
        // Then
        let fixed = [
            "struct Page {",
            "    // MARK: - Property",
            "    let text = \"\"\"",
            "    one",
            "",
            "      two",
            "    \"\"\"",
            "    ",
            "    let size = 1",
            "    let place = 2",
            "    ",
            "    // MARK: - Initializer",
            "    // MARK: - Public",
            "    // MARK: - Private",
            "}"
        ]
        #expect(result.files.map(\.text) == [fixed.joined(separator: "\r\n")])
    }
    
    @Test("An `else` that does not fit behind the conditions is found and left where it is", arguments: [
        (98, true),
        (99, false)
    ])
    func leavesElseThatDoesNotFit(length: Int, isFixed: Bool) throws {
        // Given
        let file = File(path: "Page.swift", text: "guard \(String(repeating: "a", count: length))\nelse { return }")
        let sut = Fixer(linter: try Linter(style: .jsilver))
        
        // When
        let result = try sut.fix(ContentSet([WorkingTree(files: [file]), CommitHistory([])]))
        
        // Then
        #expect(result.files.isEmpty != isFixed)
        #expect(result.report.diagnostics.contains { $0.rule == "guard-else" } != isFixed)
    }
    
    // MARK: - Public
    // MARK: - Private
}
