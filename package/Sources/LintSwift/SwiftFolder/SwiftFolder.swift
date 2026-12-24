//
//  SwiftFolder.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A folder with a Swift file right below it, and the types those files declare.
public struct SwiftFolder: Subject {
    // MARK: - Property
    public let folder: Folder
    /// By file, nested ones included. Those of a file that is unread are missing.
    public let types: [SwiftType]
    
    public var place: Place { folder.place }
    
    // MARK: - Initializer
    init(folder: Folder, types: [SwiftType]) {
        self.folder = folder
        self.types = types
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftFolder> {
        let types = Dictionary(grouping: repository.subjects(SwiftType.self)) { $0.file.path }
        let folders = repository.subjects(Folder.self).compactMap { folder -> SwiftFolder? in
            let files = folder.files.filter { $0.fileExtension.map(SwiftFile.extensions.contains) == true }
            guard !files.isEmpty else { return nil }
            
            return SwiftFolder(folder: folder, types: files.flatMap { types[$0] ?? [] })
        }
        
        return ReadResult(subjects: folders)
    }
    
    // MARK: - Private
}
