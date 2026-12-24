//
//  File.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation

/// A file of the working tree, whether or not it is text.
public struct File: Subject, Equatable {
    // MARK: - Property
    public let path: Path
    public let bytes: Data
    /// The bytes as UTF-8, or none where they are not.
    public let text: String?
    
    public var place: Place { .path(path) }
    
    /// The lines of its text. A line ends at a line feed, which is no part of it.
    public var lines: [Substring] {
        text.map { text in
            text.utf8.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).map { Substring($0) }
        } ?? []
    }
    
    // MARK: - Initializer
    public init(path: Path, bytes: Data) {
        self.path = path
        self.bytes = bytes
        self.text = String(validating: bytes, as: UTF8.self)
    }
    
    public init(path: Path, text: String) {
        self.path = path
        self.bytes = Data(text.utf8)
        self.text = text
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<File> {
        let tree = try repository.content(WorkingTree.self)
        
        return tree.files(at: tree.paths)
    }
    
    // MARK: - Private
}
