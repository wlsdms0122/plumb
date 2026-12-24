//
//  OutputLine.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// One line of what a command prints, whatever a name or a text in it holds.
struct OutputLine {
    // MARK: - Property
    /// The control characters are as TOML writes them, and the line feed is at the end.
    let text: String
    
    // MARK: - Initializer
    init(_ text: String) {
        self.text = text.unicodeScalars.map { ControlCharacter($0)?.escape ?? String($0) }.joined() + "\n"
    }
    
    // MARK: - Public
    // MARK: - Private
}
