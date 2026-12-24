//
//  ContentSet.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation
import Synchronization

/// The contents of a repository at one moment. Each is read when something first asks for it, and never again.
public struct ContentSet: Sendable {
    private final class Memory: Sendable {
        let results = Mutex<[ObjectIdentifier: Result<any RepositoryContent, ReadFailure>]>([:])
        /// The content that has each word, the one that was asked for first.
        let owners = Mutex<[String: ObjectIdentifier]>([:])
        
        /// Whether `type` has its word to itself. The working tree has none.
        func owns(_ type: any RepositoryContent.Type) -> Bool {
            guard case let .content(word, _) = type.place else { return true }
            
            let key = ObjectIdentifier(type)
            
            return owners.withLock { owners in
                let owner = owners[word] ?? key
                owners[word] = owner
                
                return owner == key
            }
        }
    }
    
    // MARK: - Property
    private let folder: URL?
    /// Those that were handed over already read.
    private let given: [ObjectIdentifier: any RepositoryContent]
    private let memory: Memory
    
    // MARK: - Initializer
    /// The contents of the repository whose root is `folder`.
    public init(at folder: URL) {
        self.init(folder: folder, given: [:], memory: Memory())
    }
    
    /// `contents` and nothing else.
    public init(_ contents: [any RepositoryContent]) {
        let given = contents.map { (ObjectIdentifier(type(of: $0)), $0) }
        let memory = Memory()
        for content in contents {
            _ = memory.owns(type(of: content))
        }
        
        self.init(folder: nil, given: Dictionary(given) { $1 }, memory: memory)
    }
    
    private init(folder: URL?, given: [ObjectIdentifier: any RepositoryContent], memory: Memory) {
        self.folder = folder
        self.given = given
        self.memory = memory
    }
    
    // MARK: - Public
    public func content<Content: RepositoryContent>(_ type: Content.Type) throws(ReadFailure) -> Content {
        guard memory.owns(type) else {
            let word = type.place.text.dropLast()
            throw ReadFailure(place: type.place, reason: "another content has the word `\(word)`")
        }
        
        let key = ObjectIdentifier(type)
        if let content = given[key] as? Content {
            return content
        }
        
        // The lock is not held while the content is read.
        let known = memory.results.withLock { $0[key] }
        let result = known ?? read(type)
        if known == nil {
            memory.results.withLock { $0[key] = result }
        }
        
        guard let content = try result.get() as? Content else {
            throw ReadFailure(place: type.place, reason: "another content was read in its place")
        }
        
        return content
    }
    
    /// The same contents with `content` in place of the one of its type. What was read of the others stays as it was.
    public func replacing(_ content: some RepositoryContent) -> ContentSet {
        var given = given
        given[ObjectIdentifier(type(of: content))] = content
        
        return ContentSet(folder: folder, given: given, memory: memory)
    }
    
    // MARK: - Private
    private func read(_ type: any RepositoryContent.Type) -> Result<any RepositoryContent, ReadFailure> {
        guard let folder else {
            return .failure(ReadFailure(place: type.place, reason: "the repository was given no \(type)"))
        }
        
        return Result { try type.read(at: folder) }.mapError { error in
            ReadFailure(place: type.place, reason: String(describing: error))
        }
    }
}
