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
    
    /// How the text that a type is coded as calls its stored properties.
    public enum Coding: Hashable, Sendable {
        /// By their names.
        case names
        /// By the cases of its `CodingKeys`, which can give a property another name.
        case keys
    }
    
    // MARK: - Property
    /// As its declaration has it in `SourceFile`, without backticks.
    public let name: String
    /// Its name after those of the types around it: `Element.Frame`. One that a function declares has none.
    public let fullName: String?
    /// The names of the protocols and of the class that its declaration has it inherit from.
    public let inheritedTypes: [String]
    /// The names of all that it inherits from, by its declaration or by an extension of it, one through another.
    public let ancestors: Set<String>
    /// Those of them that the repository does not declare, or declares more than once.
    let outsideAncestors: Set<String>
    /// None where it is not coded.
    public let coding: Coding?
    /// Whether it, or a type around it, is known in its file alone.
    public let isPrivate: Bool
    public let kind: Kind
    public let file: SwiftFile
    public let declaration: DeclSyntax
    /// What is between its braces, as it is written. The members are `ownMembers`, and they reach into an `#if`.
    public let memberBlock: MemberBlockSyntax
    /// The marks among its members, in order. Those of a type in it, or of a function, are not its own.
    public let marks: [Mark]
    /// What it declares in its own body, in order. The members of a type in it are not its own.
    public let ownMembers: [SwiftMember]
    
    /// Where its name is written.
    public let location: Location
    
    public var place: Place { file.place }
    
    /// Whether it is an error, by what it inherits from or by its name.
    public var isError: Bool {
        name.hasSuffix("Error") || ancestors.contains { $0.hasSuffix("Error") }
    }
    
    /// Whether its methods are tests of XCTest, by their names.
    public var isTestCase: Bool { ancestors.contains("XCTestCase") }
    
    /// The names of types that its declaration writes and does not declare. Of `Element.Frame` it is `Element`.
    public var typeNames: Set<String> { references.names }
    
    /// The names of types that its declaration declares: those in it, and its parameters.
    public var declaredTypeNames: Set<String> { references.declared }
    
    /// Whether it is in no other declaration.
    public var isTopLevel: Bool { declaration.isTopLevel }
    
    private var references: TypeReferenceCollector {
        let collector = TypeReferenceCollector()
        collector.walk(declaration)
        
        return collector
    }
    
    // MARK: - Initializer
    init(
        name: TokenSyntax,
        kind: Kind,
        file: SwiftFile,
        declaration: DeclSyntax,
        memberBlock: MemberBlockSyntax,
        table: TypeTable
    ) {
        let ancestry = table.ancestry(of: declaration, in: file)
        
        self.fullName = declaration.fullTypeName
        self.isPrivate = declaration.isKnownInFileAlone
        self.inheritedTypes = declaration.asProtocol(DeclGroupSyntax.self)?.inheritedTypes ?? []
        self.ancestors = ancestry.names
        self.outsideAncestors = ancestry.outside
        self.coding = ancestry.names.isDisjoint(with: ["Codable", "Encodable", "Decodable"])
            ? nil
            : table.hasMember("CodingKeys", in: declaration, of: file) ? .keys : .names
        self.name = name.name
        self.kind = kind
        self.file = file
        self.declaration = declaration
        self.memberBlock = memberBlock
        self.marks = MarkReader(file: file).marks(in: memberBlock)
        self.ownMembers = MemberReader(file: file, marks: marks, isTestCase: ancestry.names.contains("XCTestCase"))
            .members(in: memberBlock.members)
        self.location = file.location(of: name)
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftType> {
        let table = TypeTable.shared(by: repository)
        
        return ReadResult(subjects: repository.subjects(SwiftFile.self).flatMap { file in
            let collector = SwiftTypeCollector(file: file, table: table)
            collector.walk(file.tree)
            
            return collector.types
        })
    }
    
    // MARK: - Private
}
