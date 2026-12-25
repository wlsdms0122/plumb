//
//  Answer.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

/// What a plugin answers, as one object of the exchange: the keys of `Body` and the version beside them.
struct Answer<Body: Codable>: Codable {
    private enum CodingKeys: CodingKey {
        case version
    }
    
    // MARK: - Property
    let body: Body
    
    // MARK: - Initializer
    init(_ body: Body) {
        self.body = body
    }
    
    init(from decoder: any Decoder) throws {
        _ = try decoder.container(keyedBy: CodingKeys.self).decode(ExchangeVersion.self, forKey: .version)
        body = try Body(from: decoder)
    }
    
    // MARK: - Public
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(ExchangeVersion(), forKey: .version)
        try body.encode(to: encoder)
    }
    
    // MARK: - Private
}
