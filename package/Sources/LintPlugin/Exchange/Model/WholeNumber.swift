//
//  WholeNumber.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

/// A number of the exchange, which is none below zero.
struct WholeNumber: Codable {
    // MARK: - Property
    let value: Int
    
    // MARK: - Initializer
    init(_ value: Int) {
        self.value = value
    }
    
    init(from decoder: any Decoder) throws {
        value = try decoder.singleValueContainer().decode(Int.self)
        guard value >= 0 else {
            throw DecodingError.dataCorrupted(DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "\(value) is no whole number"
            ))
        }
    }
    
    // MARK: - Public
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
    
    // MARK: - Private
}
