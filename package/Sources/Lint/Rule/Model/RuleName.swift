//
//  RuleName.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a rule is called in a configuration, in a report and on the command line: `folder-kind`.
public struct RuleName: Hashable, Comparable, Sendable, CustomStringConvertible {
    // MARK: - Property
    public let text: String
    
    public var description: String { text }
    
    /// Whether it is words with a `-` between them, each a small letter and then small letters and digits.
    var isValid: Bool {
        text.split(separator: "-", omittingEmptySubsequences: false).allSatisfy { word in
            word.first.map { ("a" ... "z").contains($0) } == true
                && word.allSatisfy { ("a" ... "z").contains($0) || ("0" ... "9").contains($0) }
        }
    }
    
    // MARK: - Initializer
    public init(_ text: String) {
        self.text = text
    }
    
    // MARK: - Public
    public static func < (left: RuleName, right: RuleName) -> Bool {
        left.text.utf8.lexicographicallyPrecedes(right.text.utf8)
    }
    
    // MARK: - Private
}
