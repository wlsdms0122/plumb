//
//  ValueSyntaxError.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// Why a text is no TOML.
struct ValueSyntaxError: Error, Hashable {
    // MARK: - Property
    let line: Int?
    let reason: String
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
