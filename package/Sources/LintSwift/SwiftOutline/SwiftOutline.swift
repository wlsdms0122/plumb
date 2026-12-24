//
//  SwiftOutline.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// The types and the extensions a Swift file holds, in the order they are written.
public struct SwiftOutline: Subject {
    // MARK: - Property
    public let file: SwiftFile
    /// The types at the top of the file, `#if` around them or not.
    public let types: [SwiftType]
    /// The types inside of those and of the extensions. Those that a function declares are in neither.
    public let nestedTypes: [SwiftType]
    public let extensions: [SwiftExtension]
    /// Whether a test or a suite is in it, of swift-testing or of XCTest.
    public let hasTests: Bool
    
    public var place: Place { file.place }
    
    /// Whether a program starts in it: it is a `main.swift`, or has at its top something to carry out, as a script has.
    public var isScript: Bool {
        file.path.name == "main.swift" || file.tree.statements.contains { statement in
            switch statement.item {
            case .decl: false
            case .stmt: true
            case let .expr(expression): !expression.is(MacroExpansionExprSyntax.self)
            }
        }
    }
    
    // MARK: - Initializer
    init(file: SwiftFile, types: [SwiftType], extensions: [SwiftExtension], hasTests: Bool) {
        self.file = file
        self.types = types.filter(\.isTopLevel)
        self.nestedTypes = types.filter { $0.fullName != nil && !$0.isTopLevel }
        self.extensions = extensions
        self.hasTests = hasTests
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftOutline> {
        let types = Dictionary(grouping: repository.subjects(SwiftType.self), by: \.file.path)
        let tested = Set(
            repository.subjects(SwiftTest.self).map(\.file.path)
                + repository.subjects(SwiftSuite.self).map(\.type.file.path)
        )
        
        return ReadResult(subjects: repository.subjects(SwiftFile.self).map { file in
            let collector = ExtensionCollector(file: file)
            collector.walk(file.tree)
            
            let own = types[file.path] ?? []
            
            return SwiftOutline(
                file: file,
                types: own,
                extensions: collector.extensions,
                hasTests: tested.contains(file.path) || own.contains(where: \.isTestCase)
            )
        })
    }
    
    // MARK: - Private
}
