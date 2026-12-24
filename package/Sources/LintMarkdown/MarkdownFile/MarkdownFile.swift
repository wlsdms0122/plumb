//
//  MarkdownFile.swift
//  LintMarkdown
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A Markdown file and the blocks it is made of.
public struct MarkdownFile: Subject {
    // MARK: - Property
    static let extensions: Set<String> = ["md", "markdown"]
    
    public let path: Path
    public let text: String
    /// In the order they are written.
    public let blocks: [MarkdownBlock]
    /// The other files right in its folder.
    public let neighbors: [Path]
    
    public var place: Place { .path(path) }
    
    /// The blocks that are prose, those in lists and quotes included.
    public var paragraphs: [MarkdownBlock] {
        blocks.filter { $0.kind == .paragraph }
    }
    
    // MARK: - Initializer
    init(path: Path, text: String, neighbors: [Path]) {
        var reader = MarkdownReader(text: text)
        self.path = path
        self.text = text
        self.blocks = reader.read()
        self.neighbors = neighbors
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<MarkdownFile> {
        let files = try repository.sources(withExtensions: extensions)
        let paths = Dictionary(grouping: try repository.content(WorkingTree.self).paths, by: \.parent)
        
        return ReadResult(
            subjects: files.subjects.compactMap { file in
                file.text.map { text in
                    let neighbors = (paths[file.path.parent] ?? []).filter { $0 != file.path }
                    
                    return MarkdownFile(path: file.path, text: text, neighbors: neighbors)
                }
            },
            failures: files.failures
        )
    }
    
    // MARK: - Private
}
