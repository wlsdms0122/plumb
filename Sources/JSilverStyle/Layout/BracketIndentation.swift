//
//  BracketIndentation.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct BracketIndentation: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "bracket-indentation",
        sentence: """
            What brackets hold on lines of its own begins four spaces further in than the line they open on, and the \
            bracket that closes them begins where that line does.
            """,
        reason: "How far in a line begins shows what it is part of, and it can only where one step is always as wide.",
        limitation: """
            A line that goes on with the one before it and what is between `#if` and `#endif` are not looked at, nor \
            is a comment but one right before the bracket that closes, that of a `switch` aside. Nor is what begins on \
            the line of its bracket. A `case` is where its `switch` is or a step further in.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          let sizes = [
                            1,
                            2
                          ]
                            func open() {
                                load(
                                  "a"
                                )
                                }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 8),
                    Location("Sources/App/Page/Page.swift", line: 10)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            let sizes = [
                                1,
                                2
                            ]
                            func open() {
                                load(
                                    "a"
                                )
                            }
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func open() {
                            // swiftlint:disable:next all
                            load("\\(name)")
                            // Later.
                            /* And then
                               once more. */
                          }
                          func close() {
                        #if DEBUG
                            log()
                        #else
                            stop()
                        #endif
                          }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 6),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            func open() {
                                // swiftlint:disable:next all
                                load("\\(name)")
                                // Later.
                                /* And then
                                   once more. */
                            }
                            func close() {
                        #if DEBUG
                              log()
                        #else
                              stop()
                        #endif
                            }
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    func open(_ page: Page) {
                        if let name = page.name,
                           !name.isEmpty {
                            load(name, size: [
                                1,
                                2
                            ])
                        }
                        page.names
                            .filter { name in
                                name != "a"
                            }
                        #if DEBUG
                            log(page)
                        #endif
                        switch page.size {
                        case 1:
                            print(\"""
                              small
                              \""")
                        default: break
                        }
                    }
                    """
            ])
        ]
    )
    
    static let standard: BracketIndentation? = BracketIndentation()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        let guide = IndentationGuide(file: file)
        
        return file.bracketPairs.flatMap { pair -> [Finding] in
            guard
                file.line(of: pair.opening) < file.line(of: pair.closing),
                let outer = guide.outerWidth(of: pair)
            else { return [] }
            
            let labelled = pair.opening.parent?.as(SwitchExprSyntax.self)
            let lines = labelled.map { lines(in: $0, outer: outer, guide: guide) }
                ?? lines(in: pair, outer: outer, of: file, guide: guide)
            let inner = lines
                .filter { file.startsLine($0.node) && !guide.isIndented($0.node, by: $0.width) }
                .map { node, width in
                    let edits = guide.edits(moving: node, to: width)
                    
                    return finding(at: file.line(of: node), width, edits, in: file, guide: guide)
                }
            let comments = labelled == nil ? comments(in: pair, outer: outer, of: file, guide: guide) : []
            guard file.startsLine(pair.closing), !guide.isIndented(pair.closing, by: outer) else {
                return inner + comments
            }
            
            let line = file.line(of: pair.closing)
            // The comments before it are what it closes, and are where that is.
            let edits = labelled == nil
                ? [guide.edit(indenting: line, by: outer)].compactMap(\.self)
                : guide.edits(moving: pair.closing, to: outer)
            
            return inner + comments + [finding(at: line, outer, edits, in: file, guide: guide)]
        }
    }
    
    // MARK: - Private
    private func lines(
        in pair: BracketPair,
        outer: Int,
        of file: SwiftFile,
        guide: IndentationGuide
    ) -> [(node: Syntax, width: Int)] {
        let items = guide.items(in: pair)
        guard let first = items.first, file.startsLine(first) else { return [] }
        
        return items.filter { !guide.isDirective($0) }.map { ($0, outer + IndentationGuide.step) }
    }
    
    /// The comments between the last item in `pair` and the bracket that closes it, where what the pair holds has lines
    /// of its own.
    private func comments(in pair: BracketPair, outer: Int, of file: SwiftFile, guide: IndentationGuide) -> [Finding] {
        guard guide.items(in: pair).first.map(file.startsLine) ?? true else { return [] }
        
        let width = outer + IndentationGuide.step
        
        return guide.comments(before: pair.closing).compactMap { comment in
            let edits = guide.edits(moving: comment, to: width)
            
            return edits.isEmpty ? nil : finding(at: comment.lowerBound, width, edits, in: file, guide: guide)
        }
    }
    
    /// The labels of `node`, which stand as the first of them does, and the statements under each.
    private func lines(in node: SwitchExprSyntax, outer: Int, guide: IndentationGuide) -> [(node: Syntax, width: Int)] {
        let cases = node.cases.compactMap { $0.as(SwitchCaseSyntax.self) }
        guard let first = cases.first else { return [] }
        
        let isStepped = guide.width(of: first) == outer + IndentationGuide.step
        let label = isStepped ? outer + IndentationGuide.step : outer
        
        return cases.flatMap { element in
            let width = guide.width(of: element) + IndentationGuide.step
            
            return [(Syntax(element), label)] + element.statements.compactMap { statement in
                guide.isDirective(statement) ? nil : (Syntax(statement), width)
            }
        }
    }
    
    private func finding(
        at line: Int,
        _ width: Int,
        _ edits: [TextEdit],
        in file: SwiftFile,
        guide: IndentationGuide
    ) -> Finding {
        Finding(
            Location(file.path, line: line),
            "it begins \(guide.width(ofLine: line)) in; begin it with \(width) spaces, as its brackets have it",
            fix: Fix(edits)
        )
    }
}
