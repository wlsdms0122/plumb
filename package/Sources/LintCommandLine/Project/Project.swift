//
//  Project.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Lint

/// The repository whose working tree holds the folder a command is run in.
struct Project {
    // MARK: - Property
    let contents: ContentSet
    /// Every file, those that a configuration ignores included.
    let tree: WorkingTree
    private let root: URL
    /// The folder the command is run in.
    private let folder: Path
    
    // MARK: - Initializer
    init(around folder: URL) throws {
        do {
            (root, self.folder) = try WorkingTree.locate(folder)
        } catch {
            throw ProjectError.repositoryNotFound(folder: folder.path(percentEncoded: false), reason: "\(error)")
        }
        
        contents = ContentSet(at: root)
        tree = try contents.content(WorkingTree.self)
    }
    
    // MARK: - Public
    /// The path that `operand` names from the folder the command is run in. It is one of a file or of a folder with a
    /// file in it.
    func path(_ operand: String) throws(ProjectError) -> Path {
        guard
            let path = operand.hasPrefix("/") ? absolutePath(operand) : relativePath(operand),
            tree.folders.contains(path) || tree.paths.contains(path)
        else { throw .pathNotFound(operand) }
        
        return path
    }
    
    func write(_ file: File) throws(WriteFailure) {
        try WorkingTree.write(file, in: root)
    }
    
    // MARK: - Private
    private func relativePath(_ operand: String) -> Path? {
        guard !operand.isEmpty else { return nil }
        
        var path = folder
        for name in operand.split(separator: "/") {
            switch name {
            case ".":
                continue
                
            case "..":
                guard let parent = path.parent else { return nil }
                
                path = parent
                
            default:
                path = path.appending(String(name))
            }
        }
        
        return path
    }
    
    private func absolutePath(_ operand: String) -> Path? {
        guard let resolved = realpath(operand, nil) else { return nil }
        
        defer { free(resolved) }
        
        let names = String(cString: resolved).split(separator: "/")
        let root = root.path(percentEncoded: false).split(separator: "/")
        guard names.starts(with: root) else { return nil }
        
        return Path(names.dropFirst(root.count).joined(separator: "/"))
    }
}
