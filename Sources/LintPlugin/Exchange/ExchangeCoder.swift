//
//  ExchangeCoder.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Foundation

/// Writes and reads the objects of the exchange.
struct ExchangeCoder {
    // MARK: - Property
    // MARK: - Initializer
    // MARK: - Public
    func data(of object: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        
        return try encoder.encode(object)
    }
    
    func object<Object: Decodable>(_ type: Object.Type, from data: Data) throws -> Object {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch let error as DecodingError {
            throw ExchangeError(error)
        }
    }
    
    // MARK: - Private
}
