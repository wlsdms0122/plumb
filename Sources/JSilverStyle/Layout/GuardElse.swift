//
//  GuardElse.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct GuardElse: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "guard-else",
        sentence: """
            The `else` of a `guard` is on its line where the conditions are, and begins a line under the `guard` where \
            they take more than that one.
            """,
        reason: """
            Behind conditions that take more than one line, an `else` at the end of the last is lost. After those on \
            one line, one that stands alone is a line that says nothing.
            """,
        limitation: "A line is taken to have room for 120 characters, whatever `line-length` is told.",
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        func open(_ name: String?) {
                            guard let name
                            else { return }
                            guard let page = find(name),
                                page.isOpen else { return }
                            guard let leaf = page.leaf(
                                at: 1
                            ) else { return }
                            guard leaf.words.allSatisfy({ word in
                                word.isEmpty
                            }) else { return }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 8),
                    Location("Sources/App/Page/Page.swift", line: 11)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        func open(_ name: String?) {
                            guard let name else { return }
                            guard let page = find(name),
                                page.isOpen
                            else { return }
                            guard let leaf = page.leaf(
                                at: 1
                            )
                            else { return }
                            guard leaf.words.allSatisfy({ word in
                                word.isEmpty
                            })
                            else { return }
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func open(_ name: String?) {
                            #if DEBUG
                            guard let name
                            else { return }
                            #endif
                            guard let name /* it is
                                              open */
                            else { return }
                            guard let name // swiftlint:disable:this all
                            else { return }
                            guard let page = find(name),
                              page.isOpen else { return }
                            guard let text = \"""
                              \\(page)
                              \""", text.isEmpty else { return }
                          }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 9),
                    Location("Sources/App/Page/Page.swift", line: 11),
                    Location("Sources/App/Page/Page.swift", line: 13),
                    Location("Sources/App/Page/Page.swift", line: 16)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func open(_ name: String?) {
                            #if DEBUG
                            guard let name else { return }
                            #endif
                            guard let name /* it is
                                              open */
                            else { return }
                            guard let name // swiftlint:disable:this all
                            else { return }
                            guard let page = find(name),
                              page.isOpen
                            else { return }
                            guard let text = \"""
                              \\(page)
                              \""", text.isEmpty
                            else { return }
                          }
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    func open(_ name: String?) {
                        guard let name, !name.isEmpty else {
                            return
                        }
                        guard
                            let page = find(name)
                        else { return }
                        guard let leaf = page.leaf(
                            at: 1
                        )
                        else { return }
                    }
                    """
            ])
        ]
    )
    
    static let standard: GuardElse? = GuardElse()
    
    /// The most characters a line has with an `else` put behind its conditions.
    private static let widest = 120
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let guide = IndentationGuide(file: file)
        
        return file.nodes(GuardStmtSyntax.self).filter(file.startsLine).compactMap { node in
            let gap = Gap(before: node.elseKeyword, in: file)
            let width = guide.width(of: node)
            let location = file.location(of: node.elseKeyword)
            guard file.line(of: node) < file.lastLine(of: node.conditions) else {
                guard gap.hasLineBreak else { return nil }
                guard fits(node, behind: gap, in: file) else {
                    return Finding(
                        location,
                        "the `else` does not fit behind the conditions; put them on lines of their own above it"
                    )
                }
                
                return Finding(
                    location,
                    "the conditions take one line; put the `else` at the end of it",
                    fix: gap.isBlank ? Fix([TextEdit(path: file.path, range: gap.range, replacement: " ")]) : nil
                )
            }
            
            guard file.startsLine(node.elseKeyword) else {
                let replacement = file.lineEnding + guide.spaces(width)
                
                return Finding(
                    location,
                    "the conditions take more than one line; put the `else` on the next, under the `guard`",
                    fix: gap.isBlank
                        ? Fix([TextEdit(path: file.path, range: gap.range, replacement: replacement)])
                        : nil
                )
            }
            
            return guide.edit(indenting: file.line(of: node.elseKeyword), by: width).map { edit in
                Finding(
                    location,
                    "the `else` stands under its `guard`; begin it with \(width) spaces",
                    fix: Fix([edit])
                )
            }
        }
    }
    
    // MARK: - Private
    /// Whether the line of `node` with its `else` and what is on the line of that would still be read in one look.
    private func fits(_ node: GuardStmtSyntax, behind gap: Gap, in file: SwiftFile) -> Bool {
        let start = file.indentationRange(ofLine: file.line(of: node)).lowerBound
        let line = file.line(of: node.elseKeyword)
        let end = file.line(of: node.body.rightBrace) == line ? node.body.rightBrace : node.body.leftBrace
        let conditions = file.text(in: start ..< gap.range.lowerBound)
        let rest = file.text(in: gap.range.upperBound ..< file.range(of: end).upperBound)
        
        return conditions.count + 1 + rest.count <= Self.widest
    }
}
