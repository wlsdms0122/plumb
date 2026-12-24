//
//  SwiftTest.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftParser
import SwiftSyntax

/// A test: a function with the `Test` attribute of swift-testing.
public struct SwiftTest: Subject {
    // MARK: - Property
    /// The name of the function, without backticks.
    public let name: String
    /// The string its attribute begins with, which a report calls it by. None where the attribute has no string.
    public let title: String?
    public let file: SwiftFile
    public let function: FunctionDeclSyntax
    /// Those in its body.
    public let comments: [Comment]
    
    /// Where its name is written.
    public let location: Location
    
    public var place: Place { file.place }
    
    // MARK: - Initializer
    init?(_ function: FunctionDeclSyntax, in file: SwiftFile) {
        guard let attribute = function.attributes.attribute(named: "Test") else { return nil }
        
        let collector = CommentCollector(file: file)
        if let body = function.body {
            collector.walk(body)
        }
        
        self.name = function.name.name
        self.title = Self.title(in: attribute)
        self.file = file
        self.function = function
        self.comments = collector.comments
        self.location = file.location(of: function.name)
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftTest> {
        ReadResult(subjects: repository.subjects(SwiftFile.self).flatMap { file in
            let collector = SwiftTestCollector(file: file)
            collector.walk(file.tree)
            
            return collector.tests
        })
    }
    
    // MARK: - Private
    private static func title(in attribute: AttributeSyntax) -> String? {
        guard
            case let .argumentList(arguments) = attribute.arguments,
            let first = arguments.first, first.label == nil,
            let literal = first.expression.as(StringLiteralExprSyntax.self)
        else { return nil }
        
        return literal.representedLiteralValue ?? literal.segments.trimmedDescription
    }
}
