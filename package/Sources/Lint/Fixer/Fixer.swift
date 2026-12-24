//
//  Fixer.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

import Foundation

/// Puts the fixes of what a linter finds into the files of a repository, round after round, until there are none.
///
/// In one round a fix is applied where it touches none before it in the order of the report. The rest wait for the
/// repository to be judged again.
public struct Fixer: Sendable {
    // MARK: - Property
    /// How many rounds are carried out at most. Those of a sound style end in a few.
    static let roundLimit = 100
    
    private let linter: Linter
    
    // MARK: - Initializer
    public init(linter: Linter) {
        self.linter = linter
    }
    
    // MARK: - Public
    /// What the fixes at `paths`, or all of them where there are none, come to. Nothing is written to the disk.
    public func fix(_ contents: ContentSet, at paths: [Path] = []) throws -> FixResult {
        var contents = contents
        var original: [Path: File] = [:]
        var changed: [Path: File] = [:]
        var rules: Set<RuleName> = []
        for round in 0 ... Self.roundLimit {
            let report = try linter.report(on: contents).narrowed(to: paths)
            guard report.diagnostics.contains(where: { $0.fix != nil }) else {
                return FixResult(files: changed.values.sorted { $0.path < $1.path }, report: report)
            }
            guard round < Self.roundLimit else { break }
            
            let tree = try contents.content(WorkingTree.self)
            let (files, applied) = try apply(report.diagnostics, to: tree)
            for (before, after) in files {
                let first = original[after.path] ?? before
                original[after.path] = first
                changed[after.path] = after == first ? nil : after
            }
            rules = applied
            contents = contents.replacing(tree.replacing(files.map(\.after)))
        }
        
        throw FixerError.fixesUnending(rules: rules.sorted())
    }
    
    // MARK: - Private
    /// One round of the fixes of `diagnostics`: each file they edit before and after, and the rules they are of.
    private func apply(
        _ diagnostics: [Diagnostic],
        to tree: WorkingTree
    ) throws -> (files: [(before: File, after: File)], rules: Set<RuleName>) {
        var taken: [(rule: RuleName, edits: [TextEdit])] = []
        for diagnostic in diagnostics {
            guard let edits = diagnostic.fix?.edits else { continue }
            
            let isTouching = taken.contains { other in
                other.edits.contains { edit in edits.contains(where: edit.touches) }
            }
            if !isTouching {
                taken.append((diagnostic.rule, edits))
            }
        }
        
        let files = try Dictionary(grouping: taken.flatMap(\.edits), by: \.path).compactMap { path, edits in
            try tree.file(at: path).map { ($0, after: written(edits, in: $0)) }
        }
        
        return (files, Set(taken.map(\.rule)))
    }
    
    private func written(_ edits: [TextEdit], in file: File) -> File {
        // The last place first, which leaves the offsets of the others.
        var bytes = file.bytes
        for edit in edits.sorted(by: >) {
            bytes.replaceSubrange(edit.range, with: Data(edit.replacement.utf8))
        }
        
        return File(path: file.path, bytes: bytes)
    }
}
