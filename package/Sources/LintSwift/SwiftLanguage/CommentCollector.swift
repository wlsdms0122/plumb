//
//  CommentCollector.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// Walks a file for its comments. A `// MARK:` is a heading, so it is a comment by itself.
final class CommentCollector: SyntaxVisitor {
    // MARK: - Property
    private(set) var comments: [Comment] = []
    private let file: SwiftFile
    /// Whether a comment on the next line can go on with the last one.
    private var isOpen = false
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
        add(token.leadingTrivia, at: token.position)
        add(token.trailingTrivia, at: token.endPositionBeforeTrailingTrivia)
        
        return .skipChildren
    }
    
    // MARK: - Public
    // MARK: - Private
    private func add(_ trivia: Trivia, at start: AbsolutePosition) {
        var position = start
        var isAlone = start.utf8Offset == 0
        for piece in trivia {
            let line = file.line(at: position)
            switch piece {
            case let .lineComment(text):
                let isJoining = isAlone && Mark(comment: text, line: line) == nil
                add(lineComment(text, isDocumentation: false, at: line), isJoining: isJoining)
                
            case let .docLineComment(text):
                add(lineComment(text, isDocumentation: true, at: line), isJoining: isAlone)
                
            case let .blockComment(text):
                add(blockComment(text, isDocumentation: false, at: line), isJoining: false)
                isAlone = false
                
            case let .docBlockComment(text):
                add(blockComment(text, isDocumentation: true, at: line), isJoining: false)
                isAlone = false
                
            case .newlines, .carriageReturns, .carriageReturnLineFeeds:
                isAlone = true
                
            default:
                break
            }
            position += piece.sourceLength
        }
    }
    
    /// Adds `comment`, to the last one where both are alone on lines that follow each other and have one marker.
    private func add(_ comment: Comment, isJoining: Bool) {
        if
            isOpen, isJoining, let last = comments.last,
            last.isDocumentation == comment.isDocumentation,
            last.line + last.lines.count == comment.line
        {
            comments[comments.count - 1] = Comment(
                form: .line,
                isDocumentation: last.isDocumentation,
                line: last.line,
                lines: last.lines + comment.lines,
                texts: last.texts + comment.texts
            )
        } else {
            comments.append(comment)
        }
        isOpen = isJoining
    }
    
    private func lineComment(_ text: String, isDocumentation: Bool, at line: Int) -> Comment {
        Comment(
            form: .line,
            isDocumentation: isDocumentation,
            line: line,
            lines: [text],
            texts: [trimmed(text.drop { $0 == "/" })]
        )
    }
    
    private func blockComment(_ text: String, isDocumentation: Bool, at line: Int) -> Comment {
        let end = text.dropFirst(2).dropLast(2).lastIndex { $0 != "*" }.map(text.index(after:)) ?? text.startIndex
        let texts = lines(of: text[..<end].dropFirst(2).drop { $0 == "*" }).map(trimmed)
        // Many are written with a star down the side.
        let rest = texts.dropFirst()
        let isStarred = rest.allSatisfy { $0.isEmpty || $0.hasPrefix("*") }
        
        return Comment(
            form: .block,
            isDocumentation: isDocumentation,
            line: line,
            lines: lines(of: text[...]).map(String.init),
            texts: isStarred ? texts.prefix(1) + rest.map { trimmed($0.dropFirst()) } : texts
        )
    }
    
    /// A line ends at the line feed, whatever character that is part of.
    private func lines(of text: Substring) -> [Substring] {
        text.utf8.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).map { Substring($0) }
    }
    
    private func trimmed(_ text: Substring) -> String {
        let start = text.drop(while: \.isWhitespace)
        
        return start.lastIndex { !$0.isWhitespace }.map { String(start[...$0]) } ?? ""
    }
}
