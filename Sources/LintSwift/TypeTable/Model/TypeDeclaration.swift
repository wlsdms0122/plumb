//
//  TypeDeclaration.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import SwiftSyntax

/// A place where a Swift file gives a name to a type.
struct TypeDeclaration: Sendable {
    enum Kind: Hashable, Sendable {
        case nominal
        case alias
        /// A generic parameter or an associated type, which stands for a type that is told elsewhere.
        case parameter
    }
    
    // MARK: - Property
    let name: String
    /// Its name after those of the types around it: `Element.Frame`. One that a function declares has none.
    let fullName: String?
    let kind: Kind
    let node: Syntax
    let file: SwiftFile
    /// Whether it, or a type around it, is known in its file alone.
    let isPrivate: Bool
    /// The bytes of its file where the name by itself can mean it.
    let scope: Range<Int>
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
