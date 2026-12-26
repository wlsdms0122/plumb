//
//  HeaderTarget.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct HeaderTarget: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "header-target",
        sentence: "The third line of a header is the name of the source root.",
        reason: "Under the name of the file it says what the file is part of, also where its path is not shown.",
        limitation: """
            The source root is taken for the target, which a manifest can give another name than its folder, so this \
            is a warning. A file without a header is found as that.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        //
                        //  Page.swift
                        //  Application
                        //

                        struct Page {}
                        """,
                    "Sources/App/Page/Side.swift": "//\n//  Side.swift\n//\n\nenum Side {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]",
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Side.swift", line: 3)
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": "//\n//  Page.swift\n//  App\n//\n\nstruct Page {}",
                    "Sources/App/Page/Side.swift": "enum Side {}"
                ],
                configuration: "source_roots = [\"Sources/*\"]"
            )
        ]
    )
    
    static let standard: HeaderTarget? = HeaderTarget()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        guard let root = file.root, HeaderLine().isHeader(file) else { return [] }
        
        let line = "//  \(root.name)"
        guard file.text(ofLine: 3) != line else { return [] }
        
        return [Finding(
            Location(file.path, line: 3),
            "the header does not say what the file is part of; write `\(line)`"
        )]
    }
    
    // MARK: - Private
}
