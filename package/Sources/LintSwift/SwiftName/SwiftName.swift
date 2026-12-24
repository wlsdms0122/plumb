//
//  SwiftName.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// A name a Swift file introduces. An extension introduces none.
public struct SwiftName: Subject {
    public enum Kind: String, Hashable, Sendable {
        case `struct`
        case `class`
        case `enum`
        case actor
        case `protocol`
        case `typealias`
        case `associatedtype`
        case genericParameter = "generic parameter"
        case `func`
        case macro
        case `case`
        case `let`
        case `var`
        case parameter
    }
    
    /// What a member is written in: a type, or an extension of it.
    public struct Owner: Hashable, Sendable {
        public let name: String
        /// The names of what it is said to inherit from there.
        public let inheritedTypes: [String]
        
        /// The words of its name, in small letters.
        public var words: [String] { NameSplitter().words(in: name) }
    }
    
    // MARK: - Property
    /// Without the backticks a keyword is written in.
    public let text: String
    public let kind: Kind
    public let file: SwiftFile
    public let token: TokenSyntax
    /// Where it is a member or a part of its signature, and none where it is at the top or in a body.
    public let owner: Owner?
    /// The names of what the type it is the name of inherits from. That of anything else has none.
    public let inheritedTypes: [String]
    /// Whether it is what an override is called or one of its labels, which the class above has chosen.
    public let isInherited: Bool
    /// The type that it is a member of, where that is what declares it.
    private let type: SwiftType?
    
    /// The words it is made of, in small letters: `max`, `url` and `length` for `maxURLLength`.
    public var words: [String] { NameSplitter().words(in: text) }
    
    /// Whether it is a key of what is coded: a case of an enumeration that says it is a `CodingKey`, or a stored
    /// property of a type that is coded by the names of those.
    public var isCodingKey: Bool {
        kind == .case && owner?.inheritedTypes.contains("CodingKey") == true
            || isStoredProperty && type?.coding == .names
    }
    
    /// Whether it is a stored property that a case of `CodingKeys` can give another name in what is coded.
    public var hasCodingKey: Bool {
        isStoredProperty && type?.coding == .keys
    }
    
    public var isErrorCase: Bool {
        kind == .case && type?.isError == true
    }
    
    public var place: Place { file.place }
    public var location: Location { file.location(of: token) }
    
    // MARK: - Initializer
    init(token: TokenSyntax, kind: Kind, file: SwiftFile, owner: Owner?, type: SwiftType?, isInherited: Bool) {
        self.text = token.name
        self.kind = kind
        self.file = file
        self.token = token
        self.owner = owner
        self.type = type
        self.inheritedTypes = token.parent?.asProtocol(DeclGroupSyntax.self)?.inheritedTypes ?? []
        self.isInherited = isInherited
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftName> {
        let types = Dictionary(
            repository.subjects(SwiftType.self).map { ($0.declaration.id, $0) }
        ) { first, _ in first }
        
        return ReadResult(subjects: repository.subjects(SwiftFile.self).flatMap { file in
            let collector = SwiftNameCollector(file: file, types: types)
            collector.walk(file.tree)
            
            return collector.names
        })
    }
    
    // MARK: - Private
    private var isStoredProperty: Bool {
        guard
            let binding = token.parent?.parent?.as(PatternBindingSyntax.self),
            let variable = binding.parent?.parent?.as(VariableDeclSyntax.self),
            variable.parent?.is(MemberBlockItemSyntax.self) == true
        else { return false }
        
        return !variable.modifiers.isStatic && variable.storedBindings.contains { $0.id == binding.id }
    }
}
