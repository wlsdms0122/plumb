//
//  SwiftInterface.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// What the Swift files of one source root offer the outside, as far as it is types at the top of a file.
public struct SwiftInterface: Subject {
    // MARK: - Property
    public let root: Path
    /// By path and line.
    public let types: [PublicType]
    
    public var place: Place { .path(root) }
    
    // MARK: - Initializer
    /// - Parameter errors: The names of the types of `files` that are errors.
    init(root: Path, files: [SwiftFile], errors: Set<String>) {
        let collectors = files.map { file in
            let collector = SwiftInterfaceCollector(file: file)
            collector.walk(file.tree)
            
            return collector
        }
        let declared = Set(collectors.flatMap(\.types).map(\.name))
        let uses = Dictionary(collectors.flatMap(\.uses)) { $0.union($1) }
        
        self.root = root
        self.types = collectors.flatMap(\.types).map { type in
            PublicType(
                name: type.name,
                path: type.location.path,
                line: type.location.line,
                uses: (uses[type.name] ?? []).intersection(declared).subtracting([type.name]),
                isError: errors.contains(type.name)
            )
        }.sorted { ($0.path, $0.line) < ($1.path, $1.line) }
    }
    
    // MARK: - Public
    /// One for each source root with a Swift file.
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftInterface> {
        let files = Dictionary(grouping: repository.subjects(SwiftFile.self).filter { $0.root != nil }) { $0.root }
        
        let errors = Dictionary(
            grouping: repository.subjects(SwiftType.self).filter { $0.isTopLevel && $0.isError }
        ) { $0.file.root }
        
        return ReadResult(subjects: files.compactMap { root, files in
            root.map { SwiftInterface(root: $0, files: files, errors: Set((errors[$0] ?? []).map(\.name))) }
        }.sorted { $0.root < $1.root })
    }
    
    // MARK: - Private
}
