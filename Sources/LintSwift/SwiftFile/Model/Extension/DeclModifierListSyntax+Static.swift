//
//  DeclModifierListSyntax+Static.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension DeclModifierListSyntax {
    /// Whether what they are written on belongs to the type itself, by `static` or by `class`.
    public var isStatic: Bool {
        contains { [.keyword(.static), .keyword(.class)].contains($0.name.tokenKind) }
    }
}
