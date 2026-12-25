//
//  RuleName.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a rule is called in a configuration, in a report and on the command line: `folder-kind`. It is coded as a
/// string, and only a valid one is decoded.
public struct RuleName: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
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
    
    public init(from decoder: any Decoder) throws {
        let name = RuleName(try decoder.singleValueContainer().decode(String.self))
        guard name.isValid else {
            throw DecodingError.dataCorrupted(DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "`\(name)` is not spelled as the name of a rule is"
            ))
        }
        
        self = name
    }
    
    // MARK: - Public
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
    
    public static func < (left: RuleName, right: RuleName) -> Bool {
        left.text.utf8.lexicographicallyPrecedes(right.text.utf8)
    }
    
    // MARK: - Private
}
