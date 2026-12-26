//
//  Semicolon.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct Semicolon: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "semicolon",
        sentence: "No statement or declaration has a semicolon after it.",
        reason: """
            The end of the line ends a statement, so a semicolon there says it again. One in the middle of a line puts \
            two statements where one is looked for.
            """,
        limitation: """
            One that keeps two lines apart which Swift would read as one, as before a line that begins with `{`, is \
            passed over.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        let width = 1; // in points
                        func open() {
                            load(); draw()
                        }
                        let close = { stop(); clear() }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 1),
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 5)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        let width = 1 // in points
                        func open() {
                            load()
                            draw()
                        }
                        let close = { stop(); clear() }
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func open() {
                            #if DEBUG
                            load(); /* and then */ draw()
                            load(); draw(); // swiftlint:disable:this all
                            #endif
                            print("\\(run { load(); draw() })"); draw()
                            /* a; b */ load();
                          }
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 5),
                    Location("Sources/App/Page/Page.swift", line: 7),
                    Location("Sources/App/Page/Page.swift", line: 7),
                    Location("Sources/App/Page/Page.swift", line: 8)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        struct Page {
                          func open() {
                            #if DEBUG
                            load(); /* and then */ draw()
                            load()
                            draw() // swiftlint:disable:this all
                            #endif
                            print("\\(run { load(); draw() })")
                            draw()
                            /* a; b */ load()
                          }
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    let text = "a; b" // a; b
                    load();
                    { draw() }()
                    """
            ])
        ]
    )
    
    static let standard: Semicolon? = Semicolon()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.tree.tokens(viewMode: .sourceAccurate).compactMap { semicolon in
            guard semicolon.tokenKind == .semicolon, !isNeeded(semicolon) else { return nil }
            
            guard let next = following(semicolon), file.line(of: next) == file.line(of: semicolon) else {
                return Finding(
                    file.location(of: semicolon),
                    "the line ends the statement; take the semicolon out",
                    fix: Fix([TextEdit(path: file.path, range: file.range(of: semicolon), replacement: "")])
                )
            }
            
            return Finding(
                file.location(of: semicolon),
                "a statement follows on the line; put it on a line of its own and take the semicolon out",
                fix: fix(of: semicolon, before: next, in: file)
            )
        }
    }
    
    // MARK: - Private
    /// The first token of the statement after `semicolon`, or none where it is after the last one.
    private func following(_ semicolon: TokenSyntax) -> TokenSyntax? {
        let next = semicolon.nextToken(viewMode: .sourceAccurate)
        
        return next.flatMap { [.rightBrace, .endOfFile].contains($0.tokenKind) ? nil : $0 }
    }
    
    /// Whether what comes after `semicolon` would go on with what comes before it.
    private func isNeeded(_ semicolon: TokenSyntax) -> Bool {
        guard let next = following(semicolon) else { return false }
        
        let previous = semicolon.previousToken(viewMode: .sourceAccurate)
        
        return previous?.tokenKind == .keyword(.return) || [.leftBrace, .period].contains(next.tokenKind)
    }
    
    /// The line break in place of `semicolon`, where the statement before it begins a line and shows how far in the
    /// next one is.
    private func fix(of semicolon: TokenSyntax, before next: TokenSyntax, in file: SwiftFile) -> Fix? {
        let gap = Gap(before: next, in: file)
        guard let statement = semicolon.parent, file.startsLine(statement), gap.isBlank else { return nil }
        
        let indentation = file.text(in: file.indentationRange(ofLine: file.line(of: statement)))
        
        return Fix([TextEdit(
            path: file.path,
            range: file.range(of: semicolon).lowerBound ..< gap.range.upperBound,
            replacement: file.lineEnding + indentation
        )])
    }
}
