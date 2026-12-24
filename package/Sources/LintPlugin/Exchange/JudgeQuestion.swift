//
//  JudgeQuestion.swift
//  LintPlugin
//
//  Created by JSilver on 12/25/26.
//

import Foundation
import Lint

/// Asks what the rules find, and has the whole of what they are judged on.
struct JudgeQuestion: Codable {
    private enum CodingKeys: String, CodingKey {
        case files
        case unread
        case sourceRoots = "source_roots"
        case settings
    }
    
    // MARK: - Property
    /// The text of each file of the working tree, or nothing where it has none or could not be read.
    private let files: PathTable<String?>
    /// What of the working tree could not be read.
    private let unread: [ReadFailureObject]
    private let sourceRoots: [Path]
    private let settings: [SettingObject]
    
    var failures: [ReadFailure] { unread.map(\.failure) }
    
    // MARK: - Initializer
    /// Reads every file of `repository`.
    init(on repository: Repository, by entries: [SettingEntry]) throws {
        let tree = try repository.content(WorkingTree.self)
        let read = tree.files(at: tree.paths)
        let texts = Dictionary(uniqueKeysWithValues: read.subjects.map { ($0.path, $0.text) })
        
        files = PathTable(Dictionary(uniqueKeysWithValues: tree.paths.map { ($0, texts[$0] ?? nil) }))
        unread = (tree.failures + read.failures).map { ReadFailureObject($0) }
        sourceRoots = repository.sourceRoots.sorted()
        settings = entries.map { SettingObject($0) }
    }
    
    // MARK: - Public
    /// The repository whose root is `folder`, its source files read in `languages`.
    func repository(at folder: URL, in languages: [any Language]) -> Repository {
        let tree = WorkingTree(texts: files.elements, in: folder, failures: failures)
        
        return Repository(
            ContentSet(at: folder).replacing(tree),
            sourceRoots: Set(sourceRoots),
            languages: languages
        )
    }
    
    /// The settings, each of one of `declarations`.
    func table(of declarations: [RuleDeclaration]) throws -> SettingTable {
        SettingTable(try settings.map { try $0.entry(of: declarations) })
    }
    
    // MARK: - Private
}
