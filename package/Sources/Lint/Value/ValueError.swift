//
//  ValueError.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// How a document differs from the form it is read in. A key is named by the way to it: `rules.comment-length.limit`.
enum ValueError: Error, Hashable, CustomStringConvertible {
    case keyNotFound(String)
    /// The form has no such key.
    case unknownKey(String)
    case invalidValue(key: String, reason: String)
    
    // MARK: - Property
    var description: String {
        switch self {
        case let .keyNotFound(key): "`\(key)` is missing"
        case let .unknownKey(key): "there is no key `\(key)`"
        case let .invalidValue(key, reason): "`\(key)`: \(reason)"
        }
    }
    
    // MARK: - Initializer
    /// `error` as thrown by a type that makes itself from the value at `key`.
    init(_ error: any Error, at key: String) {
        switch error {
        case let error as ValueError:
            self = error
            
        case let DecodingError.dataCorrupted(context), let DecodingError.typeMismatch(_, context):
            self = .invalidValue(key: ValueKey.path(context.codingPath), reason: context.debugDescription)
            
        default:
            self = .invalidValue(key: key, reason: String(describing: error))
        }
    }
    
    // MARK: - Public
    // MARK: - Private
}
