//
//  ArgumentList.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

/// The words after the name of a command. After `--` none is an option.
struct ArgumentList: Hashable {
    // MARK: - Property
    let operands: [String]
    let options: Set<String>
    
    // MARK: - Initializer
    /// - Parameter options: Those the command has, `--help` aside.
    init(_ words: [String], options known: Set<String>) throws(UsageError) {
        let end = words.firstIndex(of: "--") ?? words.endIndex
        let options = words[..<end].filter { $0.hasPrefix("-") }
        guard !options.contains("--help") else { throw .helpBesideArgument }
        if let unknown = options.first(where: { !known.contains($0) }) {
            throw .unknownOption(unknown)
        }
        
        self.operands = words[..<end].filter { !$0.hasPrefix("-") } + words[end...].dropFirst()
        self.options = Set(options)
    }
    
    // MARK: - Public
    // MARK: - Private
}
