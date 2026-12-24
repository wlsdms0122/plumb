//
//  SwiftType.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// A type a Swift file declares, nested ones included. An extension declares none.
public struct SwiftType: Subject {
    public enum Kind: Hashable, Sendable {
        case `struct`
        case `class`
        case `enum`
        case actor
        case `protocol`
    }
    
    // MARK: - Property
    /// As its declaration has it in `SourceFile`, without backticks.
    public let name: String
    public let kind: Kind
    public let file: SwiftFile
    public let declaration: DeclSyntax
    public let members: MemberBlockSyntax
    /// The marks among its members, in order. Those of a type in it, or of a function, are not its own.
    public let marks: [Mark]
    
    /// Where its name is written.
    public let location: Location
    
    public var place: Place { file.place }
    
    // MARK: - Initializer
    init(name: TokenSyntax, kind: Kind, file: SwiftFile, declaration: DeclSyntax, members: MemberBlockSyntax) {
        self.name = name.name
        self.kind = kind
        self.file = file
        self.declaration = declaration
        self.members = members
        self.marks = MarkReader(file: file).marks(in: members)
        self.location = file.location(of: name)
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftType> {
        ReadResult(subjects: repository.subjects(SwiftFile.self).flatMap { file in
            let collector = SwiftTypeCollector(file: file)
            collector.walk(file.tree)
            
            return collector.types
        })
    }
    
    // MARK: - Private
}
