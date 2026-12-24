//
//  ConformanceKind.swift
//  LintStyle
//
//  Created by JSilver on 12/24/26.
//

/// What it says of a type that it conforms to a protocol, as far as the name of the protocol tells.
enum ConformanceKind {
    /// What the value is: what it is equal to, how it is ordered, written and shown.
    case value
    /// That Swift code can write it as a literal.
    case literal
    case other
    
    // MARK: - Property
    // MARK: - Initializer
    init(_ name: String) {
        switch name {
        case "Equatable", "Hashable", "Comparable", "Codable", "Encodable", "Decodable", "CustomStringConvertible":
            self = .value
            
        case let name where name.hasPrefix("ExpressibleBy") && name.hasSuffix("Literal"):
            self = .literal
            
        case "ExpressibleByStringInterpolation":
            self = .literal
            
        default:
            self = .other
        }
    }
    
    // MARK: - Public
    // MARK: - Private
}
