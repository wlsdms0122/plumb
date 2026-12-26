//
//  SupportFolder.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct SupportFolder: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "support-folder",
        sentence: "In a test target a file with no suite is in `Support`.",
        reason: """
            The folders of a test target are those of what it tests, so a helper among them looks like the tests of \
            something. In `Support` it is seen to be shared.
            """,
        limitation: """
            A target with no test in it, such as a library of helpers for several, is not one of these. Nor is a file \
            in no source root. One right in the source root is in no folder at all and is found as that.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": "struct PageTests {\n    @Test func opens() {}\n}",
                    "Tests/AppTests/Page/PageFixture.swift": "import App\n\nstruct PageFixture {}",
                    "Tests/AppTests/Page/Model/Width.swift": "func width() -> Int { 1 }"
                ],
                configuration: "source_roots = [\"Tests/*\"]",
                findings: [
                    Location("Tests/AppTests/Page/PageFixture.swift"),
                    Location("Tests/AppTests/Page/Model/Width.swift")
                ]
            ),
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": "struct PageTests {\n    @Test func opens() {}\n}",
                    "Tests/AppTests/Page/PageTests+Turn.swift": "extension PageTests {\n    @Test func turns() {}\n}",
                    "Tests/AppTests/Leaf/LeafTests.swift": "struct LeafTests {}",
                    "Tests/AppTests/Leaf/LeafTests+Turn.swift": "extension LeafTests {\n    @Test func turns() {}\n}",
                    "Tests/AppTests/Book/BookTests.swift": "class BookTests: XCTestCase {\n    func testOpens() {}\n}",
                    "Tests/AppTests/Support/PageFixture.swift": "struct PageFixture {}",
                    "Tests/AppTests/TestSupport.swift": "func page() -> Page { Page() }",
                    "Tests/AppTestSupport/Folder/TemporaryFolder.swift": "struct TemporaryFolder {}"
                ],
                configuration: "source_roots = [\"Tests/*\"]"
            )
        ]
    )
    
    static let standard: SupportFolder? = SupportFolder()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in tests: SwiftTestFile) -> [Finding] {
        guard
            let root = tests.file.root, tests.isBesideTests, !tests.hasTests, !tests.helpers.isEmpty,
            case let folders = tests.file.path.names.dropFirst(root.names.count).dropLast(),
            !folders.isEmpty, !folders.contains("Support")
        else { return [] }
        
        return [Finding(
            Location(tests.file.path),
            "no suite is in it; put it in `\(root.name)/Support`, or into the suite where one alone uses it"
        )]
    }
    
    // MARK: - Private
}
