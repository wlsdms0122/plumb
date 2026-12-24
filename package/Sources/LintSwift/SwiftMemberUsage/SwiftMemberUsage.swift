//
//  SwiftMemberUsage.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// What the repository does with the name of a function or of a property that a type declares.
///
/// A name is not followed to what it means: where two things have one, what is done to either is taken for done to
/// both. The members of a protocol, those between `#if` and `#endif` and those with an attribute are not given.
public struct SwiftMemberUsage: Subject {
    // MARK: - Property
    /// The protocols of the standard library whose requirements are met by the compiler or by members that have the
    /// names in `knownRequirements`, and the types an enumeration has its raw values of.
    private static let knownTypes: Set<String> = [
        "Sendable", "Equatable", "Hashable", "Comparable", "Codable", "Encodable", "Decodable", "Error",
        "CustomStringConvertible", "CustomDebugStringConvertible", "CaseIterable", "Identifiable", "RawRepresentable",
        "CodingKey", "AnyObject", "String", "Int", "Character", "Double", "UInt8", "UInt16", "UInt32", "UInt64"
    ]
    private static let knownRequirements: Set<String> = [
        "hash", "hashValue", "encode", "description", "debugDescription", "allCases", "id", "rawValue", "stringValue",
        "intValue"
    ]
    
    public let name: String
    public let type: SwiftType
    public let member: SwiftMember
    /// Where the name is declared.
    public let location: Location
    /// Whether the name is written in the type, or in an extension of it in the same file, beside where it is declared.
    public let isNamedInside: Bool
    /// Whether the name is written anywhere else in the repository.
    public let isNamedOutside: Bool
    /// Whether it is a stored variable that the repository may change after its first value. For one with a private
    /// setter its file alone is looked at.
    public let isChanged: Bool
    /// Whether it is a stored variable that may be given another first value in place of the one it is written with.
    public let isReplaced: Bool
    
    public var place: Place { type.place }
    
    /// Whether something the repository does not declare, and the type inherits from, may be what asks for the member.
    public var isPossibleRequirement: Bool {
        !type.outsideAncestors.isSubset(of: Self.knownTypes)
            || !type.ancestors.isEmpty && Self.knownRequirements.contains(name)
    }
    
    // MARK: - Initializer
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftMemberUsage> {
        let changes = Dictionary(uniqueKeysWithValues: repository.subjects(NameChange.self).map { ($0.file.path, $0) })
        var everyChange = changes.values.first
        for change in changes.values {
            everyChange?.merge(change)
        }
        var names = NameCount()
        for file in repository.subjects(SwiftFile.self) {
            names.add(file.tree)
        }
        
        return ReadResult(subjects: repository.subjects(SwiftDeclaration.self).flatMap { declaration in
            guard
                let type = declaration.type, type.kind != .protocol,
                let own = changes[type.file.path], let everyChange
            else { return [SwiftMemberUsage]() }
            
            return usages(of: declaration, type: type, names: names, inFile: own, inRepository: everyChange)
        })
    }
    
    // MARK: - Private
    private static func usages(
        of declaration: SwiftDeclaration,
        type: SwiftType,
        names: NameCount,
        inFile: NameChange,
        inRepository: NameChange
    ) -> [SwiftMemberUsage] {
        let near = declaration.extensions.filter { $0.file.path == type.file.path }
        var ownNames = NameCount()
        ownNames.add(type.declaration)
        for written in near {
            ownNames.add(written.declaration)
        }
        let protocols = type.inheritedTypes + near.flatMap(\.protocols)
        let reader = StoredVariableReader(type: type, protocols: protocols, change: inRepository)
        let privateReader = StoredVariableReader(type: type, protocols: protocols, change: inFile)
        
        return type.ownMembers.compactMap { member in
            guard !member.isConditional, member.attributes.isEmpty, let name = member.name else { return nil }
            
            let variable = member.declaration.as(VariableDeclSyntax.self).flatMap { variable in
                member.kind == .storedProperty && variable.bindingSpecifier.tokenKind == .keyword(.var) ? variable : nil
            }
            let reader = member.modifiers.isSetterPrivate ? privateReader : reader
            
            return SwiftMemberUsage(
                name: name.name,
                type: type,
                member: member,
                location: type.file.location(of: name),
                isNamedInside: ownNames[name.name] > 1,
                isNamedOutside: names[name.name] > ownNames[name.name],
                isChanged: variable.map { reader.isChanged($0, named: name.name) } ?? false,
                isReplaced: variable.map { reader.isReplaced($0, named: name.name) } ?? false
            )
        }
    }
}
