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
    /// The names of the units of the repository, each that of its source root. By it a file imports another unit.
    public let units: Set<String>
    /// Whether it is of the tests and no part of a program: it, or a file of its source root, imports a framework for
    /// tests, or it is in a folder `Tests`, where a package has its test targets and what they share.
    public let isTest: Bool
    public let text: String
    public let tree: SourceFileSyntax
    /// The offset each line starts at.
    private let lineStarts: [Int]
    
    public var place: Place { .path(path) }
    
    /// The modules it imports, those between `#if` and `#endif` aside.
    public var imports: Set<String> { Self.imports(of: tree) }
    
    /// The brackets outside string literals, one inside another before it.
    public var bracketPairs: [BracketPair] {
        let collector = BracketCollector()
        collector.walk(tree)
        
        return collector.pairs
    }
    
    /// What its first line ends with, or a line feed where it has one line.
    public var lineEnding: String {
        guard lineStarts.count > 1, lineStarts[1] > 1 else { return "\n" }
        
        return text(in: lineStarts[1] - 2 ..< lineStarts[1] - 1) == "\r" ? "\r\n" : "\n"
    }
    
    // MARK: - Initializer
    init(path: Path, root: Path?, units: Set<String>, text: String) {
        let tree = Parser.parse(source: text)
        
        self.path = path
        self.root = root
        self.units = units
        self.isTest = path.names.dropLast().contains("Tests") || Self.importsTestFramework(tree)
        self.text = text
        self.tree = tree
        self.lineStarts = [0] + text.utf8.enumerated().filter { $0.element == UInt8(ascii: "\n") }.map { $0.offset + 1 }
    }
    
    /// `file` as one of the tests.
    private init(test file: SwiftFile) {
        self.path = file.path
        self.root = file.root
        self.units = file.units
        self.isTest = true
        self.text = file.text
        self.tree = file.tree
        self.lineStarts = file.lineStarts
    }
    
    // MARK: - Public
    /// A file that is not Swift from beginning to end is unread.
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftFile> {
        let sources = try repository.sources(withExtensions: extensions)
        let units = Set(repository.sourceRoots.map(\.name))
        let files = sources.subjects.compactMap { file in
            file.text.map { text in
                SwiftFile(path: file.path, root: repository.sourceRoot(of: file.path), units: units, text: text)
            }
        }
        let broken = files.filter(\.tree.hasError).map { ReadFailure(place: $0.place, reason: "it has a syntax error") }
        let testRoots = Set(files.filter { importsTestFramework($0.tree) }.compactMap(\.root))
        
        return ReadResult(
            subjects: files.filter { !$0.tree.hasError }.map { file in
                file.root.map(testRoots.contains) == true ? SwiftFile(test: file) : file
            },
            failures: sources.failures + broken
        )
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
    
    /// The offset `line` starts at. A line after the last starts at the end of the text.
    public func offset(ofLine line: Int) -> Int {
        line <= lineStarts.count ? lineStarts[line - 1] : text.utf8.count
    }
    
    /// The bytes of `lines`, counted from one, with the end of each.
    public func range(ofLines lines: ClosedRange<Int>) -> Range<Int> {
        offset(ofLine: lines.lowerBound) ..< offset(ofLine: lines.upperBound + 1)
    }
    
    /// The text of `lines`, counted from one, with the end of each.
    public func text(ofLines lines: ClosedRange<Int>) -> String {
        text(in: range(ofLines: lines))
    }
    
    /// What is written on `line`, its end aside.
    public func text(ofLine line: Int) -> String {
        String(text(ofLines: line ... line).prefix { !$0.isNewline })
    }
    
    /// The line the text of `node` ends on, comments after it aside.
    public func lastLine(of node: some SyntaxProtocol) -> Int {
        line(at: node.endPositionBeforeTrailingTrivia)
    }
    
    /// Whether nothing but white space is before `node` on its line.
    public func startsLine(_ node: some SyntaxProtocol) -> Bool {
        indentationRange(ofLine: line(of: node)).upperBound == range(of: node).lowerBound
    }
    
    /// The bytes of the spaces and tabs that `line` begins with.
    public func indentationRange(ofLine line: Int) -> Range<Int> {
        let start = lineStarts[line - 1]
        let bytes = text.utf8[text.utf8.index(text.utf8.startIndex, offsetBy: start)...]
        let width = bytes.prefix { $0 == UInt8(ascii: " ") || $0 == UInt8(ascii: "\t") }.count
        
        return start ..< start + width
    }
    
    /// The text at `range`, in bytes that begin and end between two characters.
    public func text(in range: Range<Int>) -> String {
        let start = text.utf8.index(text.utf8.startIndex, offsetBy: range.lowerBound)
        let end = text.utf8.index(start, offsetBy: range.count)
        
        return String(decoding: text.utf8[start ..< end], as: UTF8.self)
    }
    
    /// Every node of `kind`, in the order they begin.
    public func nodes<Node: SyntaxProtocol>(_ kind: Node.Type) -> [Node] {
        let collector = NodeCollector<Node>()
        collector.walk(tree)
        
        return collector.nodes
    }
    
    // MARK: - Private
    private static func imports(of tree: SourceFileSyntax) -> Set<String> {
        Set(tree.statements.compactMap { $0.item.as(ImportDeclSyntax.self)?.path.first?.name.name })
    }
    
    private static func importsTestFramework(_ tree: SourceFileSyntax) -> Bool {
        !imports(of: tree).isDisjoint(with: ["Testing", "XCTest"])
    }
}
