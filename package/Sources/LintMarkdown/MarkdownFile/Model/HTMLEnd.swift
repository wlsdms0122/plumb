//
//  HTMLEnd.swift
//  LintMarkdown
//
//  Created by JSilver on 12/24/26.
//

/// Where a block of HTML ends.
enum HTMLEnd: Hashable, Sendable {
    /// Before the first blank line.
    case blankLine
    /// With the line that holds the text.
    case text(String)
}
