//
//  BracketPair.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// A bracket that opens and the one that closes it: braces, parentheses, square brackets or the angles of generics.
public struct BracketPair: Sendable {
    // MARK: - Property
    public let opening: TokenSyntax
    public let closing: TokenSyntax
    
    // MARK: - Initializer
    // MARK: - Public
    /// Whether `offset`, in the bytes of the file, is between the two.
    public func contains(_ offset: Int) -> Bool {
        opening.endPositionBeforeTrailingTrivia.utf8Offset <= offset
            && offset <= closing.positionAfterSkippingLeadingTrivia.utf8Offset
    }
    
    // MARK: - Private
}
