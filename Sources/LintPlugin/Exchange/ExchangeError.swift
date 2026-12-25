//
//  ExchangeError.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

/// How a text differs from the object of the exchange it stands for. A key is named by the way to it:
/// `rules[0].findings[2].place`.
enum ExchangeError: Error, Hashable, CustomStringConvertible {
    /// It is no JSON, or JSON of something other than an object.
    case objectRequired
    case keyNotFound(String)
    case invalidValue(key: String, reason: String)
    
    // MARK: - Property
    var description: String {
        switch self {
        case .objectRequired: "it is no JSON object"
        case let .keyNotFound(key): "`\(key)` is missing"
        case let .invalidValue(key, reason): "`\(key)`: \(reason)"
        }
    }
    
    // MARK: - Initializer
    init(_ error: DecodingError) {
        switch error {
        case let .keyNotFound(key, context):
            self = .keyNotFound(Self.name(of: context.codingPath + [key]))
        
        case let .valueNotFound(_, context):
            self = .keyNotFound(Self.name(of: context.codingPath))
        
        case let .typeMismatch(_, context), let .dataCorrupted(context):
            self = context.codingPath.isEmpty
                ? .objectRequired
                : .invalidValue(key: Self.name(of: context.codingPath), reason: context.debugDescription)
        
        @unknown default:
            self = .objectRequired
        }
    }
    
    // MARK: - Public
    // MARK: - Private
    private static func name(of path: [any CodingKey]) -> String {
        path.reduce(into: "") { name, key in
            if let index = key.intValue {
                name += "[\(index)]"
            } else {
                name += name.isEmpty ? key.stringValue : ".\(key.stringValue)"
            }
        }
    }
}
