//
//  ValueKey.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The key a value of a rule is written under: `max_url_length` for the property `maxURLLength`.
struct ValueKey: Hashable, CodingKey {
    // MARK: - Property
    let stringValue: String
    let intValue: Int?
    
    // MARK: - Initializer
    init(stringValue: String) {
        self.stringValue = stringValue
        self.intValue = nil
    }
    
    /// The place of a value in an array.
    init(intValue: Int) {
        self.stringValue = "\(intValue)"
        self.intValue = intValue
    }
    
    /// None where the name of the property makes no key: it begins with a small letter and goes on with letters and
    /// digits, all of them ASCII.
    init?(property: String) {
        let letters = Array(property.utf8)
        guard
            let first = letters.first, Self.isSmall(first),
            letters.allSatisfy({ Self.isSmall($0) || Self.isCapital($0) || Self.isDigit($0) })
        else { return nil }
        
        var key = ""
        for (index, letter) in letters.enumerated() {
            let character = Character(UnicodeScalar(letter))
            guard Self.isCapital(letter) else {
                key.append(character)
                continue
            }
            
            let isAfterWord = !Self.isCapital(letters[index - 1])
            let isBeforeSmall = letters.dropFirst(index + 1).first.map(Self.isSmall) ?? false
            key += (isAfterWord || isBeforeSmall ? "_" : "") + character.lowercased()
        }
        
        self.init(stringValue: key)
    }
    
    // MARK: - Public
    /// Whether some property makes `key`: it is words with a `_` between them, each a small letter and then small
    /// letters and digits.
    static func isValid(_ key: String) -> Bool {
        key.utf8.split(separator: UInt8(ascii: "_"), omittingEmptySubsequences: false).allSatisfy { word in
            word.first.map(isSmall) == true && word.allSatisfy { isSmall($0) || isDigit($0) }
        }
    }
    
    /// `keys` as one name: `exceptions[0].reason`.
    static func path(_ keys: [any CodingKey]) -> String {
        keys.reduce(into: "") { path, key in
            if let index = key.intValue {
                path += "[\(index)]"
            } else {
                path += path.isEmpty ? key.stringValue : ".\(key.stringValue)"
            }
        }
    }
    
    // MARK: - Private
    private static func isSmall(_ letter: UInt8) -> Bool {
        (UInt8(ascii: "a") ... UInt8(ascii: "z")).contains(letter)
    }
    
    private static func isCapital(_ letter: UInt8) -> Bool {
        (UInt8(ascii: "A") ... UInt8(ascii: "Z")).contains(letter)
    }
    
    private static func isDigit(_ letter: UInt8) -> Bool {
        (UInt8(ascii: "0") ... UInt8(ascii: "9")).contains(letter)
    }
}
