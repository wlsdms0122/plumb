//
//  SupportSharing.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct SupportSharing: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "support-sharing",
        sentence: "A type in `Support` is used by more than one file.",
        reason: """
            What one suite alone uses is a part of that suite. In `Support` it says that others rest on it too, and \
            whoever changes it goes to look for them.
            """,
        limitation: """
            A file uses a type where it names it. One that has it from a function or by inference is not seen, so this \
            is a warning. A type that no file is seen to use is not told.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            let reader = Reader()

                            @Test("A page opens")
                            func opens() {}
                        }
                        """,
                    "Tests/AppTests/Support/Reader.swift": "import App\n\nstruct Reader {}"
                ],
                configuration: "source_roots = [\"Tests/*\"]",
                findings: [Location("Tests/AppTests/Support/Reader.swift", line: 3)]
            ),
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        struct PageTests {
                            let reader = Reader()

                            @Test("A page opens")
                            func opens() {}
                        }
                        """,
                    "Tests/AppTests/Support/Reader.swift": "struct Reader {\n    let line = Line()\n}",
                    "Tests/AppTests/Support/Line.swift": "struct Line {}",
                    "Tests/AppTests/Support/ReaderPool.swift": "struct ReaderPool {\n    let reader = Reader()\n}"
                ],
                configuration: "source_roots = [\"Tests/*\"]"
            )
        ]
    )
    
    static let standard: SupportSharing? = SupportSharing()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in tests: SwiftTestFile) -> [Finding] {
        guard
            !tests.hasTests, tests.file.path.names.dropLast().contains("Support"),
            tests.users.count == 1, let user = tests.users.first, user.name.hasSuffix("Tests.swift"),
            let helper = tests.helpers.first
        else { return [] }
        
        return [Finding(
            tests.file.location(of: helper),
            "`\(user.name)` alone uses it; put it in the suite there"
        )]
    }
    
    // MARK: - Private
}
