//
//  Folder.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A folder of the working tree that holds a file at some depth, and what is right below it.
///
/// There is one for each, in a source root or not. A tool arranges those outside, so a rule on how folders are arranged
/// passes by the ones without a `root`.
public struct Folder: Subject {
    // MARK: - Property
    public let path: Path
    /// The source root it is in, itself included, or none.
    public let root: Path?
    /// The folder that holds it. The root of the repository has none.
    public var parent: Folder? { holder.first }
    /// The files right below it, of every kind.
    public let files: [Path]
    /// The folders right below it.
    public let folders: [Path]
    /// Those of `files` that are source files.
    public let sources: [Path]
    /// Those of `folders` with a source file below them, at any depth.
    public let sourceFolders: [Path]
    /// The parent alone, or nothing. A value cannot hold one of its own type.
    private let holder: [Folder]
    
    public var place: Place { .path(path) }
    
    // MARK: - Initializer
    init(
        path: Path,
        root: Path?,
        parent: Folder?,
        files: [Path],
        folders: [Path],
        sources: [Path],
        sourceFolders: [Path]
    ) {
        self.path = path
        self.root = root
        self.files = files
        self.folders = folders
        self.sources = sources
        self.sourceFolders = sourceFolders
        self.holder = [parent].compactMap(\.self)
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<Folder> {
        let tree = try repository.content(WorkingTree.self)
        let paths = tree.folders.sorted()
        let files = Dictionary(grouping: tree.paths) { $0.parent ?? .root }
        let folders = Dictionary(grouping: paths.filter { $0 != .root }) { $0.parent ?? .root }
        
        // The source files and every folder on the way to one.
        var sources: Set<Path> = []
        for file in tree.paths where repository.isSource(file) {
            var path: Path? = file
            while let current = path, sources.insert(current).inserted {
                path = current.parent
            }
        }
        
        // A folder comes after the one that holds it.
        var read: [Path: Folder] = [:]
        for path in paths.sorted(by: { $0.names.count < $1.names.count }) {
            let files = files[path] ?? []
            let folders = folders[path] ?? []
            read[path] = Folder(
                path: path,
                root: repository.sourceRoot(of: path),
                parent: path.parent.flatMap { read[$0] },
                files: files,
                folders: folders,
                sources: files.filter(sources.contains),
                sourceFolders: folders.filter(sources.contains)
            )
        }
        
        return ReadResult(subjects: paths.compactMap { read[$0] })
    }
    
    // MARK: - Private
}
