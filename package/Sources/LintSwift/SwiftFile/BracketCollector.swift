//
//  BracketCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Walks a file for its pairs of brackets. Those in a string literal are part of its text and are left out.
final class BracketCollector: SyntaxVisitor {
    // MARK: - Property
    /// In the order they close, so that one inside another comes before it.
    private(set) var pairs: [BracketPair] = []
    private var openings: [TokenSyntax] = []
    
    // MARK: - Initializer
    init() {
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ node: StringLiteralExprSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }
    
    override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
        switch token.tokenKind {
        case .leftBrace, .leftParen, .leftSquare, .leftAngle:
            openings.append(token)
            
        case .rightBrace, .rightParen, .rightSquare, .rightAngle:
            if let opening = openings.popLast() {
                pairs.append(BracketPair(opening: opening, closing: token))
            }
            
        default:
            break
        }
        
        return .skipChildren
    }
    
    // MARK: - Public
    // MARK: - Private
}
