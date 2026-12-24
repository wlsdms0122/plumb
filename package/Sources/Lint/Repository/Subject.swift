//
//  Subject.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a rule looks at: one thing read from a repository.
public protocol Subject: Sendable {
    /// Where it stands: at its own name, or where it is gathered from several things at the innermost place that holds
    /// them all. The setting of a rule for it is the one in force there.
    var place: Place { get }
    
    /// Every subject of this type in `repository`, and what of them could not be read.
    ///
    /// Read from a content with `repository.content(_:)` or from other subjects with `repository.subjects(_:)`. What
    /// could not be read of those the repository tells by itself.
    static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<Self>
}
