//
//  LineExpression.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// A regular expression that is held against one line at a time.
struct LineExpression {
    // MARK: - Property
    /// As it is written.
    let text: String
    private let regex: Regex<AnyRegexOutput>
    
    // MARK: - Initializer
    /// Throws where `text` is none that `Regex` reads.
    init(_ text: String) throws {
        // The default boundary goes by the words of a language, and has none in `Swift.print`.
        self.regex = try Regex(text).wordBoundaryKind(.simple)
        self.text = text
    }
    
    /// The one that `table` writes under `key`.
    init(under key: String, in table: ValueTable) throws(ValueError) {
        let text = try table.string(key)
        do {
            try self.init(text)
        } catch {
            throw .invalidValue(key: table.path(of: key), reason: "it does not read: \(error)")
        }
    }
    
    // MARK: - Public
    /// Whether it matches some part of `line`, a carriage return at the end aside.
    func matches(_ line: Substring) -> Bool {
        (line.last == "\r" ? line.dropLast() : line).contains(regex)
    }
    
    // MARK: - Private
}
