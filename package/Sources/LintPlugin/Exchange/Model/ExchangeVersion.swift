//
//  ExchangeVersion.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

/// The version of the exchange, the number that every object of it has. There is one.
struct ExchangeVersion: Codable {
    // MARK: - Property
    private static let number = 1
    
    // MARK: - Initializer
    init() {}
    
    init(from decoder: any Decoder) throws {
        let number = try decoder.singleValueContainer().decode(Int.self)
        guard number == Self.number else {
            throw DecodingError.dataCorrupted(DecodingError.Context(
                codingPath: decoder.codingPath,
                debugDescription: "it is \(Self.number) and not \(number)"
            ))
        }
    }
    
    // MARK: - Public
    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(Self.number)
    }
    
    // MARK: - Private
}
