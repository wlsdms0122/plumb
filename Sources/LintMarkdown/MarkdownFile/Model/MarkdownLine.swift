//
//  MarkdownLine.swift
//  LintMarkdown
//
//  Created by JSilver on 12/24/26.
//

/// What one line of a file gives to a block, the markers of the quotes and lists around it and the space aside.
public struct MarkdownLine: Hashable, Sendable {
    // MARK: - Property
    /// Counted from one.
    public let number: Int
    public let text: String
    /// The bytes of `text` in the file.
    public let range: Range<Int>
    /// Whether it asks for the next line to start on a line of its own: by two spaces, a `\` or a `<br>` at its end.
    public let endsInBreak: Bool
    
    // MARK: - Initializer
    init(number: Int, text: String, range: Range<Int>, endsInBreak: Bool) {
        self.number = number
        self.text = text
        self.range = range
        self.endsInBreak = endsInBreak
    }
    
    // MARK: - Public
    // MARK: - Private
}
