//
//  Style.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The rules someone holds a repository to, and the languages they read it in.
public struct Style: Sendable {
    // MARK: - Property
    public let languages: [any Language]
    public let rules: [any Rule.Type]
    
    // MARK: - Initializer
    public init(languages: [any Language], rules: [any Rule.Type]) {
        self.languages = languages
        self.rules = rules
    }
    
    // MARK: - Public
    public func rule(named name: RuleName) -> (any Rule.Type)? {
        rules.first { $0.description.name == name }
    }
    
    // MARK: - Private
}
