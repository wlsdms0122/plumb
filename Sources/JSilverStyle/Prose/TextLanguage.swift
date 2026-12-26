//
//  TextLanguage.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct TextLanguage: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "text-language",
        sentence: "A text in the code is in English, but for what a user reads in another language.",
        reason: """
            An error, a log and the help of a command are read by whoever develops with the program, beside code that \
            is in English. What a user of an app reads is data, in the language of the user.
            """,
        limitation: """
            Who reads a text is not in the code, so this is a warning; make an exception for a file whose texts are \
            for users. In a file of tests a text is mostly what is tested, and none is looked at. One of a few words \
            is not found.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/PageError.swift": """
                        enum PageError: Error {
                            case missing(Int)

                            var description: String {
                                switch self {
                                case let .missing(number): "페이지 \\(number) 을 찾을 수 없습니다"
                                }
                            }
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/PageError.swift", line: 6)]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    let title = "결제 완료"
                    let help = "The title, such as 결제 완료, is one line."
                    """,
                "Tests/AppTests/Page/PageTests.swift": """
                    import Testing

                    let title = "다음 장으로 넘어가기 버튼"
                    """
            ])
        ]
    )
    
    static let standard: TextLanguage? = TextLanguage()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in string: SwiftString) -> [Finding] {
        guard
            !string.file.isTest,
            string.argument.map(DiagnosticText().isDiagnostic) != true,
            LanguageDetector().isForeign([string.text])
        else { return [] }
        
        return [
            Finding(
                string.file.location(of: string.literal),
                "this text is not in English; write it in English unless a user reads it"
            )
        ]
    }
    
    // MARK: - Private
}
