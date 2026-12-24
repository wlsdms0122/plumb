//
//  TypeNames.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

/// The names of types that Swift files write, as far as they tell what a name means.
struct TypeNames {
    // MARK: - Property
    /// Every one declared, at the top or not, generic parameters included.
    var declared: Set<String> = []
    /// Those declared at the top that other files can name.
    var shared: Set<String> = []
    /// Those declared in a type or an extension of it, and its generic parameters, by the name of that type.
    var members: [String: Set<String>] = [:]
    /// What each type that is declared or extended inherits, and what each alias stands for.
    var supertypes: [String: Set<String>] = [:]
    
    // MARK: - Initializer
    // MARK: - Public
    /// These and those of another file.
    mutating func merge(_ other: TypeNames) {
        declared.formUnion(other.declared)
        shared.formUnion(other.shared)
        members.merge(other.members) { $0.union($1) }
        supertypes.merge(other.supertypes) { $0.union($1) }
    }
    
    // MARK: - Private
}
