//
//  LetterBan.swift
//  ToyPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// A rule with a value, a standard and a fix. It prints while it judges.
struct LetterBan: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "letter-ban",
        sentence: "No text has the `letter`.",
        reason: "A test needs a rule.",
        severity: .error,
        examples: [
            Example(["a.txt": "axb"], findings: [Location("a.txt", line: 1)], fixed: ["a.txt": "ab"]),
            Example(["a.txt": "ab"])
        ]
    )
    
    static let standard: LetterBan? = LetterBan(letter: "x")
    
    let letter: String
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: File) -> [Finding] {
        print("{\"path\": \"\(file.path)\"}")
        guard let text = file.text, let place = text.firstRange(of: letter) else { return [] }
        
        let line = text[..<place.lowerBound].utf8.count { $0 == UInt8(ascii: "\n") } + 1
        let start = text[..<place.lowerBound].utf8.count
        let edit = TextEdit(path: file.path, range: start ..< start + letter.utf8.count, replacement: "")
        
        return [Finding(Location(file.path, line: line), "it has `\(letter)`", fix: Fix([edit]))]
    }
    
    // MARK: - Private
}
