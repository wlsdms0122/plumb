//
//  Language.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// How the files of one programming language are read as `SourceFile`, the subject every language shares.
public protocol Language: Sendable {
    /// What follows the last `.` in the names of its files. No other language of a style has one of them.
    var extensions: Set<String> { get }
    
    /// The files of this language in `repository`, those of `Repository.sources(withExtensions:)`. One whose text does
    /// not parse from beginning to end is unread.
    func sourceFiles(in repository: Repository) throws(ReadFailure) -> ReadResult<SourceFile>
}
