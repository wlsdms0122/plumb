//
//  LineExpression.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// A regular expression that is held against one line at a time.
struct LineExpression {
    // MARK: - Property
    private let regex: Regex<AnyRegexOutput>
    
    // MARK: - Initializer
    /// Throws where `text` is none that `Regex` reads.
    init(_ text: String) throws {
        // The default boundary goes by the words of a language, and has none in `Swift.print`.
        regex = try Regex(text).wordBoundaryKind(.simple)
    }
    
    // MARK: - Public
    /// Whether it matches some part of `line`, a carriage return at the end aside.
    func matches(_ line: Substring) -> Bool {
        (line.last == "\r" ? line.dropLast() : line).contains(regex)
    }
    
    // MARK: - Private
}
