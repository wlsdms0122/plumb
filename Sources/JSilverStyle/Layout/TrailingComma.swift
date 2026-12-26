//
//  TrailingComma.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct TrailingComma: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "trailing-comma",
        sentence: "The last item of a list has no comma after it.",
        reason: "A comma stands between two items. After the last one it promises an item that is not there.",
        severity: .error,
        examples: [
            Example(
                ["Sources/App/Page/Page.swift": "let sizes = [\n    1,\n    2, // the last\n]\nprint(sizes,)"],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 5)
                ],
                fixed: ["Sources/App/Page/Page.swift": "let sizes = [\n    1,\n    2 // the last\n]\nprint(sizes)"]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        let sizes = [
                          1, /* the first */
                          2, /* the last */
                          // swiftlint:disable:next all
                        ]
                        #if DEBUG
                        let text = "\\(sizes, [1,],)"
                        #endif
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 7),
                    Location("Sources/App/Page/Page.swift", line: 7)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        let sizes = [
                          1, /* the first */
                          2 /* the last */
                          // swiftlint:disable:next all
                        ]
                        #if DEBUG
                        let text = "\\(sizes, [1])"
                        #endif
                        """
                ]
            ),
            Example(["Sources/App/Page/Page.swift": "let sizes = [1, 2]\nlet text = \"[1, 2,]\" // [1, 2,]"])
        ]
    )
    
    static let standard: TrailingComma? = TrailingComma()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let closings: [TokenKind] = [.rightParen, .rightSquare, .rightAngle]
        var findings: [Finding] = []
        var previous: TokenSyntax?
        for token in file.tree.tokens(viewMode: .sourceAccurate) {
            if let comma = previous, comma.tokenKind == .comma, closings.contains(token.tokenKind) {
                findings.append(Finding(
                    file.location(of: comma),
                    "no item follows this comma; take it out",
                    fix: Fix([TextEdit(path: file.path, range: file.range(of: comma), replacement: "")])
                ))
            }
            previous = token
        }
        
        return findings
    }
    
    // MARK: - Private
}
