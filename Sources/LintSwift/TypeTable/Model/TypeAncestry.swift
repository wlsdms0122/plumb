//
//  TypeAncestry.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

/// The names of all that a type inherits from, by its declaration or an extension of it, one through another.
struct TypeAncestry: Sendable {
    // MARK: - Property
    var names: Set<String> = []
    /// Those of them that the repository does not declare, or declares more than once.
    var outside: Set<String> = []
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
