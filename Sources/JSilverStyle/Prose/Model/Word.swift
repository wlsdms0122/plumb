//
//  Word.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

/// A word of a text, without the punctuation around it.
struct Word: Hashable {
    // MARK: - Property
    /// Empty where a quotation stood.
    let text: String
    /// The index of the line it is on.
    let line: Int
    /// Whether a mark after it ends a sentence or a part of one.
    let endsClause: Bool
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
