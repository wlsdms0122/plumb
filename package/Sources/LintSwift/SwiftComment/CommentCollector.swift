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
    struct Entry {
        let comment: Comment
        /// The offset each of its markers starts at: one for each line, or the one of a block.
        let starts: [Int]
        /// The token it is before, or none where it is after code and ends its line.
        let token: TokenSyntax?
    }
    
    // MARK: - Property
    private(set) var entries: [Entry] = []
    private let file: SwiftFile
    /// Whether a comment on the next line can go on with the last one.
    private var isOpen = false
    
    var comments: [Comment] {
        entries.map(\.comment)
    }
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
        super.init(viewMode: .sourceAccurate)
    }
    
    // MARK: - Lifecycle
    override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
        add(token.leadingTrivia, at: token.position, before: token)
        add(
            token.trailingTrivia,
            at: token.endPositionBeforeTrailingTrivia,
            before: token.nextToken(viewMode: .sourceAccurate)
        )
        
        return .skipChildren
    }
    
    // MARK: - Public
    // MARK: - Private
    private func add(_ trivia: Trivia, at start: AbsolutePosition, before token: TokenSyntax?) {
        var position = start
        var isAlone = start.utf8Offset == 0
        var isAfterCode = !isAlone
        for piece in trivia {
            let line = file.line(at: position)
            let comment: Comment?
            var isJoining = false
            switch piece {
            case let .lineComment(text):
                comment = lineComment(text, isDocumentation: false, at: line)
                isJoining = isAlone && Mark(comment: text, line: line) == nil
            
            case let .docLineComment(text):
                comment = lineComment(text, isDocumentation: true, at: line)
                isJoining = isAlone
            
            case let .blockComment(text):
                comment = blockComment(text, isDocumentation: false, at: line)
            
            case let .docBlockComment(text):
                comment = blockComment(text, isDocumentation: true, at: line)
            
            case .newlines, .carriageReturns, .carriageReturnLineFeeds:
                comment = nil
                isAlone = true
                isAfterCode = false
            
            default:
                comment = nil
            }
            if let comment {
                let isEnding = file.line(at: position + piece.sourceLength) != token.map(file.line(of:))
                add(
                    Entry(
                        comment: comment,
                        starts: [position.utf8Offset],
                        token: isAfterCode && isEnding ? nil : token
                    ),
                    isJoining: isJoining
                )
                isAlone = isAlone && comment.form == .line
            }
            position += piece.sourceLength
        }
    }
    
    /// Adds `entry`, to the last one where both are alone on lines that follow each other and have one marker.
    private func add(_ entry: Entry, isJoining: Bool) {
        let comment = entry.comment
        if
            isOpen, isJoining, let last = entries.last,
            last.comment.isDocumentation == comment.isDocumentation,
            last.comment.line + last.comment.lines.count == comment.line
        {
            entries[entries.count - 1] = Entry(
                comment: Comment(
                    form: .line,
                    isDocumentation: comment.isDocumentation,
                    line: last.comment.line,
                    lines: last.comment.lines + comment.lines,
                    texts: last.comment.texts + comment.texts
                ),
                starts: last.starts + entry.starts,
                token: entry.token
            )
        } else {
            entries.append(entry)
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
