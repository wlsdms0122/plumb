//
//  ErrorCaseVerb.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct ErrorCaseVerb: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "error-case-verb",
        sentence: "No case of an error is called `failedTo` something.",
        reason: """
            A case is what the error is, so it reads as a noun: `loadFailed`. `failedToLoad` is a sentence about \
            somebody who tried.
            """,
        limitation: """
            Only an enumeration that says it is an error, by its declaration or an extension, or is named as one is \
            known to be one.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/PageError.swift": """
                        enum PageError: Error {
                            case failedToLoad(underlying: any Error)
                        }
                        """,
                    "Sources/App/Page/Refusal.swift": "enum Refusal {\n    case failedToOpen\n}",
                    "Sources/App/Page/Refusal+Error.swift": "extension Refusal: Error {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/PageError.swift", line: 2),
                    Location("Sources/App/Page/Refusal.swift", line: 2)
                ]
            ),
            Example([
                "Sources/App/Page/PageError.swift": """
                    enum PageError: Error {
                        case loadFailed(failedToLoad: String)
                        case failedTooOften
                    }

                    enum Step {
                        case failedToLoad
                    }
                    """
            ])
        ]
    )
    
    static let standard: ErrorCaseVerb? = ErrorCaseVerb()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in name: SwiftName) -> [Finding] {
        guard name.isErrorCase, name.words.starts(with: ["failed", "to"]) else { return [] }
        
        return [
            Finding(
                name.location,
                "`\(name.text)` reads as a sentence; name what happened, as `loadFailed` or `cannotLoad` does"
            )
        ]
    }
    
    // MARK: - Private
}
