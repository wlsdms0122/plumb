//
//  TypeSyntax+Name.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension TypeSyntax {
    /// The name it goes by, attributes and generic arguments aside: `Element.Frame`, `Array` for `[Element]`, and
    /// `Error` for `Swift.Error`. One that no declaration has, as that of a function, has none.
    public var name: String? {
        if let type = self.as(IdentifierTypeSyntax.self) {
            return type.name.name
        }
        if let type = self.as(MemberTypeSyntax.self) {
            return type.baseType.name.map { $0 == "Swift" ? type.name.name : "\($0).\(type.name.name)" }
        }
        if let type = self.as(AttributedTypeSyntax.self) {
            return type.baseType.name
        }
        
        return switch kind {
        case .arrayType: "Array"
        case .dictionaryType: "Dictionary"
        case .optionalType: "Optional"
        default: nil
        }
    }
    
    /// The names of the types it is composed of with `&`, or its own.
    public var names: [String] {
        guard let composition = self.as(CompositionTypeSyntax.self) else { return [name].compactMap(\.self) }
        
        return composition.elements.flatMap(\.type.names)
    }
}
