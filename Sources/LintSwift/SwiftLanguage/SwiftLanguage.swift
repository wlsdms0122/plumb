//
//  SwiftLanguage.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// Reads Swift as the subject every language shares.
///
/// A file depends on another of its source root where it writes a name that means a type the other declares.
public struct SwiftLanguage: Language {
    // MARK: - Property
    public var extensions: Set<String> { SwiftFile.extensions }
    
    // MARK: - Initializer
    public init() {}
    
    // MARK: - Public
    public func sourceFiles(in repository: Repository) throws(ReadFailure) -> ReadResult<SourceFile> {
        let table = TypeTable.shared(by: repository)
        
        return ReadResult(subjects: repository.subjects(SwiftFile.self).map { file in
            SourceFile(
                path: file.path,
                root: file.root,
                text: file.text,
                comments: comments(in: file),
                declarations: declarations(in: file),
                dependencies: file.root == nil ? [] : dependencies(of: file, by: table)
            )
        })
    }
    
    // MARK: - Private
    private func declarations(in file: SwiftFile) -> [Declaration] {
        let collector = SwiftNameCollector(file: file)
        collector.walk(file.tree)
        
        return collector.names.map { name in
            Declaration(name: name.text, kind: name.kind.rawValue, line: file.line(of: name.token))
        }
    }
    
    private func comments(in file: SwiftFile) -> [Comment] {
        let collector = CommentCollector(file: file)
        collector.walk(file.tree)
        
        return collector.comments
    }
    
    private func dependencies(of file: SwiftFile, by table: TypeTable) -> [Dependency] {
        let collector = DependencyCollector(file: file, table: table)
        collector.walk(file.tree)
        
        return collector.dependencies
    }
}
