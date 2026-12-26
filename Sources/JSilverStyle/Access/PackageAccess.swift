//
//  PackageAccess.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct PackageAccess: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "package-access",
        sentence: "Nothing is `package`.",
        reason: """
            What a module beside has to know and the outside may not be promised is one concept cut in two, or a \
            line drawn in the wrong place. Either the two are one module, or the part that is apart stands on a \
            small public contract.
            """,
        limitation: """
            Now and then a place is left that no better line removes, so this is a warning. It is told once for a \
            type or an extension, at the first place in it.
            """,
        severity: .warning,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        package struct Page {
                            package let width: Int
                        }

                        public struct Leaf {
                            public package(set) var height: Int
                            package let width: Int
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 6)
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    package import Format

                    public struct Page {
                        let package: String
                    }
                    """
            ])
        ]
    )
    
    static let standard: PackageAccess? = PackageAccess()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in access: SwiftAccess) -> [Finding] {
        guard access.level == .package, isFirst(access) else { return [] }
        
        return [
            Finding(
                access.location,
                """
                a module beside this one is let in here; see whether the two are one module, or give this one a \
                small public contract
                """
            )
        ]
    }
    
    // MARK: - Private
    /// Whether no other is before it in the type or the extension at the top that it is in.
    private func isFirst(_ access: SwiftAccess) -> Bool {
        var outermost: Syntax?
        var parent: Syntax? = Syntax(access.modifier)
        while let current = parent {
            outermost = current.isProtocol(DeclGroupSyntax.self) ? current : outermost
            parent = current.parent
        }
        guard let outermost else { return true }
        
        return outermost.tokens(viewMode: .sourceAccurate).first { token in
            token.tokenKind == .keyword(.package) && token.parent?.is(DeclModifierSyntax.self) == true
        } == access.modifier.name
    }
}
