//
//  TestSourceScan.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct TestSourceScan: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "test-source-scan",
        sentence: "No test reads the sources of the program.",
        reason: """
            A test says what the code does. What its text looks like is a convention, and a test of that holds the \
            spelling: renamed, the code passes while the convention is broken.
            """,
        limitation: """
            It is found where a file of the tests has both `#filePath` and a path to a source, `Sources` or a name \
            that ends with `.swift`. The path may be there for something else, so this is a warning. A suite that has \
            the path from a helper is not found, but the helper is.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            @Test("Nothing prints")
                            func printsNothing() throws {
                                let package = URL(filePath: #filePath).deletingLastPathComponent()
                                let source = package.appending(path: "Sources/App/Page.swift")
                                #expect(try !String(contentsOf: source, encoding: .utf8).contains("print("))
                            }
                        }
                        """
                ],
                findings: [Location("Tests/AppTests/Page/PageTests.swift", line: 5)]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    struct PageTests {
                        @Test("A page is read")
                        func reads() throws {
                            let folder = URL(filePath: #filePath).deletingLastPathComponent()
                            let sut = try Page(at: folder.appending(path: "Resources/page.json"))
                            #expect(sut.title == "Sources of the river")
                        }
                    }
                    """,
                "Tests/AppTests/Page/FileListTests.swift": """
                    struct FileListTests {
                        @Test("A list keeps its order")
                        func keepsOrder() {
                            let sut = FileList(["Sources/B.swift", "Sources/A.swift"])
                            #expect(sut.first == "Sources/B.swift")
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: TestSourceScan? = TestSourceScan()
    
    // MARK: - Initializer
    // MARK: - Public
    /// One for each file: it is one reading, however many paths it is put together from.
    func findings(in tests: SwiftTestFile) -> [Finding] {
        let tokens = tests.file.tree.tokens(viewMode: .sourceAccurate)
        guard
            tokens.contains(where: isFilePath),
            let path = tokens.first(where: isSourcePath)
        else { return [] }
        
        return [Finding(
            tests.file.location(of: path),
            "it reads `\(path.text)`; test what the code does, and leave how it is written to a lint"
        )]
    }
    
    // MARK: - Private
    /// Whether `token` is the name in `#filePath`.
    private func isFilePath(_ token: TokenSyntax) -> Bool {
        token.text == "filePath" && token.previousToken(viewMode: .sourceAccurate)?.tokenKind == .pound
    }
    
    /// Whether `token` is text of a string that leads to a source. The manifest marks the root of a package, and is
    /// none.
    private func isSourcePath(_ token: TokenSyntax) -> Bool {
        guard case let .stringSegment(text) = token.tokenKind, !text.contains(" ") else { return false }
        
        let names = text.split(separator: "/")
        
        return names.contains("Sources") || names.last.map { $0.hasSuffix(".swift") && $0 != "Package.swift" } == true
    }
}
