//
//  DiagnosticText.swift
//  JSilverStyle
//
//  Created by JSilver on 12/24/26.
//

import LintSwift

/// Tells the texts that only a developer reads: the names of tests and what a failed check says.
struct DiagnosticText {
    // MARK: - Property
    /// What takes such a text as its first argument.
    private let named: Set<String> = [
        "Test", "Suite", "Issue.record", "XCTFail", "fatalError", "assertionFailure", "preconditionFailure"
    ]
    /// What takes it after what is checked.
    private let checking: Set<String> = ["expect", "require", "assert", "precondition"]
    
    // MARK: - Initializer
    // MARK: - Public
    func isDiagnostic(_ argument: SwiftString.Argument) -> Bool {
        guard argument.label == nil else { return false }
        
        // `XCTAssertEqual` compares its first two.
        return named.contains(argument.callee) && argument.index == 0
            || checking.contains(argument.callee) && argument.index == 1
            || argument.callee.hasPrefix("XCTAssert") && argument.index >= 2
    }
    
    // MARK: - Private
}
