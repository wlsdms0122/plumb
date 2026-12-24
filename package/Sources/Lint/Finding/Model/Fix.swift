//
//  Fix.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// The edits that make a finding go away, one or more of the file its subject is. They are written together or not at
/// all.
///
/// A finding has one where its rule is an error, one text alone is right, and that file alone shows which.
public struct Fix: Hashable, Sendable {
    // MARK: - Property
    /// In the order of their places. No two share a byte or an end.
    public let edits: [TextEdit]
    
    // MARK: - Initializer
    public init(_ edits: [TextEdit]) {
        self.edits = edits.sorted()
    }
    
    // MARK: - Public
    // MARK: - Private
}
