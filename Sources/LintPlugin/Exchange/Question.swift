//
//  Question.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

/// What a command asks a plugin, as one object of the exchange.
enum Question: Codable {
    private enum CodingKeys: CodingKey {
        case version
        case question
    }
    
    private enum Name: String, Codable {
        case describe
        case settings
        case judge
    }
    
    /// Which rules it has.
    case describe
    /// Which settings it does not take.
    case settings(SettingsQuestion)
    /// What its rules find.
    case judge(JudgeQuestion)
    
    // MARK: - Property
    private var name: Name {
        switch self {
        case .describe: .describe
        case .settings: .settings
        case .judge: .judge
        }
    }
    
    // MARK: - Initializer
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        _ = try container.decode(ExchangeVersion.self, forKey: .version)
        
        let name = try container.decode(String.self, forKey: .question)
        self = switch Name(rawValue: name) {
        case .describe:
            .describe
        
        case .settings:
            .settings(try SettingsQuestion(from: decoder))
        
        case .judge:
            .judge(try JudgeQuestion(from: decoder))
        
        case nil:
            throw DecodingError.dataCorruptedError(
                forKey: .question,
                in: container,
                debugDescription: "there is no question `\(name)`"
            )
        }
    }
    
    // MARK: - Public
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(ExchangeVersion(), forKey: .version)
        try container.encode(name, forKey: .question)
        
        switch self {
        case .describe: break
        case let .settings(question): try question.encode(to: encoder)
        case let .judge(question): try question.encode(to: encoder)
        }
    }
    
    // MARK: - Private
}
