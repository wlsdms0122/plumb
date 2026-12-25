//
//  ReadFailureObject.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// Something that could not be read, as the exchange has it.
struct ReadFailureObject: Codable {
    // MARK: - Property
    let place: Place
    let reason: String
    
    var failure: ReadFailure { ReadFailure(place: place, reason: reason) }
    
    // MARK: - Initializer
    init(_ failure: ReadFailure) {
        place = failure.place
        reason = failure.reason
    }
    
    // MARK: - Public
    // MARK: - Private
}
