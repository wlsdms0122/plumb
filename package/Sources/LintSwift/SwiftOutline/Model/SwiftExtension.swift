//
//  SwiftExtension.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// An extension that a Swift file writes.
public struct SwiftExtension: Sendable {
    // MARK: - Property
    /// The name of the type it extends, generic arguments aside: `Element.Frame`, and `Array` for `[Element]`.
    public let typeName: String
    /// The names of the protocols it has the type conform to.
    public let protocols: [String]
    public let file: SwiftFile
    public let declaration: ExtensionDeclSyntax
    
    /// Whether its members are known in its file alone.
    public var isPrivate: Bool { declaration.modifiers.isPrivate }
    
    /// Whether what it adds is there only sometimes: under a `where`, an `#if` or an `@available`.
    public var isConditional: Bool {
        declaration.genericWhereClause != nil
            || declaration.attributes.attribute(named: "available") != nil
            || sequence(first: Syntax(declaration), next: \.parent).contains { $0.is(IfConfigDeclSyntax.self) }
    }
    
    public var location: Location { file.location(of: declaration.extendedType) }
    
    /// The names of types that it writes and does not declare. Of `Element.Frame` it is `Element`.
    public var typeNames: Set<String> {
        typeNames(in: declaration)
    }
    
    /// Those of them that a parameter of its type is held to: `Page` in `[Page]` and in `Element == Page`.
    public var constraintNames: Set<String> {
        let requirements = declaration.genericWhereClause?.requirements.map(\.requirement) ?? []
        
        return requirements.reduce(into: arguments(of: declaration.extendedType)) { names, requirement in
            switch requirement {
            case let .sameTypeRequirement(held): names.formUnion(typeNames(in: held.rightType))
            case let .conformanceRequirement(held): names.formUnion(typeNames(in: held.rightType))
            case .layoutRequirement: break
            }
        }
    }
    
    // MARK: - Initializer
    /// None where what it extends has no name.
    init?(_ declaration: ExtensionDeclSyntax, file: SwiftFile) {
        guard let typeName = declaration.extendedType.name else { return nil }
        
        self.typeName = typeName
        self.protocols = declaration.inheritedTypes
        self.file = file
        self.declaration = declaration
    }
    
    // MARK: - Public
    // MARK: - Private
    /// The names of types that `type` is given: `Page` in `Stack<Page>`, `[Page]` and `Page?`.
    private func arguments(of type: TypeSyntax) -> Set<String> {
        if let type = type.as(ArrayTypeSyntax.self) {
            return typeNames(in: type.element)
        }
        if let type = type.as(DictionaryTypeSyntax.self) {
            return typeNames(in: type.key).union(typeNames(in: type.value))
        }
        if let type = type.as(OptionalTypeSyntax.self) {
            return typeNames(in: type.wrappedType)
        }
        
        let clause = type.as(IdentifierTypeSyntax.self)?.genericArgumentClause
            ?? type.as(MemberTypeSyntax.self)?.genericArgumentClause
        
        return clause.map { typeNames(in: $0) } ?? []
    }
    
    private func typeNames(in node: some SyntaxProtocol) -> Set<String> {
        let collector = TypeReferenceCollector()
        collector.walk(node)
        
        return collector.names
    }
}
