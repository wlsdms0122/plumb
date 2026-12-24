//
//  AttributeListSyntax+Name.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension AttributeListSyntax {
    /// The attribute called `name`, with the module it is of before it or not: `Test` in `@Test` and `@Testing.Test`.
    public func attribute(named name: String) -> AttributeSyntax? {
        lazy.compactMap { $0.as(AttributeSyntax.self) }.first { attribute in
            let type = attribute.attributeName
            let last = type.as(IdentifierTypeSyntax.self)?.name ?? type.as(MemberTypeSyntax.self)?.name
            
            return last?.name == name
        }
    }
}
