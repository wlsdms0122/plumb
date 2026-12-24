//
//  Place.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The name of something in a repository, spelled one way wherever it is written. It is coded as that spelling.
public enum Place: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    case path(Path)
    /// Something in a content other than the working tree: `commit:1a2b3c4`. The word is the content's own, small
    /// letters, digits and `-`. Without a name it is the content as a whole.
    case content(word: String, name: String = "")
    
    // MARK: - Property
    public var text: String {
        switch self {
        case let .path(path): path.text
        case let .content(word, name): "\(word):\(name)"
        }
    }
    
    public var description: String { text }
    
    // MARK: - Initializer
    public init(from decoder: any Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        guard Self.isContent(text), let colon = text.utf8.firstIndex(of: UInt8(ascii: ":")) else {
            self = .path(try Path(from: decoder))
            return
        }
        
        self = .content(word: String(text[..<colon]), name: String(text[text.utf8.index(after: colon)...]))
    }
    
    // MARK: - Public
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
    
    /// By their bytes in UTF-8.
    public static func < (left: Place, right: Place) -> Bool {
        left.text.utf8.lexicographicallyPrecedes(right.text.utf8)
    }
    
    /// Whether it is `path` or something inside it. What is no path is under the root alone.
    public func isUnder(_ path: Path) -> Bool {
        switch self {
        case let .path(own): own.isUnder(path)
        case .content: path == .root
        }
    }
    
    /// Whether `text` begins as the place of a content does, with a word and a `:`.
    static func isContent(_ text: String) -> Bool {
        let letters = UInt8(ascii: "a") ... UInt8(ascii: "z")
        let digits = UInt8(ascii: "0") ... UInt8(ascii: "9")
        let rest = text.utf8.drop { letters.contains($0) || digits.contains($0) || $0 == UInt8(ascii: "-") }
        
        return text.utf8.first.map(letters.contains) == true && rest.first == UInt8(ascii: ":")
    }
    
    // MARK: - Private
}
