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
        let isFolder = operand.hasSuffix("/") || operand.hasSuffix("/.")
        guard
            let path = operand.hasPrefix("/") ? absolutePath(operand) : relativePath(operand),
            tree.folders.contains(path) || !isFolder && tree.paths.contains(path)
        else { throw .pathNotFound(operand) }
        
        return path
    }
    
    /// Those of `files` that git has no text of.
    func untracked(_ files: [File]) throws -> [Path] {
        try WorkingTree.untracked(files.map(\.path), in: root)
    }
    
    func write(_ file: File) throws(WriteFailure) {
        try WorkingTree.write(file, in: root)
    }
    
    // MARK: - Private
    /// The names in `operand` are those the tree has. Only where its `..` lead is the system's to say: the folder
    /// around one that a link leads to is not the folder around the link.
    private func relativePath(_ operand: String) -> Path? {
        guard !operand.isEmpty else { return nil }
        
        let names = operand.split(separator: "/").filter { $0 != "." }
        guard let last = names.lastIndex(of: "..") else {
            return names.reduce(folder) { $0.appending(String($1)) }
        }
        
        let start = "\(root.path(percentEncoded: false))/\(folder)/\(names[...last].joined(separator: "/"))"
        
        return self.names(to: start).flatMap { path(from: $0 + names[(last + 1)...]) }
    }
    
    private func absolutePath(_ operand: String) -> Path? {
        names(to: operand).flatMap(path)
    }
    
    /// The path of what `names` lead to from the top of the system, or none where that is not under the root.
    private func path(from names: [Substring]) -> Path? {
        guard let root = self.names(to: root.path(percentEncoded: false)), names.starts(with: root) else { return nil }
        
        return Path(names.dropFirst(root.count).joined(separator: "/"))
    }
    
    /// The names on the way to what is at `location`, none of them a link, or none where nothing is.
    private func names(to location: String) -> [Substring]? {
        // `realpath` alone takes a file for a folder where more follows it.
        guard
            FileManager.default.fileExists(atPath: location),
            let resolved = realpath(location, nil)
        else { return nil }
        
        defer { free(resolved) }
        
        return String(cString: resolved).split(separator: "/")
    }
}
