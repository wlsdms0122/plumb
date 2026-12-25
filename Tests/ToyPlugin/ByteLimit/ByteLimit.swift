//
//  ByteLimit.swift
//  ToyPlugin
//
//  Created by JSilver on 12/25/26.
//

import Lint

/// A rule without a standard, on the bytes of files that have no text.
struct ByteLimit: Rule {
    // MARK: - Property
    static let description = RuleDescription(
        name: "byte-limit",
        sentence: "No file without a text has more than `limit` bytes.",
        reason: "A test needs a rule without a standard.",
        limitation: "A file with a text is not looked at.",
        severity: .warning,
        examples: [Example(["a.txt": ""], configuration: "[rules.byte-limit]\nlimit = 1")]
    )
    
    static let standard: ByteLimit? = nil
    
    let limit: Int
    
    // MARK: - Initializer
    // MARK: - Public
    func findings(in file: File) -> [Finding] {
        guard file.text == nil, file.bytes.count > limit else { return [] }
        
        return [Finding(Location(file.path), "it has \(file.bytes.count) bytes")]
    }
    
    // MARK: - Private
}
