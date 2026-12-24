//
//  PublicType.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A public type at the top of a file.
public struct PublicType: Hashable, Sendable {
    // MARK: - Property
    public let name: String
    public let path: Path
    public let line: Int
    /// The public types that its public declarations name, those in its extensions included. Each has to be public for
    /// this one to be.
    public let uses: Set<String>
    /// Whether it is an error, by what it inherits or by its name.
    public let isError: Bool
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
