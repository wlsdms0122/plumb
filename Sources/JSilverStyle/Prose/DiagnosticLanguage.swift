//
//  DiagnosticLanguage.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct DiagnosticLanguage: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "diagnostic-language",
        sentence: "The name of a test and the message of a failed check are in English.",
        reason: """
            Nobody but a developer reads them, and they are read beside code that is in English. The one text that is \
            rightly in another language is what a user reads.
            """,
        limitation: """
            It looks at a text that is handed right to `@Test`, `@Suite`, `#expect`, `#require`, `Issue.record`, an \
            `XCTAssert`, or what stops the program. One put together elsewhere, or of one or two words, is not found.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Tests/AppTests/Page/PageTests.swift": """
                        @Test("마지막 장에서는 넘어가지 않는다")
                        func staysAtLast() {
                            #expect(page.turn() == false, "마지막 장이 넘어가 버렸다")
                            guard page.isLast else { fatalError("여기는 마지막 장이어야 한다") }
                        }
                        """
                ],
                findings: [
                    Location("Tests/AppTests/Page/PageTests.swift", line: 1),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 3),
                    Location("Tests/AppTests/Page/PageTests.swift", line: 4)
                ]
            ),
            Example([
                "Tests/AppTests/Page/PageTests.swift": """
                    @Test("A title in Hangul, 결제 완료, takes two columns", arguments: ["다음 장으로 넘어가기 버튼"])
                    func measures(title: String) {
                        #expect(Page(title: "다음 장으로 넘어가기 버튼").columns == 26, "a jamo is no column")
                    }
                    """
            ])
        ]
    )
    
    static let standard: DiagnosticLanguage? = DiagnosticLanguage()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in string: SwiftString) -> [Finding] {
        guard
            let argument = string.argument,
            DiagnosticText().isDiagnostic(argument),
            LanguageDetector().isForeign([string.text])
        else { return [] }
        
        return [
            Finding(
                string.file.location(of: string.literal),
                "a developer alone reads what `\(argument.callee)` is given here; write it in English"
            )
        ]
    }
    
    // MARK: - Private
}
