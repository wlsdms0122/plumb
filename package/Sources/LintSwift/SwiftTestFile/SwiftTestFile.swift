//
//  SwiftTestFile.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// A Swift file of the tests, as `SwiftFile` tells them.
public struct SwiftTestFile: Subject {
    // MARK: - Property
    public let file: SwiftFile
    /// Whether a test or a suite is in it, of swift-testing or of XCTest.
    public let hasTests: Bool
    /// Whether a file of its source root has a test, this one or another. A library of helpers for several targets is a
    /// source root without one.
    public let isBesideTests: Bool
    /// What it declares at its top beside tests and suites, between `#if` and `#endif` too.
    public let helpers: [DeclSyntax]
    /// The files of its target that name a type it declares, as far as the text settles which.
    public let users: [Path]
    
    public var place: Place { file.place }
    
    // MARK: - Initializer
    private init(outline: SwiftOutline, suites: Set<SyntaxIdentifier>, isBesideTests: Bool, users: [Path]) {
        self.file = outline.file
        self.hasTests = outline.hasTests
        self.isBesideTests = isBesideTests
        self.helpers = Self.declarations(in: outline.file.tree.statements).filter { declaration in
            !suites.contains(declaration.id)
                && declaration.as(FunctionDeclSyntax.self)?.attributes.attribute(named: "Test") == nil
        }
        self.users = users
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftTestFile> {
        let outlines = repository.subjects(SwiftOutline.self).filter(\.file.isTest)
        let targets = Set(outlines.filter(\.hasTests).compactMap(\.file.root))
        let suites = Set(
            repository.subjects(SwiftSuite.self).map(\.type.declaration.id)
                + repository.subjects(SwiftType.self).filter(\.isTestCase).map(\.declaration.id)
        )
        
        var users: [Path: Set<Path>] = [:]
        for file in repository.subjects(SourceFile.self) where file.root.map(targets.contains) == true {
            for dependency in file.dependencies where dependency.target != file.path {
                users[dependency.target, default: []].insert(file.path)
            }
        }
        
        return ReadResult(subjects: outlines.map { outline in
            SwiftTestFile(
                outline: outline,
                suites: suites,
                isBesideTests: outline.file.root.map(targets.contains) ?? outline.hasTests,
                users: (users[outline.file.path] ?? []).sorted()
            )
        })
    }
    
    // MARK: - Private
    private static func declarations(in statements: CodeBlockItemListSyntax) -> [DeclSyntax] {
        statements.flatMap { statement -> [DeclSyntax] in
            guard
                case let .decl(declaration) = statement.item, !declaration.is(ImportDeclSyntax.self)
            else { return [] }
            guard let condition = declaration.as(IfConfigDeclSyntax.self) else { return [declaration] }
            
            return condition.clauses.flatMap { clause -> [DeclSyntax] in
                guard case let .statements(statements) = clause.elements else { return [] }
                
                return declarations(in: statements)
            }
        }
    }
}
