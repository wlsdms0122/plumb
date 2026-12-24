//
//  SwiftAccess.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// An access level written on a declaration, or on the setter of one. That of an import is none of them.
public struct SwiftAccess: Subject {
    public enum Level: String, Hashable, Sendable {
        case `private`
        case `fileprivate`
        case `internal`
        case package
        case `public`
        case open
    }
    
    // MARK: - Property
    public let level: Level
    /// Whether it is that of the setter alone, as `private(set)` is.
    public let isSetter: Bool
    public let file: SwiftFile
    public let modifier: DeclModifierSyntax
    /// What it is written on.
    public let declaration: DeclSyntax
    
    public var place: Place { file.place }
    public var location: Location { file.location(of: modifier) }
    
    /// The type or the extension that the declaration is a member of.
    public var group: (any DeclGroupSyntax)? {
        var parent = declaration.parent
        while let current = parent, !current.is(CodeBlockItemSyntax.self) {
            if let group = current.asProtocol(DeclGroupSyntax.self) {
                return group
            }
            
            parent = current.parent
        }
        
        return nil
    }
    
    /// Every level written on the same declaration, this one included.
    public var levels: [(level: Level, isSetter: Bool)] {
        Self.levels(of: declaration.asProtocol(WithModifiersSyntax.self)?.modifiers)
    }
    
    /// The level written on the type or the extension around the declaration.
    public var groupLevel: Level? {
        Self.levels(of: group?.modifiers).first?.level
    }
    
    // MARK: - Initializer
    init?(token: TokenSyntax, file: SwiftFile) {
        guard
            let modifier = token.parent?.as(DeclModifierSyntax.self),
            let level = Level(rawValue: modifier.name.text),
            let declaration = modifier.parent?.parent?.as(DeclSyntax.self),
            !declaration.is(ImportDeclSyntax.self)
        else { return nil }
        
        self.level = level
        self.isSetter = modifier.detail != nil
        self.file = file
        self.modifier = modifier
        self.declaration = declaration
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftAccess> {
        ReadResult(subjects: repository.subjects(SwiftFile.self).flatMap { file in
            file.tree.tokens(viewMode: .sourceAccurate).compactMap { SwiftAccess(token: $0, file: file) }
        })
    }
    
    // MARK: - Private
    private static func levels(of modifiers: DeclModifierListSyntax?) -> [(level: Level, isSetter: Bool)] {
        modifiers?.compactMap { modifier in
            Level(rawValue: modifier.name.text).map { ($0, modifier.detail != nil) }
        } ?? []
    }
}
