//
//  ModuleGraphTests.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Testing
@testable import Lint
import LintTestSupport

@Suite("ModuleGraph")
struct ModuleGraphTests {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Lifecycle
    // MARK: - Test
    @Test("There is a graph for each folder with folders in it, of what reaches across them")
    func readsEachFolder() {
        // Given
        let field: Path = "Sources/App/Format/Field/Field.toy"
        let width: Path = "Sources/App/Format/Width/Width.toy"
        let repository = Repository(
            ContentSet([WorkingTree(files: [
                File(path: "Sources/App/Page/Page.toy", text: "type Page\nuse Field\nuse Page\nuse Width"),
                File(path: "Sources/App/Format/Field/Field.toy", text: "type Field"),
                File(path: "Sources/App/Format/Width/Width.toy", text: "type Width\n\nuse Field"),
                File(path: "Sources/App/App.toy", text: "type App\nuse Page"),
                File(path: "Sources/App/Page/Resource/a.json", text: ""),
                File(path: "Sources/Tool/Run/Run.toy", text: "type Run")
            ])]),
            sourceRoots: ["Sources/App", "Sources/Tool"],
            languages: [ToyLanguage()]
        )
        
        // When
        let sut = repository.subjects(ModuleGraph.self)
        
        // Then
        #expect(sut.map(\.folder) == ["Sources/App", "Sources/App/Format", "Sources/App/Page", "Sources/Tool"])
        #expect(sut.map(\.folders).last == ["Sources/Tool/Run"])
        #expect(sut.map(\.dependencies) == [
            [ModuleDependency(source: "Sources/App/Page", target: "Sources/App/Format", uses: [
                ModuleDependency.Use(path: "Sources/App/Page/Page.toy", line: 2, target: field, name: "Field"),
                ModuleDependency.Use(path: "Sources/App/Page/Page.toy", line: 4, target: width, name: "Width")
            ])],
            [ModuleDependency(source: "Sources/App/Format/Width", target: "Sources/App/Format/Field", uses: [
                ModuleDependency.Use(path: width, line: 3, target: field, name: "Field")
            ])],
            [],
            []
        ])
    }
    
    // MARK: - Public
    // MARK: - Private
}
