//
//  SyntaxProtocol+TypeName.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension SyntaxProtocol {
    /// Whether it is what a function, an accessor or a closure carries out.
    var isBody: Bool {
        [.codeBlock, .accessorBlock, .closureExpr].contains(kind)
    }
    
    /// The name of the type it declares after those of the types around it, `Element.Frame`, or none where it is in a
    /// body.
    var fullTypeName: String? {
        let ancestors = Array(sequence(first: Syntax(self), next: \.parent))
        guard !ancestors.contains(where: \.isBody) else { return nil }
        
        return ancestors.compactMap { node in
            node.as(ExtensionDeclSyntax.self)?.extendedType.name ?? node.asProtocol(NamedDeclSyntax.self)?.name.name
        }.reversed().joined(separator: ".")
    }
    
    /// Whether it, or a type or an extension around it, is private.
    var isKnownInFileAlone: Bool {
        asProtocol(WithModifiersSyntax.self)?.modifiers.isPrivate == true
            || sequence(first: Syntax(self), next: \.parent).contains { node in
                node.asProtocol(DeclGroupSyntax.self)?.modifiers.isPrivate == true
            }
    }
}
