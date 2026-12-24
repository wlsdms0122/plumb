//
//  WordBan.swift
//  LintTestSupport
//
//  Created by JSilver on 12/24/26.
//

import Lint

/// A rule on text files with a value and a fix.
public struct WordBan: Rule {
    // MARK: - Property
    public static let description = RuleDescription(
        name: "word-ban",
        sentence: "No line has the word.",
        reason: "A test needs a rule.",
        severity: .error,
        examples: [
            Example(["a.txt": "bad\ngood"], findings: [Location("a.txt", line: 1)], fixed: ["a.txt": "\ngood"]),
            Example(["a.txt": "good"])
        ]
    )
    
    public static let standard: WordBan? = WordBan(word: "bad")
    
    let word: String
    
    // MARK: - Initializer
    // MARK: - Public
    public func findings(in file: File) -> [Finding] {
        var offset = 0
        var findings: [Finding] = []
        for (index, line) in file.lines.enumerated() {
            if let match = line.firstRange(of: word) {
                let start = offset + line[..<match.lowerBound].utf8.count
                let edit = TextEdit(path: file.path, range: start ..< start + word.utf8.count, replacement: "")
                findings.append(Finding(Location(file.path, line: index + 1), "it has `\(word)`", fix: Fix([edit])))
            }
            offset += line.utf8.count + 1
        }
        
        return findings
    }
    
    // MARK: - Private
}
