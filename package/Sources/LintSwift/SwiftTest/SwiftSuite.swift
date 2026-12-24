//
//  SwiftSuite.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// A suite: a type that the tests declare and that has a test in it, in a type inside it or in an extension of it, or
/// one with the `Suite` attribute of swift-testing.
public struct SwiftSuite: Subject {
    // MARK: - Property
    public let type: SwiftType
    
    public var place: Place { type.place }
    
    // MARK: - Initializer
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftSuite> {
        let table = TypeTable.shared(by: repository)
        let holders = Set(repository.subjects(SwiftTest.self).flatMap { holders(of: $0, by: table) })
        let types = repository.subjects(SwiftType.self).filter { type in
            holders.contains(type.declaration.id) || isMarked(type.declaration)
        }
        
        return ReadResult(subjects: types.map(SwiftSuite.init(type:)))
    }
    
    // MARK: - Private
    /// The declarations of the types that `test` is in. An extension stands for the type it is of, and one of a type
    /// that the tests do not declare for none.
    private static func holders(of test: SwiftTest, by table: TypeTable) -> [SyntaxIdentifier] {
        sequence(first: Syntax(test.function), next: \.parent).compactMap { node in
            guard let written = node.as(ExtensionDeclSyntax.self) else {
                return node.isProtocol(DeclGroupSyntax.self) ? node.id : nil
            }
            guard
                let name = written.extendedType.name,
                let found = table.type(named: name, at: written.extendedType, in: test.file).declaration,
                found.file.path == test.file.path || found.file.root == test.file.root && found.file.isTest
            else { return nil }
            
            return found.node.id
        }
    }
    
    private static func isMarked(_ declaration: DeclSyntax) -> Bool {
        declaration.asProtocol((any WithAttributesSyntax).self)?.attributes.attribute(named: "Suite") != nil
    }
}
