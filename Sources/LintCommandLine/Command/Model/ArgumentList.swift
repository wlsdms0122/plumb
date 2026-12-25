//
//  ArgumentList.swift
//  LintCommandLine
//
//  Created by JSilver on 12/24/26.
//

/// The words after the name of a command. After `--` none is an option. Every command takes `--plugin`, any number of
/// times, with the path of a program after it.
struct ArgumentList: Hashable {
    // MARK: - Property
    let operands: [String]
    let options: Set<String>
    /// The paths of the plugins, as they are written.
    let programs: [String]
    
    // MARK: - Initializer
    /// - Parameter options: Those the command has, `--help` and `--plugin` aside.
    init(_ words: [String], options known: Set<String>) throws(UsageError) {
        let end = words.firstIndex(of: "--") ?? words.endIndex
        guard !words[..<end].contains("--help") else { throw .helpBesideArgument }
        
        var operands: [String] = []
        var options: Set<String> = []
        var programs: [String] = []
        var rest = words[..<end]
        while let word = rest.popFirst() {
            if word == "--plugin" {
                guard let program = rest.popFirst(), !program.hasPrefix("-") else { throw .programRequired }
                
                programs.append(program)
            } else if word.hasPrefix("-") {
                guard known.contains(word) else { throw .unknownOption(word) }
                
                options.insert(word)
            } else {
                operands.append(word)
            }
        }
        
        self.operands = operands + words[end...].dropFirst()
        self.options = options
        self.programs = programs
    }
    
    // MARK: - Public
    // MARK: - Private
}
