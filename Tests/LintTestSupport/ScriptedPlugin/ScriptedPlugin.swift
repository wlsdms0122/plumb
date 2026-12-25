//
//  ScriptedPlugin.swift
//  LintTestSupport
//
//  Created by JSilver on 12/25/26.
//

import Foundation

/// A plugin that is a shell script, for what no plugin made of a style would answer. The script goes with it.
///
/// Unless it is told otherwise it is named `scripted` and has the rule `line-ban`, an error with the value `limit`.
public final class ScriptedPlugin {
    // MARK: - Property
    public static let describe = answer("""
        "name": "scripted", "rules": [{"name": "line-ban", "sentence": "No line is bad.", "reason": "It is a test.",
        "severity": "error", "values": [{"key": "limit", "standard": "1"}], "examples": []}]
        """)
    
    public let location: URL
    
    // MARK: - Initializer
    /// - Parameter script: What it does, with the question in `$question`.
    public init(running script: String) throws {
        // The first start of a program in the temporary folder of the system takes seconds.
        location = BuiltProduct.folder.appending(path: "plugin-\(UUID().uuidString)")
        try Data("#!/bin/sh\nquestion=$(cat)\n\(script)\n".utf8).write(to: location)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o755],
            ofItemAtPath: location.path(percentEncoded: false)
        )
    }
    
    /// One that writes each of these where it is asked for it, and else ends with the question on its standard error.
    public convenience init(
        describe: String = ScriptedPlugin.describe,
        settings: String? = nil,
        judge: String? = nil
    ) throws {
        let answers = [("describe", describe), ("settings", settings), ("judge", judge)].compactMap { name, answer in
            answer.map { "*'\"question\":\"\(name)\"'*)\ncat <<'END'\n\($0)\nEND\n;;\n" }
        }
        
        try self.init(running: """
            case "$question" in
            \(answers.joined())
            *)
            printf '%s\\n' "$question" >&2
            exit 1
            esac
            """)
    }
    
    // MARK: - Public
    /// An object of the exchange with `keys`, each with its value, and the version.
    public static func answer(_ keys: String) -> String {
        "{\"version\": 1, \(keys)}"
    }
    
    /// The answer to `judge` that has `findings`, which are objects one after another.
    public static func answer(finding findings: String) -> String {
        answer("""
            "unrooted": [], "rules": [
            {"rule": "line-ban", "read": 1, "judged": 1, "findings": [\(findings)], "unread": []}]
            """)
    }
    
    // MARK: - Private
    deinit {
        try? FileManager.default.removeItem(at: location)
    }
}
