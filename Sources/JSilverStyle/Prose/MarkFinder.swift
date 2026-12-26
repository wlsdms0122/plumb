//
//  MarkFinder.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// Finds a mark in the prose of a file.
struct MarkFinder {
    // MARK: - Property
    private let mark: Character
    /// What closes or opens a text in code, so that a mark next to one is a value and not a part of a sentence.
    private let quotes: Set<Character> = ["\"", "'", "`", "/", "|", "[", "]", "\\"]
    
    // MARK: - Initializer
    init(_ mark: Character) {
        self.mark = mark
    }
    
    // MARK: - Public
    /// The lines of `file` with the mark, each once and counted from one.
    func lines(in file: File) -> [Int] {
        // Most files have none, and to look for a scalar is faster than to cut the text into characters.
        guard let text = file.text, mark.unicodeScalars.allSatisfy(text.unicodeScalars.contains) else { return [] }
        
        return file.lines.enumerated().filter { hasMark($0.element) }.map { $0.offset + 1 }
    }
    
    // MARK: - Private
    private func hasMark(_ line: Substring) -> Bool {
        line.indices.contains { index in
            guard line[index] == mark else { return false }
            
            let before = line[..<index]
            let after = line[line.index(after: index)...]
            let isBesideQuote = [before.last, after.first].contains { $0.map(quotes.contains) ?? false }
            
            return !isBesideQuote && !isQuoted(before, after)
        }
    }
    
    /// Whether a mark between `before` and `after` is a text by itself, space aside: the quotation mark before it opens
    /// one and the same mark after it closes that.
    private func isQuoted(_ before: Substring, _ after: Substring) -> Bool {
        guard
            let opening = before.last(where: { !$0.isWhitespace }), ["\"", "'", "`"].contains(opening),
            after.first(where: { !$0.isWhitespace }) == opening
        else { return false }
        
        return !before.count { $0 == opening }.isMultiple(of: 2)
    }
}
