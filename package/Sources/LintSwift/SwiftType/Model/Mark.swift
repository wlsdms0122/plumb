//
//  Mark.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

/// A `// MARK:` comment among the members of a type.
public struct Mark: Hashable, Sendable {
    // MARK: - Property
    /// What it says, the dash before it aside: `Property`.
    public let name: String
    public let line: Int
    
    // MARK: - Initializer
    init(name: String, line: Int) {
        self.name = name
        self.line = line
    }
    
    /// The mark `comment` is, or none where it is another comment.
    init?(comment: String, line: Int) {
        let words = comment.dropFirst(2).split(whereSeparator: \.isWhitespace)
        guard comment.hasPrefix("//"), let first = words.first, first.hasPrefix("MARK:") else { return nil }
        
        let name = ([first.dropFirst(5)] + words.dropFirst()).drop { $0.isEmpty || $0 == "-" }
        self.init(name: name.joined(separator: " "), line: line)
    }
    
    // MARK: - Public
    // MARK: - Private
}
