//
//  TypeResolution.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

/// What the text of a repository tells of the type that a name means.
enum TypeResolution: Sendable {
    case declared(TypeDeclaration)
    /// The repository declares it more than once, and nothing here tells which is meant.
    case unsettled
    /// The repository does not declare it.
    case outside
    
    // MARK: - Property
    var declaration: TypeDeclaration? {
        guard case let .declared(declaration) = self else { return nil }
        
        return declaration
    }
    
    var isOutside: Bool {
        guard case .outside = self else { return false }
        
        return true
    }
    
    // MARK: - Initializer
    init(_ candidates: [TypeDeclaration]) {
        guard let first = candidates.first else {
            self = .outside
            return
        }
        
        self = candidates.count == 1 ? .declared(first) : .unsettled
    }
    
    // MARK: - Public
    // MARK: - Private
}
