//
//  Example.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// A small repository and every place in it where the rule finds its sentence false. It is both what explains the rule
/// and what tests it: `ExampleVerifier` runs it. It has at least one subject for the rule to judge.
public struct Example: Sendable {
    // MARK: - Property
    /// The text of each file.
    public let files: [Path: String]
    /// What the repository holds beside its files, where the rule is about that.
    public let contents: [any RepositoryContent]
    /// The text of the `plumb.toml` at the root. The source roots and the values that the example needs are here.
    public let configuration: String?
    /// In any order. A clean example has none.
    public let findings: [Location]
    /// The text of each file that the fixes change, after them.
    public let fixed: [Path: String]
    
    // MARK: - Initializer
    public init(
        _ files: [Path: String] = [:],
        contents: [any RepositoryContent] = [],
        configuration: String? = nil,
        findings: [Location] = [],
        fixed: [Path: String] = [:]
    ) {
        self.files = files
        self.contents = contents
        self.configuration = configuration
        self.findings = findings
        self.fixed = fixed
    }
    
    // MARK: - Public
    // MARK: - Private
}
