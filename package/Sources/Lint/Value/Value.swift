//
//  Value.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a TOML document holds under a key.
enum Value: Hashable, Sendable {
    case string(String)
    case integer(Int)
    case float(Double)
    case boolean(Bool)
    case array([Value])
    case table([String: Value])
    /// A date or a time, by what TOML calls it. Nothing in a configuration takes one.
    case moment(String)
    
    // MARK: - Property
    /// What TOML calls its type.
    var type: String {
        switch self {
        case .string: "string"
        case .integer: "integer"
        case .float: "float"
        case .boolean: "boolean"
        case .array: "array"
        case .table: "table"
        case let .moment(type): type
        }
    }
    
    /// How TOML writes it, on one line.
    var text: String {
        switch self {
        case let .string(string):
            "\"\(string.unicodeScalars.map(escaped).joined())\""
        
        case let .integer(integer):
            "\(integer)"
        
        case let .float(float):
            "\(float)"
        
        case let .boolean(boolean):
            "\(boolean)"
        
        case let .array(elements):
            "[\(elements.map(\.text).joined(separator: ", "))]"
        
        case let .table(entries):
            entries.isEmpty ? "{}" : "{ \(entries.sorted { $0.key < $1.key }.map(entry).joined(separator: ", ")) }"
        
        case let .moment(type):
            type
        }
    }
    
    // MARK: - Initializer
    // MARK: - Public
    /// The way from `key`, which it stands under, to a date or a time in it, or none where it has none.
    func momentKey(under key: String) -> String? {
        switch self {
        case .moment:
            key
        
        case let .array(elements):
            elements.enumerated().lazy.compactMap { $0.element.momentKey(under: "\(key)[\($0.offset)]") }.first
        
        case let .table(entries):
            entries.sorted { $0.key < $1.key }.lazy.compactMap { $0.value.momentKey(under: "\(key).\($0.key)") }.first
        
        case .string, .integer, .float, .boolean:
            nil
        }
    }
    
    // MARK: - Private
    private func entry(_ key: String, _ value: Value) -> String {
        let isBare = !key.isEmpty && key.utf8.allSatisfy { letter in
            UnicodeScalar(letter).properties.isAlphabetic && letter < 0x80
                || (UInt8(ascii: "0") ... UInt8(ascii: "9")).contains(letter)
                || [UInt8(ascii: "-"), UInt8(ascii: "_")].contains(letter)
        }
        
        return "\(isBare ? key : Value.string(key).text) = \(value.text)"
    }
    
    private func escaped(_ scalar: UnicodeScalar) -> String {
        switch scalar {
        case "\"": "\\\""
        case "\\": "\\\\"
        default: ControlCharacter(scalar)?.escape ?? String(scalar)
        }
    }
}
