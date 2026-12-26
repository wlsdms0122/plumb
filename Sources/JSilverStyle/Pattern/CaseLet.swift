//
//  CaseLet.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

struct CaseLet: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "case-let",
        sentence: "A pattern that binds has one `let` or `var`, before the whole of it.",
        reason: "That it binds is said once and first, and what is left reads as the value it matches.",
        limitation: """
            A pattern that also compares with a name, as `.move(let x, limit)` does, is passed over: behind a `let` in \
            front the name would be a new one. So is one that has both `let` and `var`.
            """,
        severity: .error,
        examples: [
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        switch event {
                        case .move(let x, y: let y):
                            print(x, y)
                        case (.key(let key), _):
                            print(key)
                        default:
                            break
                        }
                        if case .some(.resize(let size?)) = event {}
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 2),
                    Location("Sources/App/Page/Page.swift", line: 4),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        switch event {
                        case let .move(x, y: y):
                            print(x, y)
                        case let (.key(key), _):
                            print(key)
                        default:
                            break
                        }
                        if case let .some(.resize(size?)) = event {}
                        """
                ]
            ),
            Example(
                [
                    "Sources/App/Page/Page.swift": """
                        switch event {
                        #if DEBUG
                        case .move(let /* across */ x, let y):
                          print(x)
                        #endif
                        // swiftlint:disable:next all
                        case .key(let key, "\\(name)"):
                          print(key)
                        case .turn(
                          let side
                        ):
                          print(side)
                        default: break
                        }
                        """
                ],
                findings: [
                    Location("Sources/App/Page/Page.swift", line: 3),
                    Location("Sources/App/Page/Page.swift", line: 9)
                ],
                fixed: [
                    "Sources/App/Page/Page.swift": """
                        switch event {
                        #if DEBUG
                        case .move(let /* across */ x, let y):
                          print(x)
                        #endif
                        // swiftlint:disable:next all
                        case .key(let key, "\\(name)"):
                          print(key)
                        case let .turn(
                          side
                        ):
                          print(side)
                        default: break
                        }
                        """
                ]
            ),
            Example([
                "Sources/App/Page/Page.swift": """
                    switch event {
                    case let .move(x, y):
                        print(x, y)
                    case .move(let x, limit), .move(let x, limit + 1):
                        print(x)
                    case .key("a"), .size(Page.width):
                        break
                    }
                    """
            ])
        ]
    )
    
    static let standard: CaseLet? = CaseLet()
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: SwiftFile) -> [Finding] {
        file.nodes(ExpressionPatternSyntax.self).compactMap { pattern in
            let bindings = pattern.tokens(viewMode: .sourceAccurate).filter { token in
                token.parent?.is(ValueBindingPatternSyntax.self) == true
            }
            guard
                let binding = bindings.first,
                bindings.allSatisfy({ $0.tokenKind == binding.tokenKind }),
                pattern.parent?.is(ValueBindingPatternSyntax.self) != true,
                !holdsName(pattern)
            else { return nil }
            
            return Finding(
                file.location(of: pattern),
                "it binds inside the pattern; write one `\(binding.text)` before it, as in `case let .some(value)`",
                fix: fix(of: pattern, bindings: bindings, in: file)
            )
        }
    }
    
    // MARK: - Private
    /// Whether `pattern` has a name that a `let` before it would bind. One that a value is taken of or that is called,
    /// as `Page` is in `Page.width`, stays what it is.
    private func holdsName(_ pattern: ExpressionPatternSyntax) -> Bool {
        pattern.tokens(viewMode: .sourceAccurate).contains { token in
            guard let node = token.parent else { return false }
            if node.is(ClosureExprSyntax.self) {
                return true
            }
            guard let name = node.as(DeclReferenceExprSyntax.self), name.baseName == token else { return false }
            
            let isMember = name.parent?.as(MemberAccessExprSyntax.self)?.declName.id == name.id
            let next = token.nextToken(viewMode: .sourceAccurate)?.tokenKind
            
            return !isMember && ![.period, .leftParen, .leftSquare].contains(next)
        }
    }
    
    private func fix(of pattern: ExpressionPatternSyntax, bindings: [TokenSyntax], in file: SwiftFile) -> Fix? {
        guard bindings.allSatisfy({ $0.trailingTrivia.allSatisfy(\.isSpaceOrTab) }) else { return nil }
        
        let start = file.range(of: pattern).lowerBound
        let word = TextEdit(path: file.path, range: start ..< start, replacement: "\(bindings[0].text) ")
        
        return Fix([word] + bindings.map { binding in
            let range = file.range(of: binding)
            
            return TextEdit(
                path: file.path,
                range: range.lowerBound ..< range.upperBound + binding.trailingTriviaLength.utf8Length,
                replacement: ""
            )
        })
    }
}
