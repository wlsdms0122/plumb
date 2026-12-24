//
//  SwiftKeyword.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftParser

/// A word that Swift reads as its own, so that it is a name only between backticks. `where` is one, and `set`, which
/// means something in a few places alone, is not.
public struct SwiftKeyword: Hashable, Sendable {
    // MARK: - Property
    public let text: String
    
    // MARK: - Initializer
    /// The keyword `text` is, or none where it can be a name as it stands.
    public init?(_ text: String) {
        guard
            !text.isEmpty,
            text.allSatisfy({ $0.isASCII && $0.isLetter }),
            Parser.parse(source: "let \(text) = 1").hasError
        else { return nil }
        
        self.text = text
    }
    
    // MARK: - Public
    // MARK: - Private
}
