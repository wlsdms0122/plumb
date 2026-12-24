//
//  SwiftString.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// A string literal of a Swift file and what it is handed to.
public struct SwiftString: Subject {
    /// The place of a literal that is by itself one argument of a call, an attribute or a macro.
    public struct Argument: Hashable, Sendable {
        /// What is called, as written without its marker: `Issue.record`, `Test`, `expect`.
        public let callee: String
        public let label: String?
        /// Counted from zero, trailing closures aside.
        public let index: Int
    }
    
    // MARK: - Property
    public let file: SwiftFile
    public let literal: StringLiteralExprSyntax
    /// What is written between the quotes, without the interpolations. Escapes are as written.
    public let text: String
    /// Where it is handed to something, or none where it is a part of something else.
    public let argument: Argument?
    
    public var place: Place { file.place }
    
    // MARK: - Initializer
    init(file: SwiftFile, literal: StringLiteralExprSyntax) {
        self.file = file
        self.literal = literal
        self.text = literal.segments.map { segment in
            segment.as(StringSegmentSyntax.self)?.content.text ?? " "
        }.joined()
        self.argument = Self.argument(of: literal)
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftString> {
        ReadResult(subjects: repository.subjects(SwiftFile.self).flatMap { file in
            let collector = StringCollector(file: file)
            collector.walk(file.tree)
            
            return collector.strings
        })
    }
    
    // MARK: - Private
    private static func argument(of literal: StringLiteralExprSyntax) -> Argument? {
        guard
            let element = literal.parent?.as(LabeledExprSyntax.self),
            let list = element.parent?.as(LabeledExprListSyntax.self),
            let index = Array(list).firstIndex(where: { $0.id == element.id }),
            let callee = list.parent.flatMap(callee)
        else { return nil }
        
        return Argument(callee: callee, label: element.label?.name, index: index)
    }
    
    private static func callee(of node: Syntax) -> String? {
        if let call = node.as(FunctionCallExprSyntax.self) {
            return call.calledExpression.trimmedDescription
        }
        if let attribute = node.as(AttributeSyntax.self) {
            return attribute.attributeName.trimmedDescription
        }
        if let macro = node.as(MacroExpansionExprSyntax.self) {
            return macro.macroName.name
        }
        
        return node.as(MacroExpansionDeclSyntax.self)?.macroName.name
    }
}
