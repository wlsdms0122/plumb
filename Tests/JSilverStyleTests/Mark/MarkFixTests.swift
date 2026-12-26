//
//  MarkFixTests.swift
//  JSilverStyleTests
//
//  Created by JSilver on 12/24/26.
//

import JSilverStyle
import Lint
import Testing

@Suite("The fixes of the rules on marks")
struct MarkFixTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("A mark that is written and the blank lines around it come out right together, and stay so")
    func mendsMarksAndSpacing() throws {
        // Given
        let text = """
            struct Page {
                // MARK: - Property

                // MARK: - Public
                func open() {}
                // MARK: - Private


            }
            """
        let names: Set<RuleName> = ["missing-mark", "mark-spacing", "mark-order", "mark-member", "needless-mark"]
        let style = Style(
            languages: Style.jsilver.languages,
            rules: Style.jsilver.rules.filter { names.contains($0.description.name) }
        )
        let sut = Fixer(linter: try Linter(style: style))
        
        // When
        let result = try sut.fix(ContentSet([WorkingTree(files: [File(path: "Page.swift", text: text)])]))
        
        // Then
        #expect(result.report.diagnostics.isEmpty)
        #expect(result.files.map(\.text) == ["""
            struct Page {
                // MARK: - Property
                // MARK: - Initializer
                // MARK: - Public
                func open() {}
            \("    ")
                // MARK: - Private


            }
            """])
    }
    
    // MARK: - Public
    // MARK: - Private
}
