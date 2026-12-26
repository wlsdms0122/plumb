//
//  SignatureLayout.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct SignatureLayout: Rule {
    /// The parameters of a function, and the tokens from after them to the one its result begins with.
    private struct Signature {
        let parameters: FunctionParameterClauseSyntax
        let ending: [TokenSyntax]
    }
    
    // MARK: - Property
    static let description = RuleDescription(
        name: "signature-layout",
        sentence: """
            A signature that takes more than one line has each parameter on one of its own, and then `)` with all that \
            follows it, as in `) throws -> Page {`.
            """,
        reason: """
            Parameters one under another are read and compared at a glance, and the last line tells what comes back \
            without a search for it.
            """,
        limitation: """
            A signature that is too long for its one line is not found here. One whose line breaks are all inside a \
            parameter is passed over, and a `where` is not looked at.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            init(name: String,
                                 size: Int) {}
                            func open(at place: Int, in book: Book) throws
                                -> Leaf {
                                Leaf()
                            }
                            func turn(
                                to place: Int, // from one
                                in book: Book, by hand: Hand
                            ) {}
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 8)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                            init(
                                name: String,
                                size: Int
                            ) {}
                            func open(
                                at place: Int,
                                in book: Book
                            ) throws -> Leaf {
                                Leaf()
                            }
                            func turn(
                                to place: Int, // from one
                                in book: Book,
                                by hand: Hand
                            ) {}
                        }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          #if DEBUG
                          func open(at place: Int,
                                    in book: Book) throws {}
                          #endif
                          func close(at place: Int = 1, /* and then */
                                     // swiftlint:disable:next all
                                     in book: Book) {}
                          func turn(_ name: String = "\\(Page.name)",
                                    by hand: Hand
                          ) -> Int { 1 }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 6),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          #if DEBUG
                          func open(
                              at place: Int,
                              in book: Book
                          ) throws {}
                          #endif
                          func close(
                              at place: Int = 1, /* and then */
                              // swiftlint:disable:next all
                              in book: Book
                          ) {}
                          func turn(
                              _ name: String = "\\(Page.name)",
                              by hand: Hand
                          ) -> Int { 1 }
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    func open(at place: Int, in book: Book) throws -> Leaf { Leaf() }
                    func close(
                        _ leaf: Leaf
                    ) async -> Bool {
                        true
                    }
                    func turn(_ body: (
                        Leaf,
                        Leaf
                    ) -> Void) {}
                    """
            ])
        ]
    )
    
    static let standard: SignatureLayout? = SignatureLayout()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        signatures(in: file).compactMap { signature in
            let starts = signature.parameters.parameters.compactMap { $0.firstToken(viewMode: .sourceAccurate) }
            let vertical = (starts + [signature.parameters.rightParen]).map { Gap(before: $0, in: file) }
            let flat = signature.ending.map { Gap(before: $0, in: file) }
            guard
                !starts.isEmpty,
                (vertical + flat).contains(where: \.hasLineBreak),
                !vertical.allSatisfy(\.hasLineBreak) || flat.contains(where: \.hasLineBreak)
            else { return nil }
            
            return Finding(
                file.location(of: signature.parameters.leftParen),
                """
                the signature takes more than one line; put each parameter on one of its own, and `)` with all that \
                follows it on the next
                """,
                fix: fix(of: signature, starts: starts, vertical: vertical, flat: flat, in: file)
            )
        }
    }
    
    // MARK: - Private
    private func signatures(in file: SwiftFile) -> [Signature] {
        let functions = file.nodes(FunctionSignatureSyntax.self).map { node in
            Signature(
                parameters: node.parameterClause,
                ending: ending(
                    after: node.parameterClause,
                    through: node.returnClause?.type.firstToken(viewMode: .sourceAccurate)
                        ?? node.effectSpecifiers?.lastToken(viewMode: .sourceAccurate)
                )
            )
        }
        let subscripts = file.nodes(SubscriptDeclSyntax.self).map { node in
            Signature(
                parameters: node.parameterClause,
                ending: ending(
                    after: node.parameterClause,
                    through: node.returnClause.type.firstToken(viewMode: .sourceAccurate)
                )
            )
        }
        
        return functions + subscripts
    }
    
    private func ending(after parameters: FunctionParameterClauseSyntax, through last: TokenSyntax?) -> [TokenSyntax] {
        guard let last else { return [] }
        
        return Array(sequence(first: parameters.rightParen) { token in
            token == last ? nil : token.nextToken(viewMode: .sourceAccurate)
        }.dropFirst())
    }
    
    /// None where a comment is in the way, or a parameter takes lines that would have to move with it.
    private func fix(
        of signature: Signature,
        starts: [TokenSyntax],
        vertical: [Gap],
        flat: [Gap],
        in file: SwiftFile
    ) -> Fix? {
        let parameters = signature.parameters
        guard
            vertical.allSatisfy({ $0.isBlank || $0.hasLineBreak }),
            flat.allSatisfy({ $0.isBlank || !$0.hasLineBreak }),
            parameters.parameters.allSatisfy({ file.line(of: $0) == file.lastLine(of: $0) })
        else { return nil }
        
        let guide = IndentationGuide(file: file)
        let outer = guide.width(of: parameters.leftParen)
        let widths = parameters.parameters.map { _ in outer + IndentationGuide.step } + [outer]
        let edits = zip(vertical, widths).compactMap { gap, width in
            gap.hasLineBreak
                ? guide.edit(indenting: file.line(at: AbsolutePosition(utf8Offset: gap.range.upperBound)), by: width)
                : TextEdit(path: file.path, range: gap.range, replacement: file.lineEnding + guide.spaces(width))
        }
        
        // A comment on a line of its own is about what is below it.
        let comments = zip(starts + [parameters.rightParen], widths).flatMap { token, width in
            guide.comments(before: token).flatMap { guide.edits(moving: $0, to: width) }
        }
        
        return Fix(edits + comments + flat.filter(\.hasLineBreak).map { gap in
            TextEdit(path: file.path, range: gap.range, replacement: " ")
        })
    }
}
