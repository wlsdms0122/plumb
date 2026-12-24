//
//  SwiftFile.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftParser
import SwiftSyntax

/// A Swift file and its syntax tree, comments included.
public struct SwiftFile: Subject {
    // MARK: - Property
    static let extensions: Set<String> = ["swift"]
    
    public let path: Path
    /// The source root it is in, or none.
    public let root: Path?
    public let text: String
    public let tree: SourceFileSyntax
    /// The offset each line starts at.
    private let lineStarts: [Int]
    
    public var place: Place { .path(path) }
    
    // MARK: - Initializer
    init(path: Path, root: Path?, text: String) {
        self.path = path
        self.root = root
        self.text = text
        self.tree = Parser.parse(source: text)
        self.lineStarts = [0] + text.utf8.enumerated().filter { $0.element == UInt8(ascii: "\n") }.map { $0.offset + 1 }
    }
    
    // MARK: - Public
    /// A file that is not Swift from beginning to end is unread.
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftFile> {
        let sources = try repository.sources(withExtensions: extensions)
        let files = sources.subjects.compactMap { file in
            file.text.map { SwiftFile(path: file.path, root: repository.sourceRoot(of: file.path), text: $0) }
        }
        let broken = files.filter(\.tree.hasError).map { ReadFailure(place: $0.place, reason: "it has a syntax error") }
        
        return ReadResult(subjects: files.filter { !$0.tree.hasError }, failures: sources.failures + broken)
    }
    
    /// The line `position` is on, from one.
    public func line(at position: AbsolutePosition) -> Int {
        var lower = 0
        var upper = lineStarts.count
        while upper - lower > 1 {
            let middle = (lower + upper) / 2
            if lineStarts[middle] <= position.utf8Offset {
                lower = middle
            } else {
                upper = middle
            }
        }
        
        return lower + 1
    }
    
    /// The line the text of `node` starts on, comments before it aside.
    public func line(of node: some SyntaxProtocol) -> Int {
        line(at: node.positionAfterSkippingLeadingTrivia)
    }
    
    public func location(of node: some SyntaxProtocol) -> Location {
        Location(path, line: line(of: node))
    }
    
    /// The bytes of `node`, comments and space around it aside.
    public func range(of node: some SyntaxProtocol) -> Range<Int> {
        node.positionAfterSkippingLeadingTrivia.utf8Offset ..< node.endPositionBeforeTrailingTrivia.utf8Offset
    }
    
    // MARK: - Private
}
