//
//  Finding.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A place where the sentence of a rule is false.
public struct Finding: Hashable, Sendable {
    // MARK: - Property
    public let location: Location
    /// What is wrong at this place, and what would be right. One line.
    public let message: String
    public let fix: Fix?
    
    // MARK: - Initializer
    public init(_ location: Location, _ message: String, fix: Fix? = nil) {
        self.location = location
        self.message = message.onOneLine
        self.fix = fix
    }
    
    // MARK: - Public
    // MARK: - Private
}
