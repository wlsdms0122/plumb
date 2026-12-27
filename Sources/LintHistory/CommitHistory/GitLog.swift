//
//  GitLog.swift
//  LintHistory
//
//  Created by JSilver on 12/27/26.
//

import Foundation
import LintProcess

/// What git tells of the commits of the repository in a folder.
struct GitLog {
    // MARK: - Property
    private let folder: URL
    private let environment: [String: String]
    
    // MARK: - Initializer
    init(at folder: URL, environment: [String: String] = ProcessInfo.processInfo.environment) {
        self.folder = folder
        // A hook runs with variables that point git at a repository of its own. What git says is read, so it has to be
        // in one language.
        self.environment = environment.filter { !$0.key.hasPrefix("GIT_") }.merging(["LC_ALL": "C"]) { $1 }
    }
    
    // MARK: - Public
    /// Whether anything was committed on the branch that `HEAD` is on.
    func hasCommit() throws -> Bool {
        do {
            _ = try run(["rev-parse", "--verify", "--quiet", "HEAD"])
            
            return true
        } catch CommitHistoryError.gitFailed("") {
            // Asked quietly, git gives no reason where there is no commit, and gives one for anything else.
            return false
        }
    }
    
    func isShallow() throws -> Bool {
        try run(["rev-parse", "--is-shallow-repository"]) != "false\n"
    }
    
    /// Each commit that leads to `HEAD` in `format`, with a zero byte after each.
    func commits(format: String) throws -> String {
        // Of the settings of a machine, these are the ones that change what is written.
        try run([
            "--no-replace-objects", "log", "-z", "--topo-order", "--no-show-signature", "--encoding=UTF-8",
            "--format=\(format)", "HEAD", "--"
        ])
    }
    
    // MARK: - Private
    private func run(_ arguments: [String]) throws -> String {
        let process = ChildProcess(
            URL(filePath: "/usr/bin/env"),
            arguments: ["git", "-C", folder.path(percentEncoded: false)] + arguments,
            environment: environment
        )
        let result = try process.run()
        guard result.ending == .status(0) else {
            let error = String(decoding: result.error, as: UTF8.self)
            
            throw CommitHistoryError.gitFailed(error.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        
        return String(decoding: result.output, as: UTF8.self)
    }
}
