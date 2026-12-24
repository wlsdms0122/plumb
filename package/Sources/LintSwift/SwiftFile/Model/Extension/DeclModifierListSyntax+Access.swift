//
//  DeclModifierListSyntax+Access.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

extension DeclModifierListSyntax {
    /// Whether what they are on is known in its file alone.
    public var isPrivate: Bool {
        contains { $0.detail == nil && [.keyword(.private), .keyword(.fileprivate)].contains($0.name.tokenKind) }
    }
    
    /// Whether what they are on is changed in its file alone.
    public var isSetterPrivate: Bool {
        contains { [.keyword(.private), .keyword(.fileprivate)].contains($0.name.tokenKind) }
    }
    
    /// Whether what they are on is known outside its module.
    public var isPublic: Bool {
        contains { $0.detail == nil && [.keyword(.public), .keyword(.open)].contains($0.name.tokenKind) }
    }
}
