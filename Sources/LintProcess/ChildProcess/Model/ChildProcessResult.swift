//
//  ChildProcessResult.swift
//  LintProcess
//
//  Created by JSilver on 12/25/26.
//

import Foundation

/// What a program wrote, and how it ended.
public struct ChildProcessResult {
    // MARK: - Property
    public let output: Data
    public let error: Data
    public let ending: ChildProcessEnding
    
    // MARK: - Initializer
    // MARK: - Public
    // MARK: - Private
}
