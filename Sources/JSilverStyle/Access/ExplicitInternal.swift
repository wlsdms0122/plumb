//
//  ExplicitInternal.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct ExplicitInternal: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "explicit-internal",
        sentence: "Nothing says that it is `internal` where it would be without the word.",
        reason: """
            What is written about access is what departs from the rest: a promise to the outside, or something kept \
            from the module. The level everything has by itself says neither.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        internal struct Page {
                            @MainActor internal /* in points */ var width = 1
                            internal(set) var height = 1
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 3)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            @MainActor /* in points */ var width = 1
                            var height = 1
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        #if DEBUG
                        internal struct Page {
                          /* In points. */ internal var width = "\\(1)"
                          // swiftlint:disable:next all
                          internal
                          var height = 1
                        }
                        #endif
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 5)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        #if DEBUG
                        struct Page {
                          /* In points. */ var width = "\\(1)"
                          // swiftlint:disable:next all
                          var height = 1
                        }
                        #endif
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    internal import Format

                    public struct Page {
                        public internal(set) var width = 1
                    }

                    public extension Page {
                        internal func turn() {}
                    }
                    """
            ])
        ]
    )
    
    static let standard: ExplicitInternal? = ExplicitInternal()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in access: SwiftAccess) -> [Finding] {
        guard access.level == .internal, isDefault(access) else { return [] }
        
        return [
            Finding(
                access.location,
                "it is internal without the word; take `\(access.modifier.trimmedDescription)` out",
                fix: Fix([TextEdit(path: access.file.path, range: range(of: access), replacement: "")])
            )
        ]
    }
    
    // MARK: - Private
    private func isDefault(_ access: SwiftAccess) -> Bool {
        // The members of an extension have the level that is written on it, and a setter has that of the whole.
        let isInExtension = access.group?.is(ExtensionDeclSyntax.self) == true
        let isDefaultOfGroup = !isInExtension || [nil, .internal].contains(access.groupLevel)
        
        return isDefaultOfGroup && (!access.isSetter || access.levels.allSatisfy { $0.level == .internal })
    }
    
    /// The modifier and the space up to what follows it, which may be a comment.
    private func range(of access: SwiftAccess) -> Range<Int> {
        let range = access.file.range(of: access.modifier)
        let spaces = Set(" \t\r\n".utf8)
        let space = access.file.text.utf8.dropFirst(range.upperBound).prefix(while: spaces.contains)
        
        return range.lowerBound ..< range.upperBound + space.count
    }
}
