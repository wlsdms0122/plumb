//
//  SwiftPackage.swift
//  LintSwift
//
//  Created by JSilver on 12/24/26.
//

import Lint
import SwiftSyntax

/// A Swift package, as its folders show it: the one that holds `Package.swift`, with a folder for each target in
/// `Sources` and in `Tests`. The manifest is not read, so a target that it puts elsewhere is not known.
public struct SwiftPackage: Subject {
    // MARK: - Property
    public let folder: Path
    /// The targets in `Sources` that have a Swift file.
    public let sources: [SwiftTarget]
    /// The targets in `Tests` that have a Swift file.
    public let tests: [SwiftTarget]
    
    public var place: Place { .path(folder) }
    
    // MARK: - Initializer
    private init(folder: Path, sources: [SwiftTarget], tests: [SwiftTarget]) {
        self.folder = folder
        self.sources = sources
        self.tests = tests
    }
    
    // MARK: - Public
    public static func read(from repository: Repository) throws(ReadFailure) -> ReadResult<SwiftPackage> {
        let tree = try repository.content(WorkingTree.self)
        let files = tree.paths.filter { $0.fileExtension.map(SwiftFile.extensions.contains) == true }
        let folders = files.filter { $0.name == "Package.swift" }.compactMap(\.parent)
        let entries = Set(
            files.filter { $0.name == "main.swift" }
                + repository.subjects(SwiftType.self).filter { isMain($0.declaration) }.map(\.file.path)
        )
        
        let parts = Set(folders.flatMap { [$0.appending("Sources"), $0.appending("Tests")] })
        var filesByTarget: [Path: [Path]] = [:]
        for file in files {
            var folder = file.parent
            while let target = folder, let part = target.parent {
                if parts.contains(part) {
                    filesByTarget[target, default: []].append(file)
                }
                folder = part
            }
        }
        let targets = Dictionary(grouping: filesByTarget.map { folder, files in
            SwiftTarget(folder: folder, files: files, entry: files.first(where: entries.contains))
        }.sorted { $0.folder < $1.folder }) { $0.folder.parent }
        
        return ReadResult(subjects: folders.map { folder in
            SwiftPackage(
                folder: folder,
                sources: targets[folder.appending("Sources")] ?? [],
                tests: targets[folder.appending("Tests")] ?? []
            )
        })
    }
    
    // MARK: - Private
    private static func isMain(_ declaration: DeclSyntax) -> Bool {
        declaration.asProtocol((any WithAttributesSyntax).self)?.attributes.attribute(named: "main") != nil
    }
}
