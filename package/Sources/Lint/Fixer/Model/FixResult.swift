//
//  FixResult.swift
//  Lint
//
//  Created by JSilver on 12/24/26.
//

/// What a repository comes to when its fixes are applied.
public struct FixResult: Sendable {
    // MARK: - Property
    /// The files whose text is not what it was, as they are now, by place.
    public let files: [File]
    /// The report on the repository with these files in it.
    public let report: Report
    
    // MARK: - Initializer
    init(files: [File], report: Report) {
        self.files = files
        self.report = report
    }
    
    // MARK: - Public
    // MARK: - Private
}
