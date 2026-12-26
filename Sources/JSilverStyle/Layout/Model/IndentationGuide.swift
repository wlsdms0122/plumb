//
//  IndentationGuide.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import Lint
import LintSwift
import SwiftSyntax

/// Where the lines of a Swift file begin and where they should: four spaces further in for each pair of brackets.
struct IndentationGuide {
    // MARK: - Property
    static let step = 4
    
    private let file: SwiftFile
    /// The words of an `#if`, which stay where their author has them at the start of a line.
    private let directives: [TokenKind] = [.poundIf, .poundElseif, .poundElse, .poundEndif]
    
    // MARK: - Initializer
    init(file: SwiftFile) {
        self.file = file
    }
    
    // MARK: - Public
    func spaces(_ width: Int) -> String {
        String(repeating: " ", count: width)
    }
    
    /// How far in `line` begins. A tab is one step.
    func width(ofLine line: Int) -> Int {
        file.text(in: file.indentationRange(ofLine: line)).reduce(0) { $0 + ($1 == "\t" ? Self.step : 1) }
    }
    
    func width(of node: some SyntaxProtocol) -> Int {
        width(ofLine: file.line(of: node))
    }
    
    /// Whether the line of `node` begins with `width` spaces and no tab.
    func isIndented(_ node: some SyntaxProtocol, by width: Int) -> Bool {
        file.text(in: file.indentationRange(ofLine: file.line(of: node))) == spaces(width)
    }
    
    /// How far in the line that closes `pair` begins, or none where the file leaves two answers.
    ///
    /// It is the line the pair opens on. Where that one goes on with something begun above, as after conditions of
    /// more than one line, it can be the line that something begins on.
    func outerWidth(of pair: BracketPair) -> Int? {
        let line = file.line(of: pair.opening)
        let own = width(ofLine: line)
        let above = sequence(first: Syntax(pair.opening)) { $0.parent }
            .first { file.startsLine($0) }
            .map { width(of: $0) } ?? own
        if file.startsLine(pair.closing) {
            let closing = width(of: pair.closing)
            if closing == own || closing == above {
                return closing
            }
        }
        
        return own == above ? own : nil
    }
    
    /// How far in the lines inside `pair` begin, those of a `switch` being its labels, or none where the file does not
    /// settle it: the first item is on the line of the bracket, or is not where it should be itself.
    func innerWidth(of pair: BracketPair) -> Int? {
        guard let outer = outerWidth(of: pair) else { return nil }
        
        if let cases = pair.opening.parent?.as(SwitchExprSyntax.self)?.cases, !cases.isEmpty {
            // An `#if` around labels does not tell where they stand.
            guard let first = cases.lazy.compactMap({ $0.as(SwitchCaseSyntax.self) }).first else { return nil }
            
            let label = width(of: first)
            
            return file.startsLine(first) && [outer, outer + Self.step].contains(label) ? label : nil
        }
        let items = items(in: pair)
        guard let first = items.first else { return outer + Self.step }
        
        // An `#if` tells by itself only where it stands as an item does, and by what it holds otherwise.
        let telling = [first] + (isDirective(first) ? items.filter { !isDirective($0) } + [firstItem(in: first)] : [])
        let isSettled = file.startsLine(first)
            && telling.compactMap(\.self).contains { width(of: $0) == outer + Self.step }
        
        return isSettled ? outer + Self.step : nil
    }
    
    /// The items directly in `pair`: statements, members, arguments, elements.
    func items(in pair: BracketPair) -> [Syntax] {
        let children = pair.opening.parent?.children(viewMode: .sourceAccurate).filter { child in
            child.kind.isSyntaxCollection && child.position >= pair.opening.endPosition
                && child.endPosition <= pair.closing.position
        }
        
        return children?.flatMap { $0.children(viewMode: .sourceAccurate) } ?? []
    }
    
    /// Whether `node` is a `#if`, which stands where its author likes.
    func isDirective(_ node: some SyntaxProtocol) -> Bool {
        node.firstToken(viewMode: .sourceAccurate)?.tokenKind == .poundIf
    }
    
    /// The edits that move each line `node` begins or holds so that its first is `width` spaces in. A line of a string
    /// literal is its text and stays.
    func edits(moving node: some SyntaxProtocol, to width: Int) -> [TextEdit] {
        let distance = width - self.width(of: node)
        let first = node.firstToken(viewMode: .sourceAccurate)
        
        return node.tokens(viewMode: .sourceAccurate).flatMap { token -> [TextEdit] in
            guard !isInsideString(token) else { return [] }
            
            let lines = commentLines(before: token) + (file.startsLine(token) ? [file.line(of: token)] : [])
            
            return lines.compactMap { line in
                let old = self.width(ofLine: line)
                guard token == first || old > 0 || !directives.contains(token.tokenKind) else { return nil }
                
                return edit(indenting: line, by: max(0, old + distance))
            }
        }
    }
    
    /// The edits that move the lines of a comment so that its first is `width` spaces in.
    func edits(moving comment: ClosedRange<Int>, to width: Int) -> [TextEdit] {
        let distance = width - self.width(ofLine: comment.lowerBound)
        
        return comment.filter { !isBlank($0) }.compactMap { line in
            edit(indenting: line, by: max(0, self.width(ofLine: line) + distance))
        }
    }
    
    /// The edit that has `line` begin with `width` spaces, or none where it does.
    func edit(indenting line: Int, by width: Int) -> TextEdit? {
        let range = file.indentationRange(ofLine: line)
        guard file.text(in: range) != spaces(width) else { return nil }
        
        return TextEdit(path: file.path, range: range, replacement: spaces(width))
    }
    
    /// The lines of each comment before `token`, those with code before it on its line aside.
    func comments(before token: TokenSyntax) -> [ClosedRange<Int>] {
        var position = token.position
        var comments: [ClosedRange<Int>] = []
        for piece in token.leadingTrivia {
            let line = file.line(at: position)
            let start = position.utf8Offset
            position += piece.sourceLength
            if piece.isComment, file.indentationRange(ofLine: line).upperBound == start {
                comments.append(line ... file.line(at: position))
            }
        }
        
        return comments
    }
    
    /// Whether `node` is in a string literal, as what an interpolation holds is. What the literal itself begins with is
    /// not.
    func isInsideString(_ node: some SyntaxProtocol) -> Bool {
        let start = file.range(of: node).lowerBound
        
        return sequence(first: Syntax(node)) { $0.parent }.contains { node in
            node.is(StringLiteralExprSyntax.self) && file.range(of: node).lowerBound != start
        }
    }
    
    // MARK: - Private
    /// The first thing that an `#if` in `item` holds.
    private func firstItem(in item: Syntax) -> Syntax? {
        let clause = item.tokens(viewMode: .sourceAccurate).lazy
            .compactMap { $0.parent?.as(IfConfigClauseSyntax.self) }
            .first
        
        return clause?.elements.flatMap { Syntax($0).children(viewMode: .sourceAccurate).first }
    }
    
    private func commentLines(before token: TokenSyntax) -> [Int] {
        comments(before: token).flatMap { $0.filter { !isBlank($0) } }
    }
    
    private func isBlank(_ line: Int) -> Bool {
        file.text(ofLine: line).allSatisfy(\.isWhitespace)
    }
}
