//
//  SwiftTarget.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A target of a Swift package, by its folder.
public struct SwiftTarget: Hashable, Sendable {
    // MARK: - Property
    public let folder: Path
    /// Its Swift files, at any depth.
    public let files: [Path]
    /// The one of them that a program starts in: `main.swift`, or the one with `@main`. A library has none.
    public let entry: Path?
    
    public var name: String { folder.name }
    
    // MARK: - Initializer
    init(folder: Path, files: [Path], entry: Path?) {
        self.folder = folder
        self.files = files
        self.entry = entry
    }
    
    // MARK: - Public
    // MARK: - Private
}
