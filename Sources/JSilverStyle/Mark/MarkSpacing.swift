//
//  MarkSpacing.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift

struct MarkSpacing: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "mark-spacing",
        sentence: """
            Between a mark and the next there is nothing at all, or what is under the mark and a blank line after it.
            """,
        reason: """
            Marks that stand together show at a glance that there is nothing between them, and a blank line shows \
            where a part that has something ends.
            """,
        limitation: """
            Two blank lines after a member, and those after the last mark, are not found. A type that has marks for \
            nothing is not looked at.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // MARK: - Property
                            let title: String
                            // MARK: - Initializer

                            // MARK: - Public


                            // MARK: - Private
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 6),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            // MARK: - Property
                            let title: String
                        \("    ")
                            // MARK: - Initializer
                            // MARK: - Public
                            // MARK: - Private
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          // MARK: - Property
                          #if DEBUG
                          let width = 1
                          #endif
                          // MARK: - Initializer

                          /* None. */
                          // MARK: - Public

                          // MARK: - Private
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 9),
                    Location("Sources/App/Page/Page.swift", line: 11)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          // MARK: - Property
                          #if DEBUG
                          let width = 1
                          #endif
                          // MARK: - Initializer

                          /* None. */
                        \("  ")
                          // MARK: - Public
                          // MARK: - Private
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    struct Page {
                        // MARK: - Property

                        let title: String

                        // MARK: - Initializer
                        // Made by the book alone.

                        // MARK: - Public
                        #if DEBUG
                        // MARK: - Private
                        #endif
                    }
                    """,
                "Sources/App/Page/Paging.swift": """
                    protocol Paging {
                        // MARK: - Property
                        var title: String { get }
                        // MARK: - Public
                    }
                    """
            ])
        ]
    )
    
    static let standard: MarkSpacing? = MarkSpacing()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in type: SwiftType) -> [Finding] {
        guard !MarkUse(of: type).isNeedless else { return [] }
        
        return zip(type.marks, type.marks.dropFirst()).compactMap { finding(between: $0, and: $1, in: type.file) }
    }
    
    // MARK: - Private
    private func finding(between mark: Mark, and next: Mark, in file: SwiftFile) -> Finding? {
        guard mark.line + 1 < next.line else { return nil }
        
        let last = file.text(ofLine: next.line - 1)
        let location = Location(file.path, line: next.line)
        let start = file.offset(ofLine: next.line)
        guard !(mark.line + 1 ..< next.line).allSatisfy({ isBlank(file.text(ofLine: $0)) }) else {
            return Finding(
                location,
                "nothing is under `\(mark.name)`; take out the blank line between it and `\(next.name)`",
                fix: Fix([
                    TextEdit(path: file.path, range: file.offset(ofLine: mark.line + 1) ..< start, replacement: "")
                ])
            )
        }
        // A mark is read together with the `#if` right above it.
        guard !isBlank(last), !last.drop(while: \.isWhitespace).hasPrefix("#") else { return nil }
        
        let indentation = file.text(ofLine: next.line).prefix(while: \.isWhitespace)
        
        return Finding(
            location,
            "what is under `\(mark.name)` ends right above `\(next.name)`; put a blank line between them",
            fix: Fix([TextEdit(path: file.path, range: start ..< start, replacement: indentation + file.lineEnding)])
        )
    }
    
    private func isBlank(_ line: String) -> Bool {
        line.allSatisfy(\.isWhitespace)
    }
}
