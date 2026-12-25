//
//  Repository.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Synchronization

/// A repository at one moment, as subjects are read from it. A subject is read when something first asks for it, and
/// kept for every rule after.
public struct Repository: Sendable {
    private struct Reading {
        let subjects: any Sendable
        /// What was unread of these and of everything they were read from.
        let failures: [ReadFailure]
    }
    
    private final class Memory: Sendable {
        let readings = Mutex<[ObjectIdentifier: Reading]>([:])
    }
    
    /// Hears what could not be read while one kind of subject is.
    private final class Listener: Sendable {
        let failures = Mutex<[ReadFailure]>([])
        
        func hear(_ heard: [ReadFailure]) {
            failures.withLock { failures in
                failures += heard.filter { !failures.contains($0) }
            }
        }
    }
    
    // MARK: - Property
    /// The folders of the units of the program, such as the targets of a package. The folders in one are arranged by
    /// its concepts.
    public let sourceRoots: Set<Path>
    public let languages: [any Language]
    private let contents: ContentSet
    private let memory: Memory
    private let listener: Listener?
    
    // MARK: - Initializer
    public init(_ contents: ContentSet, sourceRoots: Set<Path> = [], languages: [any Language] = []) {
        self.init(
            contents: contents,
            sourceRoots: sourceRoots,
            languages: languages,
            memory: Memory(),
            listener: nil
        )
    }
    
    private init(
        contents: ContentSet,
        sourceRoots: Set<Path>,
        languages: [any Language],
        memory: Memory,
        listener: Listener?
    ) {
        self.contents = contents
        self.sourceRoots = sourceRoots
        self.languages = languages
        self.memory = memory
        self.listener = listener
    }
    
    // MARK: - Public
    public func content<Content: RepositoryContent>(_ type: Content.Type) throws(ReadFailure) -> Content {
        do {
            let content = try contents.content(type)
            // It alone is there where a part of it could not be read.
            if let tree = content as? WorkingTree {
                listener?.hear(tree.failures)
            }
            
            return content
        } catch {
            listener?.hear([error])
            throw error
        }
    }
    
    /// Every subject of a type. What could not be read is not lost: it is told wherever these subjects are.
    public func subjects<S: Subject>(_ type: S.Type) -> [S] {
        read(type).subjects
    }
    
    /// Every subject of a type, and what was unread of them and of all they are read from.
    public func read<S: Subject>(_ type: S.Type) -> ReadResult<S> {
        let key = ObjectIdentifier(type)
        let known = memory.readings.withLock { $0[key] }
        if let known, let subjects = known.subjects as? [S] {
            listener?.hear(known.failures)
            
            return ReadResult(subjects: subjects, failures: known.failures)
        }
        
        // The lock is not held here: a subject reads others of the same repository.
        let inner = Listener()
        let result: ReadResult<S>
        do {
            result = try S.read(from: hearing(inner))
        } catch {
            result = ReadResult(subjects: [], failures: [error])
        }
        
        inner.hear(result.failures)
        let failures = inner.failures.withLock(\.self)
        memory.readings.withLock { $0[key] = Reading(subjects: result.subjects, failures: failures) }
        listener?.hear(failures)
        
        return ReadResult(subjects: result.subjects, failures: failures)
    }
    
    /// The files whose names end with one of `extensions`. One that is not text is unread.
    public func sources(withExtensions extensions: Set<String>) throws(ReadFailure) -> ReadResult<File> {
        let tree = try content(WorkingTree.self)
        let read = tree.files(at: tree.paths.filter { $0.fileExtension.map(extensions.contains) == true })
        
        return ReadResult(
            subjects: read.subjects.filter { $0.text != nil },
            failures: read.failures + read.subjects.filter { $0.text == nil }.map { file in
                ReadFailure(place: file.place, reason: "it is not UTF-8")
            }
        )
    }
    
    /// Whether a file at `path` is a source file of one of the languages.
    public func isSource(_ path: Path) -> Bool {
        path.fileExtension.map { name in languages.contains { $0.extensions.contains(name) } } ?? false
    }
    
    /// The source files in `tree` that are in no source root.
    func unrooted(in tree: WorkingTree) -> [Path] {
        tree.paths.filter { isSource($0) && sourceRoot(of: $0) == nil }
    }
    
    /// The innermost source root that `path` is under.
    public func sourceRoot(of path: Path) -> Path? {
        var candidate: Path? = path
        while let current = candidate {
            if sourceRoots.contains(current) {
                return current
            }
            candidate = current.parent
        }
        
        return nil
    }
    
    // MARK: - Private
    private func hearing(_ listener: Listener) -> Repository {
        Repository(
            contents: contents,
            sourceRoots: sourceRoots,
            languages: languages,
            memory: memory,
            listener: listener
        )
    }
}
