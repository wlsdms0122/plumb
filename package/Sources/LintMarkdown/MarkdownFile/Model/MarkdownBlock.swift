//
//  MarkdownBlock.swift
//  LintMarkdown
//
//  Created by JSilver on 12/24/26.
//

/// A stretch of lines that Markdown reads as one thing. The text of a list item or a quote is a block of its own kind.
public struct MarkdownBlock: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// What stands between two `---` or two `+++` at the start of the file.
        case frontMatter
        case heading
        /// The kind of a quote: `[!NOTE]`.
        case alert
        /// A line that opens or closes a container: `::: tip`.
        case containerMark
        case paragraph
        /// Fenced, indented, or a formula between two `$$`.
        case code
        case table
        case html
        /// The addresses that links name: `[name]: address`.
        case definition
        case thematicBreak
    }
    
    // MARK: - Property
    public let kind: Kind
    /// At least one.
    public let lines: [MarkdownLine]
    
    /// Its lines with a space between them.
    public var text: String {
        lines.map(\.text).joined(separator: " ")
    }
    
    // MARK: - Initializer
    init(kind: Kind, lines: [MarkdownLine]) {
        self.kind = kind
        self.lines = lines
    }
    
    // MARK: - Public
    // MARK: - Private
}
