//
//  ControlCharacter.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A character that would move the cursor, or show nothing, where it is printed.
public struct ControlCharacter: Hashable, Sendable {
    // MARK: - Property
    private let scalar: UnicodeScalar
    
    /// What a TOML string has for it, the short form where there is one: `\n`, `\u001B`.
    public var escape: String {
        switch scalar {
        case "\u{8}": return "\\b"
        case "\t": return "\\t"
        case "\n": return "\\n"
        case "\u{C}": return "\\f"
        case "\r": return "\\r"
        default: break
        }
        
        let digits = String(scalar.value, radix: 16, uppercase: true)
        
        return "\\u" + String(repeating: "0", count: 4 - digits.count) + digits
    }
    
    // MARK: - Initializer
    /// None where `scalar` is another character.
    public init?(_ scalar: UnicodeScalar) {
        guard scalar.properties.generalCategory == .control else { return nil }
        
        self.scalar = scalar
    }
    
    // MARK: - Public
    // MARK: - Private
}
