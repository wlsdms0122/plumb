//
//  StoredVariableReader.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// Tells what is done to the stored variables of a type.
struct StoredVariableReader {
    // MARK: - Property
    private let type: SwiftType
    /// What it inherits from by its declaration or by an extension in its file. For one elsewhere no decoding is made.
    private let protocols: [String]
    /// What is done to names where it is looked for: in the file of the type, or in the whole repository.
    private let change: NameChange
    /// The initializers that give every variable a first value.
    private let initializers: [InitializerDeclSyntax]
    /// Whether what is done to its variables is all in the text: no macro is on it, and no `#if` in it.
    private let isPlain: Bool
    
    // MARK: - Initializer
    init(type: SwiftType, protocols: [String], change: NameChange) {
        self.type = type
        self.protocols = protocols
        self.change = change
        self.initializers = type.memberBlock.members.compactMap { $0.decl.as(InitializerDeclSyntax.self) }
        self.isPlain = type.declaration.asProtocol(WithAttributesSyntax.self)?.attributes.allSatisfy { attribute in
            attribute.as(AttributeSyntax.self)?.attributeName.name.map(["MainActor", "available"].contains) == true
        } == true && !type.memberBlock.members.contains { $0.decl.is(IfConfigDeclSyntax.self) }
    }
    
    // MARK: - Public
    /// Whether something may change `variable` after its first value. An optional without a value has `nil` for that,
    /// so whatever gives it another changes it.
    func isChanged(_ variable: VariableDeclSyntax, named name: String) -> Bool {
        guard isPlain, !change.changed.contains(name), let binding = variable.bindings.first else { return true }
        
        // How many times each initializer gives it a value.
        let assignments = initializers.map { change.initialized[$0.id]?[name] ?? 0 }
        guard binding.initializer == nil else { return assignments.contains { $0 > 0 } }
        guard let type = binding.typeAnnotation?.type, !isOptional(type) else { return true }
        
        return assignments.contains { $0 != 1 }
    }
    
    /// Whether `variable` is written with a value and may begin with another: by decoding, or by the initializer that a
    /// struct has for all its variables.
    func isReplaced(_ variable: VariableDeclSyntax, named name: String) -> Bool {
        guard variable.bindings.first?.initializer != nil, !variable.modifiers.isStatic else { return false }
        guard !isPossiblyDecoded else { return true }
        guard type.kind == .struct, initializers.isEmpty else { return false }
        
        // One that is private is given it in the file alone. Where only its setter is, others may give it too.
        return variable.modifiers.isSetterPrivate && !variable.modifiers.isPrivate || change.labels.contains(name)
    }
    
    // MARK: - Private
    private func isOptional(_ type: TypeSyntax) -> Bool {
        type.name == "Optional" || type.is(ImplicitlyUnwrappedOptionalTypeSyntax.self)
    }
    
    /// Whether decoding may be made for it, which gives a variable with a value another and a constant none.
    private var isPossiblyDecoded: Bool {
        !protocols.allSatisfy {
            ["Sendable", "Equatable", "Hashable", "Comparable", "Error", "CustomStringConvertible"].contains($0)
        }
    }
}
