//
//  NameChange.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// The names of variables that a Swift file may change, as far as its text tells.
struct NameChange: Subject {
    // MARK: - Property
    let file: SwiftFile
    /// Those written where a value may be changed: assigned to, passed with `&`, called a method on or overridden.
    var changed: Set<String> = []
    /// Those written as the label of an argument, as a memberwise initializer has one for each variable.
    var labels: Set<String> = []
    /// Those that an initializer gives a first value, once and whatever happens: by the initializer, by the name.
    var initialized: [SyntaxIdentifier: [String: Int]] = [:]
    
    var place: Place { file.place }
    
    // MARK: - Initializer
    // MARK: - Public
    static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<NameChange> {
        ReadResult(subjects: repository.subjects(SwiftFile.self).map { file in
            let collector = NameChangeCollector(file: file)
            collector.walk(file.tree)
            
            return collector.change
        })
    }
    
    /// Adds those of another file.
    mutating func merge(_ other: NameChange) {
        changed.formUnion(other.changed)
        labels.formUnion(other.labels)
        initialized.merge(other.initialized) { $1 }
    }
    
    // MARK: - Private
}
