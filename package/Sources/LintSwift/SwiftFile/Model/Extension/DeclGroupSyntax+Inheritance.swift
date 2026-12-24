//
//  DeclGroupSyntax+Inheritance.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension DeclGroupSyntax {
    /// The names of what it inherits from, as `TypeSyntax.names` has them, in the order they are written.
    var inheritedTypes: [String] {
        inheritanceClause?.inheritedTypes.flatMap(\.type.names) ?? []
    }
}
