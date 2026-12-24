//
//  SourceFile.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A source file of any language, as far as languages agree on what one is.
public struct SourceFile: Subject {
    // MARK: - Property
    public let path: Path
    /// The source root it is in, or none.
    public let root: Path?
    public let text: String
    /// In the order they are written.
    public let comments: [Comment]
    public let declarations: [Declaration]
    /// The other files it depends on, as far as the text of the repository settles which. Names are looked up in one
    /// source root, so a file in none has none.
    public let dependencies: [Dependency]
    
    public var place: Place { .path(path) }
    
    // MARK: - Initializer
    public init(
        path: Path,
        root: Path?,
        text: String,
        comments: [Comment],
        declarations: [Declaration],
        dependencies: [Dependency]
    ) {
        self.path = path
        self.root = root
        self.text = text
        self.comments = comments
        self.declarations = declarations
        self.dependencies = dependencies
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SourceFile> {
        var subjects: [SourceFile] = []
        var failures: [ReadFailure] = []
        for language in repository.languages {
            let result = try language.sourceFiles(in: repository)
            subjects += result.subjects
            failures += result.failures
        }
        
        return ReadResult(subjects: subjects, failures: failures)
    }
    
    // MARK: - Private
}
