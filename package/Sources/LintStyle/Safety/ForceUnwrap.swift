//
//  ForceUnwrap.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct ForceUnwrap: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "force-unwrap",
        sentence: "Nothing is taken by force, with `!`, `try!` or `as!`, but in tests.",
        reason: """
            A failure that can be foreseen is an error to throw. Where it cannot happen, the same fact is mostly read \
            in two places, and handing on what the first found leaves nothing to unwrap.
            """,
        limitation: """
            A type written with `!`, as in `var view: View!`, is not looked at. The compiler refuses `as?` to a type \
            of CoreFoundation, such as `CTFont`, so an `as!` to one is found with no other way to write it.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        let first = pages.first!
                        let data = try! Data(contentsOf: file)
                        let view = item as! View
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 3)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    guard let first = pages.first, !first.isEmpty, first != last else { throw PageError.empty }

                    let data = try? Data(contentsOf: file)
                    let view = item as? View
                    """
            ]),
            Example([
                "Tests/AppTests/Support/Page+Sample.swift": "let sample = pages.first!",
                "Sources/AppTesting/Sample/Sample.swift": "import Testing\n\nlet sample = try! Page(\"a\")"
            ])
        ]
    )
    
    static let standard: ForceUnwrap? = ForceUnwrap()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        guard !file.isTest else { return [] }
        
        return file.tree.tokens(viewMode: .sourceAccurate).compactMap { token in
            guard token.tokenKind == .exclamationMark, let message = message(for: token) else { return nil }
            
            return Finding(file.location(of: token), message)
        }
    }
    
    // MARK: - Private
    private func message(for mark: TokenSyntax) -> String? {
        switch mark.parent?.kind {
        case .forceUnwrapExpr:
            "it is unwrapped by force; hand on the value where it was found, or `guard let` and throw"
            
        case .tryExpr:
            "`try!` ends the process on an error; let the error through with `try`"
            
        case .asExpr, .unresolvedAsExpr:
            "`as!` ends the process on another type; hand the type on, or `guard let` with `as?` and throw"
            
        default:
            nil
        }
    }
}
