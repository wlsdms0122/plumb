//
//  FolderBan.swift
//  LintTests
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A rule without a standard, whose values are paths and numbers by name. It judges the folder that holds a file.
struct FolderBan: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "folder-ban",
        sentence: "No file is in one of the folders.",
        reason: "A test needs a rule on folders.",
        severity: .error,
        examples: [
            Example(
                ["a/b/c.txt": "", "b/c.txt": ""],
                configuration: "[rules.folder-ban]\nfolders = [\"b\"]\nnames = {}",
                findings: [Location("b")]
            ),
            Example(["a/c.txt": ""], configuration: "[rules.folder-ban]\nfolders = [\"b\"]\nnames = {}")
        ]
    )
    
    static let standard: FolderBan? = nil
    
    let folders: [Path]
    let names: [String: Double]
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in folder: Folder) -> [Finding] {
        guard folders.contains(folder.path), !folder.files.isEmpty else { return [] }
        
        return [Finding(Location(folder.place), "it holds a file")]
    }
    
    // MARK: - Private
}
