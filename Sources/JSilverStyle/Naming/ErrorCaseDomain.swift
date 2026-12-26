//
//  ErrorCaseDomain.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct ErrorCaseDomain: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "error-case-domain",
        sentence: "A case of an error does not begin with what its type is already named after.",
        reason: "The type carries the domain, and the two are read together: `PageError.notFound`.",
        limitation: """
            The word may be needed where it is one thing of several that the error is about, so this is a warning. \
            Only an enumeration that says it is an error, by its declaration or an extension, or is named as one is \
            known to be one.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/PageError.swift": """
                        enum PageError: Error {
                            case pageNotFound
                            case leafNotFound
                        }
                        """
                ],
                findings: [Location("Sources/App/Page/PageError.swift", line: 2)]
            ),
            Example([
                "Sources/App/Page/PageLoadError.swift": """
                    enum PageLoadError: Error {
                        case pageNotFound
                        case pagesOverlap
                    }

                    enum PageKind {
                        case pageKindUnknown
                    }
                    """
            ])
        ]
    )
    
    static let standard: ErrorCaseDomain? = ErrorCaseDomain()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in name: SwiftName) -> [Finding] {
        guard name.isErrorCase, let owner = name.owner else { return [] }
        
        let domain = owner.words.last == "error" ? owner.words.dropLast() : owner.words[...]
        guard !domain.isEmpty, name.words.count > domain.count, name.words.starts(with: domain) else { return [] }
        
        return [Finding(name.location, "`\(owner.name)` says what `\(name.text)` begins with; leave it out here")]
    }
    
    // MARK: - Private
}
