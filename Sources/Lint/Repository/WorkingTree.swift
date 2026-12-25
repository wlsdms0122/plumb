//
//  WorkingTree.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Synchronization

/// The files of a repository as they are on the disk: those git tracks, and those it neither tracks nor ignores.
///
/// A symbolic link is none of them, nor is a tracked file that is gone from the disk, nor anything in a repository
/// inside this one. A file is opened when something first asks for it, and once.
public struct WorkingTree: RepositoryContent {
    /// A file and the memory of having opened it.
    private final class Entry: Sendable {
        let path: Path
        private let open: @Sendable () -> Result<File, ReadFailure>
        private let result: Mutex<Result<File, ReadFailure>?>
        
        init(_ file: File) {
            path = file.path
            open = { .success(file) }
            result = Mutex(.success(file))
        }
        
        init(opening path: Path, in folder: URL) {
            self.path = path
            open = {
                Result { File(path: path, bytes: try Data(contentsOf: folder.appending(path: path.text))) }
                    .mapError { ReadFailure(place: .path(path), cause: $0) }
            }
            result = Mutex(nil)
        }
        
        /// The file at `path`, which cannot be read.
        init(at path: Path, failing reason: String) {
            self.path = path
            open = { .failure(ReadFailure(place: .path(path), reason: reason)) }
            result = Mutex(nil)
        }
        
        func file() throws(ReadFailure) -> File {
            let opened = result.withLock { result in
                let opened = result ?? open()
                result = opened
                
                return opened
            }
            
            return try opened.get()
        }
    }
    
    private enum Kind {
        case file
        case folder
        case nothing
        case other
        /// The system does not say.
        case unknown
    }
    
    // MARK: - Property
    public static let place = Place.path(.root)
    
    /// In their order.
    public let paths: [Path]
    /// The folders that could not be listed, and those with a file whose path is no text.
    public let failures: [ReadFailure]
    private let entries: [Path: Entry]
    
    /// Every folder that holds a file at any depth, and the root.
    public var folders: Set<Path> {
        var folders: Set<Path> = [.root]
        for path in paths {
            var folder = path.parent
            while let current = folder, folders.insert(current).inserted {
                folder = current.parent
            }
        }
        
        return folders
    }
    
    // MARK: - Initializer
    public init(files: [File]) {
        self.init(entries: files.map { Entry($0) }, failures: [])
    }
    
    /// The tree of a repository that somebody else has read.
    /// - Parameter texts: What is in each file, or nothing where that is no text or could not be read.
    /// - Parameter folder: The root. A file without a text is opened there when something asks for it.
    /// - Parameter failures: What of the files and folders could not be read.
    public init(texts: [Path: String?], in folder: URL, failures: [ReadFailure]) {
        let known = Dictionary(failures.map { ($0.place, $0.reason) }) { first, _ in first }
        
        self.init(
            entries: texts.map { path, text in
                if let text {
                    return Entry(File(path: path, text: text))
                }
                
                return known[.path(path)].map { Entry(at: path, failing: $0) } ?? Entry(opening: path, in: folder)
            },
            failures: failures.filter { failure in
                guard case let .path(path) = failure.place else { return true }
                
                return texts[path] == nil
            }
        )
    }
    
    /// - Parameter names: Those of the files in `folder`, as the system has them.
    /// - Parameter shut: The folders there that could not be listed.
    init(names: [Data], in folder: URL, shut: [ReadFailure]) {
        var entries: [Entry] = []
        var failures = shut
        for name in names {
            if let text = String(validating: name, as: UTF8.self) {
                entries.append(Entry(opening: Path(text), in: folder))
            } else {
                failures.append(ReadFailure(
                    place: .path(Self.innermostPath(of: name)),
                    reason: "a file in it has a path that is not UTF-8"
                ))
            }
        }
        
        self.init(entries: entries, failures: failures)
    }
    
    private init(entries: [Entry], failures: [ReadFailure]) {
        self.init(
            entries: Dictionary(entries.map { ($0.path, $0) }) { entry, _ in
                // Neither can be told from the other.
                Entry(at: entry.path, failing: "another file has the same path")
            },
            failures: failures
        )
    }
    
    private init(entries: [Path: Entry], failures: [ReadFailure]) {
        self.entries = entries
        self.paths = entries.keys.sorted()
        self.failures = failures
    }
    
    // MARK: - Public
    public static func read(at folder: URL) throws -> WorkingTree {
        let (names, shut) = try listed(in: folder)
        var owned: [Data: Bool] = [Data(): true]
        // One the system says nothing of is held: what it cannot give is told when it is asked for.
        let held = names.filter { name in
            isOwned(parent(of: name), in: folder, known: &owned)
                && [.file, .unknown].contains(kind(of: name, in: folder))
        }
        
        return WorkingTree(names: held, in: folder, shut: shut)
    }
    
    /// Writes `file` to its path in the repository whose root is `folder`.
    public static func write(_ file: File, in folder: URL) throws(WriteFailure) {
        do {
            try file.bytes.write(to: folder.appending(path: file.path.text))
        } catch {
            throw WriteFailure(place: file.place, cause: error)
        }
    }
    
    /// Those of `paths` that git has no text of in the repository whose root is `folder`: its index has nothing there,
    /// or an empty file, as `git add --intent-to-add` leaves.
    public static func untracked(_ paths: [Path], in folder: URL) throws -> [Path] {
        let git = Git(folder: folder)
        let empty = Data(try git.line(["hash-object", "--stdin"]).utf8)
        // `<mode> <object> <stage>`, a tab and the name.
        let entries = try git.run(["ls-files", "-z", "--stage"]).output.split(separator: 0)
        let tracked = entries.compactMap { entry -> Path? in
            let parts = entry.split(separator: UInt8(ascii: "\t"), maxSplits: 1)
            guard parts.count == 2, parts[0].split(separator: UInt8(ascii: " "))[1] != empty else { return nil }
            
            return String(validating: parts[1], as: UTF8.self).map { Path($0) }
        }
        let known = Set(tracked)
        
        return paths.filter { !known.contains($0) }
    }
    
    /// The root of the repository whose working tree holds `folder`, and the path of `folder` in it.
    public static func locate(_ folder: URL) throws -> (root: URL, path: Path) {
        let git = Git(folder: folder)
        let root = try git.line(["rev-parse", "--show-toplevel"])
        let path = try git.line(["rev-parse", "--show-prefix"])
        
        return (URL(filePath: root, directoryHint: .isDirectory), Path(path))
    }
    
    /// Whether a file is at `path`, read or not.
    public func holds(_ path: Path) -> Bool {
        entries[path] != nil
    }
    
    /// The file at `path`, or none where the tree has none there.
    public func file(at path: Path) throws(ReadFailure) -> File? {
        try entries[path]?.file()
    }
    
    public func files(at paths: [Path]) -> ReadResult<File> {
        var files: [File] = []
        var failures: [ReadFailure] = []
        for path in paths {
            do {
                if let file = try file(at: path) {
                    files.append(file)
                }
            } catch {
                failures.append(error)
            }
        }
        
        return ReadResult(subjects: files, failures: failures)
    }
    
    /// The tree without the files at `paths`.
    public func removing(_ paths: Set<Path>) -> WorkingTree {
        WorkingTree(entries: entries.filter { !paths.contains($0.key) }, failures: failures)
    }
    
    /// The tree with `files` in place of those at their paths.
    public func replacing(_ files: [File]) -> WorkingTree {
        WorkingTree(entries: entries.merging(files.map { ($0.path, Entry($0)) }) { $1 }, failures: failures)
    }
    
    // MARK: - Private
    /// The names git lists, from the root and in the order of their bytes, and the folders it could not list.
    private static func listed(in folder: URL) throws -> (names: [Data], shut: [ReadFailure]) {
        let arguments = ["ls-files", "-z", "--cached", "--others", "--exclude-standard"]
        let (output, warnings) = try Git(folder: folder).run(arguments)
        // One in the middle of a merge is listed once for each side.
        let names = Set(output.split(separator: 0).map { Data($0) })
        
        return (names.sorted { $0.lexicographicallyPrecedes($1) }, shutFolders(in: warnings))
    }
    
    /// The folders git warns of: `warning: could not open directory 'a/b/': Permission denied`.
    private static func shutFolders(in warnings: Data) -> [ReadFailure] {
        warnings.split(separator: UInt8(ascii: "\n")).compactMap { line in
            let opening = Data("warning: could not open directory '".utf8)
            guard line.starts(with: opening), let end = line.lastRange(of: Data("': ".utf8)) else { return nil }
            
            return ReadFailure(
                place: .path(innermostPath(of: Data(line[(line.startIndex + opening.count) ..< end.lowerBound]))),
                reason: String(decoding: line[end.upperBound...], as: UTF8.self)
            )
        }
    }
    
    /// Whether the files in the folder `name` are this repository's: it is a folder itself and not the way to one, and
    /// no repository of its own begins at it or above it.
    private static func isOwned(_ name: Data, in folder: URL, known: inout [Data: Bool]) -> Bool {
        if let known = known[name] {
            return known
        }
        
        let isOwned = isOwned(parent(of: name), in: folder, known: &known)
            && [.folder, .unknown].contains(kind(of: name, in: folder))
            && [.nothing, .unknown].contains(kind(of: name + Data("/.git".utf8), in: folder))
        known[name] = isOwned
        
        return isOwned
    }
    
    private static func parent(of name: Data) -> Data {
        name.lastIndex(of: UInt8(ascii: "/")).map { Data(name[..<$0]) } ?? Data()
    }
    
    /// The path of what is at `name`, or where that is not UTF-8 the one of the innermost folder above it whose is.
    private static func innermostPath(of name: Data) -> Path {
        String(validating: name, as: UTF8.self).map { Path($0) } ?? innermostPath(of: parent(of: name))
    }
    
    private static func kind(of name: Data, in folder: URL) -> Kind {
        let path = Data(folder.path(percentEncoded: false).utf8) + Data("/".utf8) + name
        var status = stat()
        guard (path + Data([0])).withUnsafeBytes({ lstat($0.baseAddress, &status) }) == 0 else {
            return [ENOENT, ENOTDIR].contains(errno) ? .nothing : .unknown
        }
        
        switch status.st_mode & S_IFMT {
        case S_IFREG: return .file
        case S_IFDIR: return .folder
        default: return .other
        }
    }
}
