//
//  Comment.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// One comment: a block comment, or line comments of one marker on lines that follow each other and hold nothing
/// else. A comment after code is one by itself, and so is one the language reads as a heading.
public struct Comment: Hashable, Sendable {
    public enum Form: Hashable, Sendable {
        /// It ends with its line.
        case line
        /// It ends where it says so.
        case block
    }
    
    // MARK: - Property
    public let form: Form
    /// Whether the language takes it for the documentation of what follows.
    public let isDocumentation: Bool
    /// The line it starts on.
    public let line: Int
    /// Its lines as written, markers included.
    public let lines: [String]
    /// What each of `lines` says, without the markers and the space around it.
    public let texts: [String]
    
    // MARK: - Initializer
    /// - Parameter texts: One for each of `lines`.
    public init(form: Form, isDocumentation: Bool, line: Int, lines: [String], texts: [String]) {
        self.form = form
        self.isDocumentation = isDocumentation
        self.line = line
        self.lines = lines
        self.texts = texts
    }
    
    // MARK: - Public
    // MARK: - Private
}
