//
//  SwiftComment.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftParser
import SwiftSyntax

/// A comment of a Swift file and what it stands above.
public struct SwiftComment: Subject {
    public enum Placement: Sendable {
        /// Right above a declaration, or above other comments that are. A local one is in the body of a function.
        case declaration(DeclSyntax, isLocal: Bool)
        /// Where Swift does not say whether it is about a declaration: a blank line away from one, among its
        /// attributes, or above an extension, a parameter or an `#if`.
        case unsettled
        /// Above or after code that declares nothing.
        case elsewhere
    }
    
    // MARK: - Property
    public let file: SwiftFile
    public let comment: Comment
    public let placement: Placement
    /// Whether the declaration it stands above has a documentation comment, this one or another.
    public let isDocumented: Bool
    /// The offset in the file that each of its markers starts at: one for each line, or the one of a block.
    public let starts: [Int]
    
    public var place: Place { file.place }
    
    /// Whether what it says is Swift that calls or assigns something, as code that was taken out is.
    public var isCode: Bool {
        let tree = Parser.parse(source: comment.texts.joined(separator: "\n"))
        guard !tree.hasError, !tree.statements.isEmpty else { return false }
        
        return tree.statements.allSatisfy { statement in
            guard case let .expr(expression) = statement.item else { return false }
            
            let parts = expression.as(SequenceExprSyntax.self)?.elements ?? []
            
            return expression.is(FunctionCallExprSyntax.self) || parts.contains { $0.is(AssignmentExprSyntax.self) }
        }
    }
    
    // MARK: - Initializer
    init(file: SwiftFile, comment: Comment, placement: Placement, isDocumented: Bool, starts: [Int]) {
        self.file = file
        self.comment = comment
        self.placement = placement
        self.isDocumented = isDocumented
        self.starts = starts
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftComment> {
        ReadResult(subjects: repository.subjects(SwiftFile.self).flatMap { file in
            let collector = CommentCollector(file: file)
            collector.walk(file.tree)
            
            return comments(in: file, from: collector.entries)
        })
    }
    
    // MARK: - Private
    private static func comments(in file: SwiftFile, from entries: [CommentCollector.Entry]) -> [SwiftComment] {
        let placements = PlacementFinder().placements(of: entries, in: file)
        // The tokens that a documented declaration starts with.
        let documented = Set(zip(entries, placements).compactMap { entry, placement in
            if case .declaration = placement, entry.comment.isDocumentation {
                return entry.token?.id
            }
            
            return nil
        })
        
        return zip(entries, placements).map { entry, placement in
            var isDocumented = false
            if case .declaration = placement, let token = entry.token {
                isDocumented = documented.contains(token.id)
            }
            
            return SwiftComment(
                file: file,
                comment: entry.comment,
                placement: placement,
                isDocumented: isDocumented,
                starts: entry.starts
            )
        }
    }
}
