//
//  ExampleDeclaration.swift
//  Lint
//
//  Created by JSilver on 12/25/26.
//

/// An example of a rule, as a reader is shown it.
public struct ExampleDeclaration: Sendable {
    // MARK: - Property
    /// The text of each file.
    public let files: [Path: String]
    /// What the repository holds beside its files.
    public let contents: [String]
    /// The text of the `plumb.toml` at the root.
    public let configuration: String?
    public let findings: [Location]
    /// The text of each file that the fixes change, after them.
    public let fixed: [Path: String]
    
    // MARK: - Initializer
    init(files: [Path: String], findings: [Location] = []) {
        self.files = files
        self.contents = []
        self.configuration = nil
        self.findings = findings
        self.fixed = [:]
    }
    
    init(_ example: Example) {
        files = example.files
        contents = example.contents.map { String(describing: $0) }
        configuration = example.configuration
        findings = example.findings
        fixed = example.fixed
    }
    
    // MARK: - Public
    // MARK: - Private
}
